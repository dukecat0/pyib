//! The IR's data types.
//!
//! Deliberately free of `inkwell` and of `crate::compiler`: the point of the IR
//! is that passes over it can be unit-tested on hand-built functions with no
//! LLVM context in sight, which is the thing the emitter's architecture makes
//! impossible. Nothing here may grow a dependency on either.

use std::collections::BTreeMap;
use std::fmt;

/// An SSA value. Unique within a `Func`.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Debug)]
pub struct ValueId(pub u32);

/// A basic block, indexing `Func::blocks`.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Debug)]
pub struct BlockId(pub u32);

/// A named local slot, indexing `Func::locals`.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Debug)]
pub struct LocalId(pub u32);

impl fmt::Display for ValueId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "%{}", self.0)
    }
}

impl fmt::Display for BlockId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "bb{}", self.0)
    }
}

/// A literal. `Int` and `Float` are separate here even though pyib has one
/// runtime number type -- the distinction is the compiler's, and throwing it
/// away at the IR boundary is what forced the specializer to recover it from
/// the bytecode later.
#[derive(Clone, PartialEq, Debug)]
pub enum Const {
    None,
    Bool(bool),
    Int(i64),
    Float(f64),
    Str(String),
    /// A tuple constant, as `(1, 2, 3)` in the bytecode.
    ///
    /// Worth having as a constant rather than a construction because that is
    /// what CPython emits: `[1, 2, 3]` is an empty `BUILD_LIST`, this, and a
    /// `LIST_EXTEND`. Elements are themselves constants, so it nests.
    Tuple(Vec<Const>),
    /// A nested `def`'s code object.
    ///
    /// Never a value at runtime: pyib compiles the nested unit separately and
    /// resolves calls to it by name, so this only stands on the stack until
    /// `MakeFunction` consumes it. Modelled as its own variant rather than as
    /// the placeholder number it lowers to, so the IR does not claim it is one.
    CodeObject(String),
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum BinOp {
    Add,
    Sub,
    Mul,
    TrueDiv,
    FloorDiv,
    Mod,
}

impl BinOp {
    /// The Python spelling, which is also what `BINARY_OP`'s `argrepr` carries.
    pub fn symbol(self) -> &'static str {
        match self {
            BinOp::Add => "+",
            BinOp::Sub => "-",
            BinOp::Mul => "*",
            BinOp::TrueDiv => "/",
            BinOp::FloorDiv => "//",
            BinOp::Mod => "%",
        }
    }

    /// Parse `BINARY_OP`'s operator spelling, accepting the in-place forms --
    /// `x += 1` compiles to `BINARY_OP` with `+=`, and pyib has no separate
    /// in-place semantics to model.
    pub fn from_symbol(symbol: &str) -> Option<Self> {
        match symbol.trim().trim_end_matches('=') {
            "+" => Some(BinOp::Add),
            "-" => Some(BinOp::Sub),
            "*" => Some(BinOp::Mul),
            "/" => Some(BinOp::TrueDiv),
            "//" => Some(BinOp::FloorDiv),
            "%" => Some(BinOp::Mod),
            _ => None,
        }
    }
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum UnOp {
    Neg,
    Not,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum CmpOp {
    Eq,
    Ne,
    Lt,
    Le,
    Gt,
    Ge,
    /// `is` / `is not` -- identity, which for pyib is payload *and* tag.
    Is,
    IsNot,
    /// `in` / `not in` -- membership, which walks the container.
    In,
    NotIn,
}

impl CmpOp {
    pub fn symbol(self) -> &'static str {
        match self {
            CmpOp::Eq => "==",
            CmpOp::Ne => "!=",
            CmpOp::Lt => "<",
            CmpOp::Le => "<=",
            CmpOp::Gt => ">",
            CmpOp::Ge => ">=",
            CmpOp::Is => "is",
            CmpOp::IsNot => "is not",
            CmpOp::In => "in",
            CmpOp::NotIn => "not in",
        }
    }

    pub fn from_symbol(symbol: &str) -> Option<Self> {
        match symbol.trim() {
            "==" => Some(CmpOp::Eq),
            "!=" => Some(CmpOp::Ne),
            "<" => Some(CmpOp::Lt),
            "<=" => Some(CmpOp::Le),
            ">" => Some(CmpOp::Gt),
            ">=" => Some(CmpOp::Ge),
            _ => None,
        }
    }
}

/// One instruction. Every variant that produces a value names its `dst` first,
/// so `defined_value` stays a single match arm per shape rather than per opcode.
#[derive(Clone, PartialEq, Debug)]
pub enum Inst {
    Const {
        dst: ValueId,
        value: Const,
    },
    Bin {
        dst: ValueId,
        op: BinOp,
        lhs: ValueId,
        rhs: ValueId,
        /// The bytecode offset this came from.
        ///
        /// Carried because two checks the emitter applies are keyed by it: the
        /// 2^53 integer-range trap consults the specializer's `integer_ops`,
        /// which is a set of offsets, and a division's exception propagation
        /// wants it for its diagnostic. Stage 2 should replace the lookup with a
        /// fact on the value itself; until there is a tag lattice over the IR,
        /// the offset is what ties an instruction back to what was inferred
        /// about it.
        offset: usize,
    },
    Un {
        dst: ValueId,
        op: UnOp,
        val: ValueId,
    },
    Cmp {
        dst: ValueId,
        op: CmpOp,
        lhs: ValueId,
        rhs: ValueId,
    },
    /// Read a named local. DESIGN.md's sketch has no such instruction, because
    /// it assumes locals arrive already in SSA form. Constructing that in the
    /// lowerer means dominance frontiers; leaving locals as slots and letting
    /// LLVM's mem2reg promote them is what the emitter already does, and it
    /// gets the same machine code. The *operand stack* is gone either way,
    /// which is the part that mattered.
    LoadLocal {
        dst: ValueId,
        local: LocalId,
    },
    StoreLocal {
        local: LocalId,
        val: ValueId,
    },
    /// Read a module-level binding.
    ///
    /// A name containing `:` is already qualified — `m:LIMIT`, which is what
    /// `m.LIMIT` through a module reference produces — and codegen resolves it
    /// as a key rather than against the reading unit's module. Every other name
    /// is bare and resolves the ordinary way. The same convention applies to
    /// `CallStatic::func` and `Construct::class`.
    ///
    /// Held by name rather than by index because
    /// the storage is shared between units -- a function reads the global its
    /// module body wrote -- so there is no per-function table to index into.
    /// Codegen resolves the name through the alias map, which is what makes
    /// `from m import LIMIT` bind to *m*'s global rather than to one of ours.
    LoadGlobal {
        dst: ValueId,
        name: String,
    },
    StoreGlobal {
        name: String,
        val: ValueId,
    },
    /// Bind a nested `def`. Consumes its code object and yields the placeholder
    /// that stands in for the function value -- pyib has no first-class
    /// functions, so nothing ever reads it.
    MakeFunction {
        dst: ValueId,
        code: ValueId,
    },
    /// `obj.name`, for a plain attribute read.
    ///
    /// Only ever an *instance* attribute. A method call carries the same opcode
    /// in 3.12 with a bit set on the oparg, and the lowerer refuses that: the
    /// emitter routes `s.upper()` and `p.name` by the receiver's tag, and the IR
    /// would send them into instance-attribute lookup instead.
    GetAttr {
        dst: ValueId,
        obj: ValueId,
        name: String,
    },
    SetAttr {
        obj: ValueId,
        name: String,
        val: ValueId,
    },
    /// `Cls(...)`: allocate an instance and run `__init__`.
    ///
    /// Distinct from `CallStatic` because it is the one call shape whose result
    /// type is known -- which is what lets the lattice say `Object`, and so what
    /// lets an attribute receiver be *confirmed* rather than only not ruled out.
    Construct {
        dst: ValueId,
        class: String,
        args: Vec<ValueId>,
        /// Names for the trailing `args`, from a preceding `KW_NAMES`.
        kwnames: Vec<String>,
    },
    /// `container[index]`.
    ///
    /// Which table that reaches -- list, dict, string, or a slice -- is decided
    /// from the container's tag, and the emitter's own subscript helper already
    /// does that, at compile time when the tag is settled and at runtime when it
    /// is not. So this carries no routing of its own.
    Subscript {
        dst: ValueId,
        container: ValueId,
        index: ValueId,
    },
    /// `container[start:end]`.
    ///
    /// An omitted bound is a `None` on the stack, and the flags say which -- the
    /// emitter reads the same fact off its `none_stack`, which is set only by a
    /// direct `LOAD_CONST None`. Deliberately *not* taken from the lattice: a
    /// `None` arriving through a variable would be provable there and is not
    /// what the emitter treats as an omitted bound, so reading it that way would
    /// make the two paths disagree.
    Slice {
        dst: ValueId,
        container: ValueId,
        start: ValueId,
        end: ValueId,
        start_none: bool,
        end_none: bool,
    },
    /// `container[index] = value`.
    SetSubscript {
        container: ValueId,
        index: ValueId,
        value: ValueId,
    },
    /// `[a, b]` or `(a, b)` -- the same allocation, differing only in the tag
    /// the result wears.
    BuildSeq {
        dst: ValueId,
        items: Vec<ValueId>,
        tuple: bool,
    },
    /// `{"a": 1, "b": 2}` with constant keys: CPython hands the keys over as a
    /// single tuple sitting on top of the values, rather than interleaved.
    BuildConstKeyMap {
        dst: ValueId,
        keys: ValueId,
        values: Vec<ValueId>,
    },
    /// `{k: v, ...}`.
    BuildMap {
        dst: ValueId,
        pairs: Vec<(ValueId, ValueId)>,
    },
    /// `LIST_EXTEND`: append everything in `source` to `list`, in place. The
    /// list stays where it is on the stack, so this produces no value.
    ListExtend {
        list: ValueId,
        source: ValueId,
    },
    /// `range(...)`, with its bounds made explicit.
    ///
    /// Not a `CallBuiltin`, because the emitter's range is a *compile-time side
    /// channel*: the runtime value carries only `stop`, and `start`/`step` ride
    /// along in `UnitState::range_args` for `emit_get_iter` to pick up. Anything
    /// that loses that side channel silently falls back to `0` and `1`, so
    /// `range(2, 5)` would quietly iterate from zero. Naming all three here is
    /// what stops the IR inheriting that.
    MakeRange {
        dst: ValueId,
        start: ValueId,
        end: ValueId,
        step: ValueId,
    },
    /// Begin iterating `iterable`, yielding an opaque iterator value.
    ///
    /// What an iterator *is* stays codegen's business: the emitter picks between
    /// a counted loop over a range, a counted loop over a list, and driving a
    /// generator, and it picks by the iterable's compile-time tag. The IR just
    /// names the thing that `ForIter` steps.
    GetIter {
        dst: ValueId,
        iterable: ValueId,
    },
    /// `obj.name(...)`. The receiver travels separately from the arguments
    /// because the emitter prepends it as `self`.
    CallMethod {
        dst: ValueId,
        obj: ValueId,
        name: String,
        args: Vec<ValueId>,
        kwnames: Vec<String>,
    },
    /// A call to another compiled unit, resolved before the IR exists.
    CallStatic {
        dst: ValueId,
        func: String,
        args: Vec<ValueId>,
        /// Names for the trailing `args`, from a preceding `KW_NAMES`.
        ///
        /// Carried as names rather than resolved to positions here: which
        /// parameter each one fills, and which of the rest take defaults, is
        /// `bind_call_arguments`' job, and it is the same answer the emitter
        /// gets because it is the same function.
        kwnames: Vec<String>,
    },
    /// `print(...)` and friends: a builtin the codegen knows how to emit.
    CallBuiltin {
        dst: ValueId,
        builtin: Builtin,
        args: Vec<ValueId>,
    },
    /// One `{...}` substitution of an f-string, rendered with `str()`.
    ///
    /// Kept apart from `CallBuiltin(Builtin::Str)`, which it renders identically
    /// today, because the opcode is not a call -- no callee was ever pushed --
    /// and a format spec (`{x:.2f}`) belongs on this instruction rather than on
    /// the builtin. The spec is dropped at lowering for now, exactly as the
    /// emitter drops it.
    FormatValue {
        dst: ValueId,
        val: ValueId,
    },
    /// `IMPORT_NAME`. pyib has no module objects at runtime -- an import is
    /// resolved entirely at compile time, and what reaches here only has to
    /// produce the placeholder the `STORE_NAME` or `IMPORT_FROM` after it
    /// expects.
    ///
    /// `module` is the name as *written*, which for `from .api import X` is only
    /// `api`; `offset` is what lets codegen find the absolute name that
    /// `collect_import_names` already resolved for this site. Neither the
    /// package rules nor the module availability check belong in the IR: both
    /// need the whole compile's view of which modules exist.
    Import {
        dst: ValueId,
        module: String,
        offset: usize,
    },
    /// `os.sep`, `string.digits`: a member of a builtin module that is a value
    /// rather than a callable.
    ///
    /// The name is fully qualified with dots (`os.path`, never `os:path`),
    /// because a builtin module is not a compiled unit and has no `module:name`
    /// key. `tag` is what the registry declares the member to be, carried on the
    /// instruction so the lattice needs no view of the registry.
    ModuleMember {
        dst: ValueId,
        qualified: String,
        tag: super::tags::Tag,
    },
    /// `os.path.join(a, b)`: a call to a builtin module's function.
    ///
    /// Distinct from `CallBuiltin`, which is the *global* builtins (`print`,
    /// `len`), and from `CallStatic`, which is a unit pyib compiled. Arity and
    /// availability are the registry's to check, and codegen does it before a
    /// block is appended.
    CallStdlib {
        dst: ValueId,
        member: String,
        args: Vec<ValueId>,
        tag: super::tags::Tag,
    },
    /// `IMPORT_FROM`: one member off the module `Import` left on the stack,
    /// which it does *not* consume.
    ///
    /// Also a placeholder, with one exception codegen handles: a class is the
    /// one imported thing pyib can carry as a value.
    ImportFrom {
        dst: ValueId,
        name: String,
        offset: usize,
    },
    /// `BUILD_STRING`: the parts of an f-string, concatenated left to right.
    ///
    /// A part is either a literal chunk or a `FormatValue` result, so they are
    /// all strings by construction; codegen folds the whole thing to a constant
    /// when every part is one and builds it on the heap otherwise.
    BuildString {
        dst: ValueId,
        parts: Vec<ValueId>,
    },
}

/// The builtins this slice of the lowerer resolves. Deliberately a closed set:
/// an unknown name is a lowering refusal, not a guess.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Builtin {
    Print,
    Len,
    Str,
    Int,
    Float,
    Abs,
    Sum,
    Min,
    Max,
    Bool,
    /// `list(xs)`, `tuple(xs)`, `reversed(xs)` -- all one copy, differing only
    /// in the tag the result wears and the direction it is walked.
    List,
    Tuple,
    Reversed,
}

impl Builtin {
    pub fn name(self) -> &'static str {
        match self {
            Builtin::Print => "print",
            Builtin::Len => "len",
            Builtin::Str => "str",
            Builtin::Int => "int",
            Builtin::Float => "float",
            Builtin::Abs => "abs",
            Builtin::Sum => "sum",
            Builtin::Min => "min",
            Builtin::Max => "max",
            Builtin::Bool => "bool",
            Builtin::List => "list",
            Builtin::Tuple => "tuple",
            Builtin::Reversed => "reversed",
        }
    }

    pub fn from_name(name: &str) -> Option<Self> {
        match name {
            "print" => Some(Builtin::Print),
            "len" => Some(Builtin::Len),
            "str" => Some(Builtin::Str),
            "int" => Some(Builtin::Int),
            "float" => Some(Builtin::Float),
            "abs" => Some(Builtin::Abs),
            // Safe despite `tests/boolean.py` defining its own `bool`: the
            // lowerer checks user functions before it reaches here, so a
            // shadowing definition wins exactly as it does in the emitter.
            "bool" => Some(Builtin::Bool),
            "sum" => Some(Builtin::Sum),
            "min" => Some(Builtin::Min),
            "max" => Some(Builtin::Max),
            "list" => Some(Builtin::List),
            "tuple" => Some(Builtin::Tuple),
            "reversed" => Some(Builtin::Reversed),
            _ => None,
        }
    }
}

impl Inst {
    /// The value this instruction defines, if any.
    pub fn defined_value(&self) -> Option<ValueId> {
        match self {
            Inst::Const { dst, .. }
            | Inst::Bin { dst, .. }
            | Inst::Un { dst, .. }
            | Inst::Cmp { dst, .. }
            | Inst::LoadLocal { dst, .. }
            | Inst::LoadGlobal { dst, .. }
            | Inst::MakeFunction { dst, .. }
            | Inst::GetAttr { dst, .. }
            | Inst::GetIter { dst, .. }
            | Inst::MakeRange { dst, .. }
            | Inst::BuildSeq { dst, .. }
            | Inst::Subscript { dst, .. }
            | Inst::Slice { dst, .. }
            | Inst::BuildMap { dst, .. }
            | Inst::BuildConstKeyMap { dst, .. }
            | Inst::Construct { dst, .. }
            | Inst::CallMethod { dst, .. }
            | Inst::CallStatic { dst, .. }
            | Inst::CallBuiltin { dst, .. }
            | Inst::FormatValue { dst, .. }
            | Inst::BuildString { dst, .. }
            | Inst::Import { dst, .. }
            | Inst::ImportFrom { dst, .. }
            | Inst::ModuleMember { dst, .. }
            | Inst::CallStdlib { dst, .. } => Some(*dst),
            Inst::StoreLocal { .. }
            | Inst::StoreGlobal { .. }
            | Inst::SetAttr { .. }
            | Inst::ListExtend { .. }
            | Inst::SetSubscript { .. } => None,
        }
    }

    /// Every value this instruction reads, in operand order.
    pub fn used_values(&self) -> Vec<ValueId> {
        match self {
            // An import reads nothing: the module it names is a compile-time
            // fact, and `ImportFrom` leaves the module value it reads from
            // untouched on the stack rather than consuming it.
            Inst::Const { .. }
            | Inst::LoadLocal { .. }
            | Inst::LoadGlobal { .. }
            | Inst::Import { .. }
            | Inst::ImportFrom { .. }
            | Inst::ModuleMember { .. } => Vec::new(),
            Inst::CallStdlib { args, .. } => args.clone(),
            Inst::Bin { lhs, rhs, .. } | Inst::Cmp { lhs, rhs, .. } => vec![*lhs, *rhs],
            Inst::Un { val, .. }
            | Inst::StoreLocal { val, .. }
            | Inst::StoreGlobal { val, .. }
            | Inst::FormatValue { val, .. } => vec![*val],
            Inst::BuildString { parts, .. } => parts.clone(),
            Inst::MakeFunction { code, .. } => vec![*code],
            Inst::GetAttr { obj, .. } => vec![*obj],
            Inst::GetIter { iterable, .. } => vec![*iterable],
            Inst::MakeRange { start, end, step, .. } => vec![*start, *end, *step],
            Inst::BuildSeq { items, .. } => items.clone(),
            Inst::Subscript { container, index, .. } => vec![*container, *index],
            Inst::Slice { container, start, end, .. } => vec![*container, *start, *end],
            Inst::SetSubscript { container, index, value } => vec![*container, *index, *value],
            Inst::BuildConstKeyMap { keys, values, .. } => {
                let mut used = vec![*keys];
                used.extend_from_slice(values);
                used
            }
            Inst::BuildMap { pairs, .. } => {
                pairs.iter().flat_map(|(k, v)| [*k, *v]).collect()
            }
            Inst::ListExtend { list, source } => vec![*list, *source],
            Inst::SetAttr { obj, val, .. } => vec![*obj, *val],
            Inst::CallStatic { args, .. }
            | Inst::CallBuiltin { args, .. }
            | Inst::Construct { args, .. } => args.clone(),
            Inst::CallMethod { obj, args, .. } => {
                let mut used = vec![*obj];
                used.extend_from_slice(args);
                used
            }
        }
    }
}

/// Where a block hands control on. Every block has exactly one, which is what
/// makes the CFG explicit rather than implied by fallthrough.
///
/// Each edge carries its own arguments, which is what lets the two arms of a
/// branch hand different values to their targets. `FOR_ITER` is the reason that
/// generality is not overkill: on exhaustion it jumps with the iterator still on
/// the stack, and on a value it falls through with the iterator *and* the value,
/// so its two edges genuinely differ in arity.
#[derive(Clone, PartialEq, Debug)]
pub enum Terminator {
    Jump {
        target: BlockId,
        args: Vec<ValueId>,
    },
    Branch {
        cond: ValueId,
        then_block: BlockId,
        then_args: Vec<ValueId>,
        else_block: BlockId,
        else_args: Vec<ValueId>,
    },
    /// Step `iter`: run `body` with the next element, or `exit` when it is
    /// exhausted.
    ///
    /// The two edges differ in arity, which is the whole reason arguments hang
    /// off the edge rather than off the terminator. CPython leaves the iterator
    /// on the stack either way -- `END_FOR` pops it on the exhausted path -- and
    /// pushes the element *on top* on the other.
    ///
    /// `element` is produced by the step itself, so no edge can carry it. It is
    /// `body`'s last parameter, and the verifier checks exactly that: `body`
    /// takes one more parameter than `body_args` supplies.
    ForIter {
        iter: ValueId,
        element: ValueId,
        body: BlockId,
        body_args: Vec<ValueId>,
        exit: BlockId,
        exit_args: Vec<ValueId>,
    },
    Return(ValueId),
    /// Only while a block is under construction. The verifier rejects it, so it
    /// cannot reach a pass or codegen.
    Unset,
}

impl Terminator {
    /// Each outgoing edge as `(target, arguments)`. The verifier and codegen
    /// both want the pair rather than the target alone, and deriving it here
    /// keeps them from disagreeing about edge order.
    pub fn edges(&self) -> Vec<(BlockId, &[ValueId])> {
        match self {
            Terminator::Jump { target, args } => vec![(*target, args.as_slice())],
            Terminator::Branch {
                then_block,
                then_args,
                else_block,
                else_args,
                ..
            } => vec![
                (*then_block, then_args.as_slice()),
                (*else_block, else_args.as_slice()),
            ],
            Terminator::ForIter {
                body,
                body_args,
                exit,
                exit_args,
                ..
            } => vec![(*body, body_args.as_slice()), (*exit, exit_args.as_slice())],
            Terminator::Return(_) | Terminator::Unset => Vec::new(),
        }
    }

    pub fn successors(&self) -> Vec<BlockId> {
        self.edges().into_iter().map(|(target, _)| target).collect()
    }

    pub fn used_values(&self) -> Vec<ValueId> {
        let mut used = match self {
            Terminator::Branch { cond, .. } => vec![*cond],
            Terminator::ForIter { iter, .. } => vec![*iter],
            Terminator::Return(value) => vec![*value],
            Terminator::Jump { .. } | Terminator::Unset => Vec::new(),
        };
        for (_, args) in self.edges() {
            used.extend_from_slice(args);
        }
        used
    }
}

#[derive(Clone, PartialEq, Debug)]
pub struct Block {
    /// What this block receives from every predecessor, positionally.
    ///
    /// These are phi nodes written the other way up: instead of the block
    /// listing where each value came from, each edge says what it brings. The
    /// operand stack that was live across a bytecode edge becomes exactly this,
    /// which is how the IR has a CFG without also having a stack.
    pub params: Vec<ValueId>,
    pub insts: Vec<Inst>,
    pub term: Terminator,
}

impl Block {
    pub fn new() -> Self {
        Self {
            params: Vec::new(),
            insts: Vec::new(),
            term: Terminator::Unset,
        }
    }
}

impl Default for Block {
    fn default() -> Self {
        Self::new()
    }
}

/// One lowered code unit.
///
/// `locals` is ordered so `LocalId` is an index; the names are kept because
/// codegen binds parameters by name and the printer is unreadable without them.
#[derive(Clone, PartialEq, Debug)]
pub struct Func {
    /// The qualname, matching `CodeUnit::name`, so codegen can find the LLVM
    /// function the emitter already declared for this unit.
    pub name: String,
    /// Parameter locals, in declaration order. Always the first `param_count`
    /// entries of `locals`.
    pub param_count: usize,
    pub locals: Vec<String>,
    pub blocks: Vec<Block>,
    /// Bytecode offset each block starts at, for the printer and for mapping a
    /// jump target back to a block during lowering.
    pub block_offsets: Vec<usize>,
    /// Whether this unit is a module body.
    ///
    /// Carried because two rules turn on it and neither can be recovered from
    /// the IR: `STORE_NAME` binds a global only here, and an import binding is
    /// resolved through the alias map only here -- inside a function the same
    /// name is an ordinary local.
    pub is_module_body: bool,
    next_value: u32,
}

impl Func {
    pub fn new(name: impl Into<String>) -> Self {
        Self {
            name: name.into(),
            param_count: 0,
            locals: Vec::new(),
            blocks: Vec::new(),
            block_offsets: Vec::new(),
            is_module_body: false,
            next_value: 0,
        }
    }

    pub fn new_value(&mut self) -> ValueId {
        let id = ValueId(self.next_value);
        self.next_value += 1;
        id
    }

    pub fn value_count(&self) -> u32 {
        self.next_value
    }

    pub fn new_block(&mut self, offset: usize) -> BlockId {
        let id = BlockId(self.blocks.len() as u32);
        self.blocks.push(Block::new());
        self.block_offsets.push(offset);
        id
    }

    /// `allow(dead_code)`: see `predecessors`.
    #[allow(dead_code)]
    pub fn block(&self, id: BlockId) -> &Block {
        &self.blocks[id.0 as usize]
    }

    pub fn block_mut(&mut self, id: BlockId) -> &mut Block {
        &mut self.blocks[id.0 as usize]
    }

    /// Intern a local by name, so repeated loads of `x` share one slot.
    pub fn local(&mut self, name: &str) -> LocalId {
        if let Some(index) = self.locals.iter().position(|existing| existing == name) {
            return LocalId(index as u32);
        }
        self.locals.push(name.to_owned());
        LocalId(self.locals.len() as u32 - 1)
    }

    pub fn local_name(&self, id: LocalId) -> &str {
        &self.locals[id.0 as usize]
    }

    /// Predecessors per block, by index. Built on demand rather than stored,
    /// because every edit would have to keep a stored copy honest.
    ///
    /// `allow(dead_code)`: used by the tests, and by the passes Stage 2 adds.
    /// Rust counts a test-only use as dead in the binary.
    #[allow(dead_code)]
    pub fn predecessors(&self) -> BTreeMap<BlockId, Vec<BlockId>> {
        let mut out: BTreeMap<BlockId, Vec<BlockId>> = BTreeMap::new();
        for (index, block) in self.blocks.iter().enumerate() {
            for successor in block.term.successors() {
                out.entry(successor).or_default().push(BlockId(index as u32));
            }
        }
        out
    }
}

// `Program` lives in `program.rs`, and holds units by name rather than in the
// `IndexVec<FuncId>` DESIGN.md's sketch has. It exists because the tag passes
// are interprocedural -- a parameter's type is a fact about the call graph, not
// about the unit that reads it -- so something has to lower the whole script
// before any unit can be tagged. It grows toward the sketch when a pass wants
// the denser shape.
