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
    NotImplemented,
    Bool(bool),
    Int(i64),
    /// An exact integer outside the machine-small range, in canonical decimal.
    BigInt(String),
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
    /// A complex literal, `0j` or `3+4j` -- the bridge hands the constant over
    /// tagged, because its `repr` would otherwise be indistinguishable from the
    /// *string* `"0j"`. A row in the complex table at runtime, exactly what
    /// `complex(re, im)` builds.
    Complex(f64, f64),
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum BinOp {
    /// Augmented assignment retains mutation intent through both frontends.
    InPlace(&'static str),
    Add,
    Sub,
    Mul,
    MatMul,
    TrueDiv,
    FloorDiv,
    Mod,
    Pow,
    /// `|`, `&`, `^`. Modelled because they are real Python operators and a set
    /// uses all three; codegen accepts them only between two sets, since pyib
    /// has no integer type to do bit arithmetic on -- an `int` is a double.
    BitOr,
    BitAnd,
    BitXor,
    /// `<<`, `>>` shifts, used by `go` for board hashing.
    Shl,
    Shr,
}

impl BinOp {
    /// The Python spelling, which is also what `BINARY_OP`'s `argrepr` carries.
    pub fn symbol(self) -> &'static str {
        match self {
            BinOp::InPlace(symbol) => symbol,
            BinOp::Add => "+",
            BinOp::Sub => "-",
            BinOp::Mul => "*",
            BinOp::MatMul => "@",
            BinOp::TrueDiv => "/",
            BinOp::FloorDiv => "//",
            BinOp::Mod => "%",
            BinOp::Pow => "**",
            BinOp::BitOr => "|",
            BinOp::BitAnd => "&",
            BinOp::BitXor => "^",
            BinOp::Shl => "<<",
            BinOp::Shr => ">>",
        }
    }

    /// Parse `BINARY_OP`'s operator spelling, accepting the in-place forms --
    /// `x += 1` carries mutation intent through both frontend paths.
    pub fn from_symbol(symbol: &str) -> Option<Self> {
        match symbol.trim() {
            "+=" => Some(BinOp::InPlace("+=")),
            "-=" => Some(BinOp::InPlace("-=")),
            "*=" => Some(BinOp::InPlace("*=")),
            "/=" => Some(BinOp::InPlace("/=")),
            "//=" => Some(BinOp::InPlace("//=")),
            "%=" => Some(BinOp::InPlace("%=")),
            "**=" => Some(BinOp::InPlace("**=")),
            "|=" => Some(BinOp::InPlace("|=")),
            "&=" => Some(BinOp::InPlace("&=")),
            "^=" => Some(BinOp::InPlace("^=")),
            "<<=" => Some(BinOp::InPlace("<<=")),
            ">>=" => Some(BinOp::InPlace(">>=")),
            "+" => Some(BinOp::Add),
            "-" => Some(BinOp::Sub),
            "*" => Some(BinOp::Mul),
            "@" => Some(BinOp::MatMul),
            "/" => Some(BinOp::TrueDiv),
            "//" => Some(BinOp::FloorDiv),
            "%" => Some(BinOp::Mod),
            "**" => Some(BinOp::Pow),
            "|" => Some(BinOp::BitOr),
            "&" => Some(BinOp::BitAnd),
            "^" => Some(BinOp::BitXor),
            "<<" => Some(BinOp::Shl),
            ">>" => Some(BinOp::Shr),
            _ => None,
        }
    }
    pub fn is_inplace(self) -> bool { matches!(self, Self::InPlace(_)) }
    pub fn base(self) -> Self {
        match self { Self::InPlace(s) => Self::from_symbol(s.trim_end_matches('=')).unwrap(), _ => self }
    }
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum UnOp {
    Neg,
    Not,
    /// `~x`: integer inversion (`~5 == -6`), and the bit-inversion of a
    /// `Flag` member within its class's claimed bits (DESIGN.md#enums Stage 4).
    /// Codegen answers both; the lattice only claims Int for the numeric one.
    Invert,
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

    /// The same comparison with its operands the other way round.
    ///
    /// `a < b` and `b > a` ask one question, and an emitter that recognises a
    /// shape on one side needs the other side's spelling of it. Only the four
    /// orderings flip; the rest answer `None` because nothing needs them to.
    pub fn flipped(self) -> Self {
        match self {
            CmpOp::Lt => CmpOp::Gt,
            CmpOp::Le => CmpOp::Ge,
            CmpOp::Gt => CmpOp::Lt,
            CmpOp::Ge => CmpOp::Le,
            other => other,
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
    /// Raise NameError if a runtime binding still carries TAG_UNSET. Keeping
    /// this explicit preserves handler edges and optimization barriers.
    CheckBound {
        val: ValueId,
        name: String,
    },
    StoreGlobal {
        name: String,
        val: ValueId,
    },
    /// Bind a `def`. Consumes its code object and yields the `TAG_FUNCTION`
    /// value for the function it names -- the value `f = work` later reads, and
    /// what a `CallValue` dispatches on.
    MakeFunction {
        dst: ValueId,
        /// The function's qualified name (`module:f`), resolved at lowering so
        /// codegen can look its compile-time index up directly.
        func: String,
        /// The defaults tuple the `def` built, when the flags said there was
        /// one. CPython evaluates it once, at the definition, and every call
        /// that omits those parameters reads *that* value -- so codegen stores
        /// the tuple in the function-defaults table, which the collector treats
        /// as a root, and a binding that needs one reads it back. `None` for a
        /// `def` without defaults; a closure that has them is refused at
        /// lowering rather than modelled, since `MakeClosure` carries no slot
        /// for one and the shape has never come up.
        defaults: Option<ValueId>,
        /// Keyword defaults evaluated at the definition, stored by name.
        kwdefaults: Option<ValueId>,
    },
    /// `super().name(...)` -- the *base's* implementation, called with this
    /// method's own receiver.
    ///
    /// Which implementation that is stays for codegen rather than being
    /// resolved here, because the MRO lives with the class table: the lowerer
    /// knows the member's name and that the call starts one level up, and
    /// nothing else about the hierarchy.
    ///
    /// The zero-argument form only. `super(C, self)` is refused at lowering --
    /// it can name any class, including one that is not an ancestor, and
    /// resolving that statically is a different question from "the next class
    /// along".
    CallSuper {
        dst: ValueId,
        /// The receiver, which is this method's `self`.
        obj: ValueId,
        name: String,
        args: Vec<ValueId>,
        kwnames: Vec<String>,
        /// `None` for `super()`, whose lookup starts at the bases of the
        /// method's own class. `Some(C)` for `C.name(obj, ...)`, an instance
        /// method called through a class: the lookup starts at `C` itself,
        /// and `obj` is the first argument rather than this method's `self`.
        class: Option<String>,
    },
    /// `MAKE_FUNCTION` with the closure flag: the same function value, plus the
    /// cells it captured.
    ///
    /// `cells` is the tuple the enclosing unit built out of `LOAD_CLOSURE`, in
    /// the nested unit's `co_freevars` order -- so slot *i* of that tuple is
    /// what the callee's `LOAD_DEREF` of free variable *i* reads.
    MakeClosure {
        dst: ValueId,
        func: String,
        cells: ValueId,
    },
    /// `COPY_FREE_VARS`: the closure this unit was called through.
    ///
    /// A closure body reaches its cells through the value it was called with,
    /// and this is where that value enters the unit. Emitted as a read of the
    /// global the call site wrote, which is why it must be the *first* thing a
    /// closure body does -- CPython puts `COPY_FREE_VARS` at offset 0 for the
    /// same reason a frame is set up before it runs.
    BindClosure { dst: ValueId },
    /// A function used as a value rather than called at its load site: what
    /// `f = work`, `return work`, or `build(work, x)` put on the stack.
    ///
    /// The payload is the function's compile-time index, so the only meaningful
    /// use is calling it -- a `CallValue` whose callee the lattice settled as
    /// `Function` runs whichever function the payload names.
    FunctionRef {
        dst: ValueId,
        /// The function's qualified name, resolved against the unit's module by
        /// the lowerer, so codegen can look the index up directly.
        func: String,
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
    /// A class carried as a value rather than resolved at its load site: what
    /// `Held = Dog` and `return Cat` put on the stack, and what `build(Cat, x)`
    /// hands to a function.
    ///
    /// The payload is the class id `ClassInfo.index` already assigns, the same
    /// id an instance stores, so a `CallValue` on the result dispatches to
    /// `__init__` exactly the way a method call dispatches on its receiver.
    /// `Construct` is the *named* spelling of the same construction; this is
    /// the one where the class travelled, so the call can only be made after
    /// the value arrives.
    ClassRef {
        dst: ValueId,
        /// The class as named in the source, resolved against the unit's
        /// module by codegen exactly like `Construct`'s.
        /// `$builtins:name` identifies a native builtin class instead; it is
        /// not a source identifier or an index into user-class tables.
        name: String,
    },
    /// Runs `super(class, class).__init_subclass__(**kwargs)` right after a
    /// class definition finishes. Emits nothing when no base defines it and
    /// `kwnames` is empty.
    InitSubclass {
        class: String,
        args: Vec<ValueId>,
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
        /// `xs[a:b:c]`. Carried as an operand rather than through a slice
        /// *object*: the emitter builds one, with a compile-time id and allocas
        /// behind it, only to get `BUILD_SLICE`'s three values to the subscript
        /// that consumes them. In SSA they are values already, which is the same
        /// reason `MakeRange` names its bounds instead of leaving them in a
        /// side channel.
        step: ValueId,
        start_none: bool,
        end_none: bool,
        step_none: bool,
    },
    /// `array[i, a:b, ::c]`: a NumPy basic index of integers and slices,
    /// at least one of them a slice (an all-integer tuple stays a `Subscript`
    /// whose index is the tuple).
    ///
    /// Three values per axis in `items`, and `slices[axis]` says which shape
    /// they have: a slice's start, end and step, or for an integer the index
    /// three times over. Kept as two flat vectors rather than a vector of an
    /// enum so the snapshot codec stays generated. An omitted bound is a
    /// `None` value and is recognised by its runtime tag, so a `None` that
    /// arrives through a variable is omitted too. A `None` in an integer
    /// position is `np.newaxis`. An Ellipsis axis is a slice whose three
    /// parts are one and the same value (no `BUILD_SLICE` makes that shape).
    IndexTuple {
        dst: ValueId,
        container: ValueId,
        items: Vec<ValueId>,
        slices: Vec<bool>,
    },
    /// `container[index] = value`.
    SetSubscript {
        container: ValueId,
        index: ValueId,
        value: ValueId,
    },
    /// `container[start:end] = value`, the step-1 slice assignment.
    ///
    /// `STORE_SLICE` is the two-bound form 3.12 emits for `xs[a:b] = v`; a
    /// stepped slice comes through `BUILD_SLICE` + `STORE_SUBSCR` and the
    /// lowerer refuses it. Which bound was omitted is a flag, exactly as
    /// `Slice` records it -- read off the bound's *definition* rather than the
    /// lattice, for the same reason `Slice`'s are: only a direct
    /// `LOAD_CONST None` is an omitted bound to the emitter, and the two paths
    /// would otherwise disagree about what `xs[x:] = v` means.
    ///
    /// The value must be a list or a tuple -- both live in the list tables and
    /// the runtime copies elements out of them -- and the container a list.
    /// Codegen refuses the immutable containers and arrays by tag before any
    /// of this reaches the runtime.
    SetSlice {
        container: ValueId,
        start: ValueId,
        end: ValueId,
        value: ValueId,
        start_none: bool,
        end_none: bool,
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
    /// `{a, b}`.
    ///
    /// Its own instruction rather than a third flavour of `BuildSeq`, because a
    /// set is not a sequence: it deduplicates on the way in, and the order it
    /// comes out in is a function of its members rather than of this list. A
    /// `tuple: bool` widened to a three-way enum would have said otherwise at
    /// every match arm that reads it.
    BuildSet {
        dst: ValueId,
        items: Vec<ValueId>,
    },
    /// `SET_ADD`: one element into the set a comprehension is filling, and what
    /// `s.add(x)` lowers to. Produces no value, exactly like `ListAppend`.
    SetAdd {
        set: ValueId,
        value: ValueId,
    },
    /// `SET_UPDATE`: every member of `source` into `set`. What a set display
    /// with a `*rest` in it compiles to, and what `s.update(t)` lowers to.
    SetUpdate {
        set: ValueId,
        source: ValueId,
    },
    /// `LIST_EXTEND`: append everything in `source` to `list`, in place. The
    /// list stays where it is on the stack, so this produces no value.
    ListExtend {
        list: ValueId,
        source: ValueId,
    },
    /// `LIST_APPEND`: one element onto the list a comprehension is filling.
    ///
    /// The opcode's operand is how far down the stack the list sits, because
    /// the list stays put while the loop runs -- and in SSA that reach is
    /// nothing at all, so only the two values survive here.
    ListAppend {
        list: ValueId,
        value: ValueId,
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
        /// Whether every class implementing `name` is a generator, so this
        /// *builds* one rather than running anything.
        ///
        /// Carried on the instruction rather than looked up, exactly as
        /// `CallStdlib` carries its tag: the fact is about the whole program's
        /// classes, and the lattice has no view of them. A static call to a
        /// generator is `MakeGenerator` instead, because there the callee is
        /// known -- here it is dispatch, and the name is all there is to go on.
        generator: bool,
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
    /// A call whose callee is a value on the stack rather than a name resolved
    /// at compile time: `Held("Spot")`, `pick("loud")("Rex")`, `factory(name)`.
    ///
    /// The callee sits under the arguments exactly as the emitter leaves it, and
    /// codegen dispatches on its runtime tag the way `emit_value_call` does: a
    /// `TAG_CLASS` payload constructs an instance of whichever class it names
    /// (a runtime switch over this program's classes), a `TAG_EXC_CLASS`
    /// payload builds an exception, and anything else traps.
    CallValue {
        dst: ValueId,
        callee: ValueId,
        args: Vec<ValueId>,
        /// Names for the trailing `args`, from a preceding `KW_NAMES`.
        kwnames: Vec<String>,
    },
    /// Leaving a `with` block: `__exit__(None, None, None)`.
    ///
    /// For a file, `Path.open()` has already read it in full, so there is
    /// nothing to release (a write handle is closed) and the call evaluates to
    /// `False`. For an instance of a context-manager class codegen calls its
    /// `__exit__` (DESIGN.md#context-managers-__enter__-and-__exit__). It is an
    /// instruction rather than a call so the requirement stays checkable:
    /// codegen refuses a manager that is neither.
    ContextExit {
        dst: ValueId,
        manager: ValueId,
    },
    /// `f(*xs)`. The argument count is only known at runtime, so nothing can be
    /// bound positionally and the whole sequence goes over as one value.
    ///
    /// Only two shapes reach it, which is what `StarCallee` names: a builtin
    /// member that takes a sequence, and a unit whose *only* parameter is
    /// `*args`. Anything else would need the callee to unpack at runtime
    /// against a parameter list fixed at compile time.
    CallStar {
        dst: ValueId,
        callee: StarCallee,
        sequence: ValueId,
    },
    /// `gen(...)` where `gen` is a generator function: reserve a frame and
    /// leave it suspended at its first resume point.
    ///
    /// Its own instruction rather than a `CallStatic`, because calling is not
    /// what happens: nothing of the body runs until something iterates it. That
    /// distinction is also what gives the lattice somewhere to say
    /// `Tag::Generator`, which is what a `GetIter` on the result needs.
    MakeGenerator {
        dst: ValueId,
        func: String,
        args: Vec<ValueId>,
        kwnames: Vec<String>,
    },
    /// Set what the *next* generator step delivers, for `yield from`.
    ///
    /// `SEND` arrives holding the value to pass down, and it is a real value:
    /// `None` on the first step of a delegation, and on every later one
    /// whatever `send()` handed the delegating generator. So it is written to
    /// the same place a step writes its own, immediately before the step that
    /// reads it -- which is what forwards `o.send(3)` through `yield from` to
    /// the generator actually suspended.
    SetSent { val: ValueId },
    /// What `send()` delivered: the value a suspended `yield` evaluates to when
    /// the generator is resumed.
    ///
    /// The one value on a resume edge that does *not* come from before the
    /// suspension -- everything else the resume half reads is spilled to the
    /// frame and loaded back, because it was computed by a call that has since
    /// returned. This comes from the step that resumed the generator, so
    /// `degen` re-materialises it at the top of the resume block rather than
    /// spilling it, and codegen reads the pair the step wrote. `next(g)`, and
    /// every `for` over a generator, writes `None` there, which is what CPython
    /// sends.
    SentValue { dst: ValueId },
    /// `print(...)` and friends: a builtin the codegen knows how to emit.
    ///
    /// `key` and `reverse` belong to `sorted`, the one builtin taking keywords.
    /// Both arrive as values -- the callable itself, and whatever expression the
    /// program wrote for `reverse`, whose truthiness is decided at runtime --
    /// because a keyword is not restricted to constants anywhere else either.
    CallBuiltin {
        dst: ValueId,
        builtin: Builtin,
        args: Vec<ValueId>,
        key: Option<ValueId>,
        reverse: Option<ValueId>,
        /// `sep` and `end` belong to `print`, and are values for the same
        /// reason `reverse` is: `print(*parts, sep=delim)` is ordinary Python
        /// and the delimiter need not be a literal. `None` means the default,
        /// which is a space and a newline.
        sep: Option<ValueId>,
        end: Option<ValueId>,
    },
    /// One `{...}` substitution of an f-string.
    ///
    /// Kept apart from `CallBuiltin(Builtin::Str)`, which it renders identically
    /// today, because the opcode is not a call -- no callee was ever pushed --
    /// and a format spec (`{x:.2f}`) belongs on this instruction rather than on
    /// the builtin. `conversion` is CPython's FORMAT_VALUE low two bits:
    /// 0 means no explicit conversion, 1 is `!str`, and 2 is `!repr`.
    FormatValue {
        dst: ValueId,
        val: ValueId,
        spec: Option<ValueId>,
        conversion: u8,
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
        kwnames: Vec<String>,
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
    /// The landing pad's body, as an instruction: take the exception in flight,
    /// record it as the one being handled, and clear the in-flight flag.
    ///
    /// Only ever a handler block's first instruction. It is an instruction
    /// rather than a block parameter no edge supplies -- the shape `ForIter`'s
    /// element needs -- because that would mean a second arity exception in the
    /// verifier and a second "produced by the transfer" case in codegen, for a
    /// value no edge carries either way.
    Catch {
        dst: ValueId,
    },
    /// A named exception class as a value: `except ValueError`, the
    /// `AssertionError` a bare `assert` raises, a user-defined subclass.
    ///
    /// By name, like `LoadGlobal` and `CallStatic`, because the class *code* is
    /// assigned by a table built over the whole compile. Codegen resolves it;
    /// the IR only has to say which name was written.
    ExcClass {
        dst: ValueId,
        name: String,
    },
    /// `ValueError("x")` in raise position: build an instance from a class and
    /// the arguments it was called with.
    ///
    /// Distinct from `Construct`, which allocates an object with an attribute
    /// dict and runs `__init__`. An exception is a class code, a message and an
    /// args tuple, and nothing else -- `collect_exception_classes` refuses a
    /// subclass that defines members precisely so this stays true.
    MakeExc {
        dst: ValueId,
        cls: ValueId,
        args: Vec<ValueId>,
    },
    /// `raise X from Y`: record `cause` as `X.__cause__`.
    SetCause {
        exc: ValueId,
        cause: ValueId,
    },
    /// Put an exception in flight. The transfer is the terminator that follows:
    /// a `Jump` to the enclosing handler, or `Propagate`.
    ///
    /// `exc` is an instance *or* a class, which is what `raise ValueError` with
    /// no call leaves on the stack; codegen constructs from a class exactly as
    /// `emit_exception_instance` does.
    Raise {
        exc: ValueId,
    },
    /// Bare `raise`: put the exception currently being handled back in flight.
    /// Unlike bytecode RERAISE, this reads the active handler state.
    Reraise,
    /// `PUSH_EXC_INFO`: save the previous handler state and install `exc`.
    ExcPush {
        dst: ValueId,
        exc: ValueId,
    },
    /// `CHECK_EXC_MATCH`: whether `exc` is caught by a handler for `cls`, which
    /// walks the class's parent chain at runtime. `cls` may be a tuple, which is
    /// how `except (A, B)` is written.
    ExcMatches {
        dst: ValueId,
        exc: ValueId,
        cls: ValueId,
    },
    /// `POP_EXCEPT`: restore the state saved by PUSH_EXC_INFO.
    ExcHandled {
        previous: ValueId,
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

/// Who a star-unpacked call reaches.
#[derive(Clone, PartialEq, Debug)]
pub enum StarCallee {
    /// A builtin module's function, named qualified: `os.path.join`.
    Stdlib(String),
    /// A compiled unit, which must take nothing but `*args`.
    Static(String),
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
    /// `exit()` / `quit()`. Takes an optional status and does not come back,
    /// which is why it is the one builtin here that evaluates to nothing a
    /// caller can use.
    Exit,
    /// `open(path, mode)`: read a file's contents or open a live write handle.
    /// The result tag depends on the mode, so unlike every other builtin this
    /// one is settled from its argument -- see `open_result` in tags.rs.
    Open,
    /// `sorted(xs)`: a fresh sorted copy. Unlike `xs.sort()`, the argument is
    /// untouched.
    Sorted,
    /// `any(xs)` / `all(xs)`, both over a list or tuple. The truthiness of
    /// each element is decided at runtime, so both are runtime functions.
    Any,
    All,
    /// `round(x)` and `round(x, ndigits)`. Half-to-even, always -- the whole
    /// reason it is a runtime function rather than an emitted `llvm.round`,
    /// which rounds halves away from zero.
    Round,
    /// `pow(a, b)`: int ** int is an int when the exponent is non-negative,
    /// a float otherwise, and mixed arguments are floats -- the result tag
    /// depends on the *value* of the exponent, so it is runtime-decided.
    Pow,
    /// `divmod(a, b)`: a `(quotient, remainder)` tuple, floor-division
    /// semantics like `//` and `%`.
    DivMod,
    /// `enumerate(xs)`: a fresh list of `(index, element)` tuples.
    Enumerate,
    /// `zip(xs, ys)`: a fresh list of `(x, y)` tuples, truncated to the
    /// shorter argument.
    Zip,
    /// `dict()`: a fresh empty dict. The one way a dict appears without a
    /// literal or a `.items()`-style conversion.
    Dict,
    /// `set()` and `set(xs)`: a fresh set, empty or filled from a sequence.
    Set,
    /// `frozenset()` / `frozenset(xs)`: the same set table under the same
    /// tag, with a row flag saying its members may not change. One tag rather
    /// than two, because every set operation then works on both unchanged,
    /// and the questions only the type answers -- printing, hashability --
    /// are runtime reads anyway.
    Frozenset,
    /// `bytes()`, `bytes(n)`, `bytes(ints)`: an immutable byte sequence, the
    /// list-backed `Tag::Bytes`.
    Bytes,
    Bytearray,
    Memoryview,
    Globals,
    /// `repr(x)`: the same rendering the printer gives a container element,
    /// as a string value instead of a trip to stdout.
    Repr,
    /// `isinstance(x, cls)`: a runtime check against native scalar types,
    /// user/exception classes, or a nested tuple of these. Class identities
    /// travel as values; invalid class arguments raise TypeError.
    IsInstance,
    /// `ord(s)` / `chr(i)` / `hex(i)`: the UTF-8 code point of a character,
    /// the one-character string for a code point, and the `0x`-prefixed
    /// lowercase hexadecimal rendering of an int.
    Ord,
    Chr,
    Hex,
    /// `complex(re, im)`: a row in the complex table. The one-argument form is
    /// refused rather than modelled -- a string argument would mean parsing,
    /// and a real-only complex is `complex(x, 0)`, which is what the source can
    /// spell.
    Complex,
    /// `map(fn, xs)`: a fresh list of `fn(x)` for each element, in order. Not
    /// lazy like CPython's `map`, but a list is the shape every consumer pyib
    /// has (`sum`, a `for` loop) expects, so that is what it builds.
    Map,
    /// `input(prompt)`: one line from stdin. Edited by readline when the
    /// program configured it and stdin is a terminal; a plain read otherwise.
    /// End of file raises `EOFError`, which is why this is a builtin with an
    /// emitter rather than a registry row -- the raise has to happen at the
    /// call site.
    Input,
    /// `next(it)` / `next(it, default)`: the next value from an iterator,
    /// raising `StopIteration` if exhausted and no default was given.
    /// A generator is the one iterator this program can build, so this is a
    /// builtin row against generator machinery that already works.
    Next,
    /// `type(v)`: the class value of `v` -- a user class, or one of the
    /// reserved built-in identities (`ir/builtin_types.rs`).
    Type,
    /// `getattr(obj, name[, default])`, `setattr(obj, name, value)` and
    /// `hasattr(obj, name)` with a name only the run time knows -- a literal
    /// name lowers to an ordinary attribute access instead (see the `CALL`
    /// arm in lower.rs).
    GetAttr,
    SetAttr,
    HasAttr,
    /// `issubclass(cls, base_or_tuple)`.
    IsSubclass,
    /// `iter(v)`: here, the elements as a list -- what every consumer of an
    /// iterator in pyib walks (an instance's `__iter__` is called).
    Iter,
    /// `hash(x)`.
    Hash,
    /// `slice(stop)` / `slice(start, stop[, step])`: a slice object.
    Slice,
    /// `id(x)`: an int that is equal for two values exactly when `is` says
    /// they are the same object.
    Id,
    /// `object()`: a unique base object instance (commonly used as a sentinel).
    Object,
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
            Builtin::Exit => "exit",
            Builtin::Open => "open",
            Builtin::Sorted => "sorted",
            Builtin::Any => "any",
            Builtin::All => "all",
            Builtin::Round => "round",
            Builtin::Pow => "pow",
            Builtin::DivMod => "divmod",
            Builtin::Enumerate => "enumerate",
            Builtin::Zip => "zip",
            Builtin::Dict => "dict",
            Builtin::Set => "set",
            Builtin::Frozenset => "frozenset",
            Builtin::Bytes => "bytes",
            Builtin::Bytearray => "bytearray",
            Builtin::Memoryview => "memoryview",
            Builtin::Globals => "globals",
            Builtin::Repr => "repr",
            Builtin::IsInstance => "isinstance",
            Builtin::Ord => "ord",
            Builtin::Chr => "chr",
            Builtin::Hex => "hex",
            Builtin::Complex => "complex",
            Builtin::Map => "map",
            Builtin::Input => "input",
            Builtin::Next => "next",
            Builtin::Type => "type",
            Builtin::GetAttr => "getattr",
            Builtin::SetAttr => "setattr",
            Builtin::HasAttr => "hasattr",
            Builtin::IsSubclass => "issubclass",
            Builtin::Iter => "iter",
            Builtin::Hash => "hash",
            Builtin::Slice => "slice",
            Builtin::Id => "id",
            Builtin::Object => "object",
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
            // Safe despite `tests/cases/boolean.py` defining its own `bool`: the
            // lowerer checks user functions before it reaches here, so a
            // shadowing definition wins exactly as it does in the emitter.
            "bool" => Some(Builtin::Bool),
            "sum" => Some(Builtin::Sum),
            "min" => Some(Builtin::Min),
            "max" => Some(Builtin::Max),
            "list" => Some(Builtin::List),
            "tuple" => Some(Builtin::Tuple),
            "reversed" => Some(Builtin::Reversed),
            // Named here so the blocker scan knows these are callable rather
            // than a module binding it cannot reach. The *resolution* chain
            // guards them against `LOAD_FAST`, because a local called `exit` is
            // a value -- the same exception `emit_load` makes.
            "exit" | "quit" => Some(Builtin::Exit),
            "open" => Some(Builtin::Open),
            // Same rule as the others: a user function with the same name is
            // checked by the lowerer before this table is consulted, so a
            // shadowing definition wins.
            "sorted" => Some(Builtin::Sorted),
            "any" => Some(Builtin::Any),
            "all" => Some(Builtin::All),
            "round" => Some(Builtin::Round),
            "pow" => Some(Builtin::Pow),
            "divmod" => Some(Builtin::DivMod),
            "enumerate" => Some(Builtin::Enumerate),
            "zip" => Some(Builtin::Zip),
            "dict" => Some(Builtin::Dict),
            "set" => Some(Builtin::Set),
            "frozenset" => Some(Builtin::Frozenset),
            "bytes" => Some(Builtin::Bytes),
            "bytearray" => Some(Builtin::Bytearray),
            "memoryview" => Some(Builtin::Memoryview),
            "globals" => Some(Builtin::Globals),
            "repr" => Some(Builtin::Repr),
            "isinstance" => Some(Builtin::IsInstance),
            "ord" => Some(Builtin::Ord),
            "chr" => Some(Builtin::Chr),
            "hex" => Some(Builtin::Hex),
            "complex" => Some(Builtin::Complex),
            "map" => Some(Builtin::Map),
            "input" => Some(Builtin::Input),
            "next" => Some(Builtin::Next),
            "type" => Some(Builtin::Type),
            "getattr" => Some(Builtin::GetAttr),
            "setattr" => Some(Builtin::SetAttr),
            "hasattr" => Some(Builtin::HasAttr),
            "issubclass" => Some(Builtin::IsSubclass),
            "iter" => Some(Builtin::Iter),
            "hash" => Some(Builtin::Hash),
            "slice" => Some(Builtin::Slice),
            "id" => Some(Builtin::Id),
            "object" => Some(Builtin::Object),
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
            | Inst::MakeClosure { dst, .. }
            | Inst::BindClosure { dst }
            | Inst::GetAttr { dst, .. }
            | Inst::GetIter { dst, .. }
            | Inst::MakeRange { dst, .. }
            | Inst::BuildSeq { dst, .. }
            | Inst::Subscript { dst, .. }
            | Inst::Slice { dst, .. }
            | Inst::IndexTuple { dst, .. }
            | Inst::BuildMap { dst, .. }
            | Inst::BuildSet { dst, .. }
            | Inst::BuildConstKeyMap { dst, .. }
            | Inst::Construct { dst, .. }
            | Inst::ClassRef { dst, .. }
            | Inst::FunctionRef { dst, .. }
            | Inst::CallMethod { dst, .. }
            | Inst::CallSuper { dst, .. }
            | Inst::CallStatic { dst, .. }
            | Inst::CallValue { dst, .. }
            | Inst::MakeGenerator { dst, .. }
            | Inst::SentValue { dst }
            | Inst::CallStar { dst, .. }
            | Inst::ContextExit { dst, .. }
            | Inst::CallBuiltin { dst, .. }
            | Inst::FormatValue { dst, .. }
            | Inst::BuildString { dst, .. }
            | Inst::Import { dst, .. }
            | Inst::ImportFrom { dst, .. }
            | Inst::ModuleMember { dst, .. }
            | Inst::Catch { dst, .. }
            | Inst::ExcPush { dst, .. }
            | Inst::ExcClass { dst, .. }
            | Inst::MakeExc { dst, .. }
            | Inst::ExcMatches { dst, .. }
            | Inst::CallStdlib { dst, .. } => Some(*dst),
            Inst::SetSent { .. }
            | Inst::StoreLocal { .. }
            | Inst::StoreGlobal { .. }
            | Inst::CheckBound { .. }
            | Inst::SetAttr { .. }
            | Inst::ListExtend { .. }
            | Inst::ListAppend { .. }
            | Inst::SetAdd { .. }
            | Inst::SetUpdate { .. }
            | Inst::SetSubscript { .. }
            | Inst::SetSlice { .. }
            | Inst::SetCause { .. }
            | Inst::Raise { .. }
            | Inst::Reraise
            | Inst::ExcHandled { .. }
            | Inst::InitSubclass { .. } => None,
        }
    }

    /// Whether a raise can come out of this instruction.
    ///
    /// **pyib's set, not CPython's.** `LOAD_NAME` has no `NameError` here and an
    /// attribute miss is a compile error rather than an `AttributeError`, so of
    /// the 1,736 instructions inside a handler's range across `tests/`, 376 can
    /// raise here against 890 in CPython. Answering this with CPython's set
    /// would put handler edges on instructions that never take them; answering
    /// it with less than the emitter's would drop a raise on the floor, which no
    /// differential test can see because both paths would still *run*.
    ///
    /// It is the emitter's set, read off the checks it emits: a call of any
    /// shape (`emit_propagation_check` after each), a division (
    /// `emit_binary_op_checked` — `ZeroDivisionError`), a subscript load or
    /// store (`emit_index_bounds_check`, `emit_missing_key_check`), and an
    /// attribute read, which reaches `emit_property_load` and so a call.
    ///
    /// Deliberately a superset where the emitter's check is conditional: it
    /// tests `uses_exceptions` and the operator, and a handler edge that is
    /// never taken costs a block, while a missing one loses an exception.
    pub fn can_raise(&self) -> bool {
        super::effects::of(self).may_raise
    }

    /// Every value this instruction reads, in operand order.
    pub fn used_values(&self) -> Vec<ValueId> {
        // Through a clone rather than a second match. Thirty-odd variants
        // written out twice is thirty-odd chances for a pass that renames a
        // value to miss one the reading half remembered -- and the result would
        // be IR the verifier calls well formed, because every value involved is
        // defined somewhere. One match, read two ways, cannot drift.
        let mut copy = self.clone();
        copy.used_values_mut().into_iter().map(|id| *id).collect()
    }

    /// Rename what this instruction reads. Values not in `map` are left alone.
    pub fn replace_uses(&mut self, map: &BTreeMap<ValueId, ValueId>) {
        for slot in self.used_values_mut() {
            if let Some(replacement) = map.get(slot) {
                *slot = *replacement;
            }
        }
    }

    /// Every value this instruction reads, in operand order, by mutable
    /// reference -- the single definition of "what does this use".
    pub fn used_values_mut(&mut self) -> Vec<&mut ValueId> {
        match self {
            // An import reads nothing: the module it names is a compile-time
            // fact, and `ImportFrom` leaves the module value it reads from
            // untouched on the stack rather than consuming it.
            Inst::Const { .. }
            | Inst::SentValue { .. }
            | Inst::LoadLocal { .. }
            | Inst::LoadGlobal { .. }
            | Inst::Import { .. }
            | Inst::ImportFrom { .. }
            | Inst::ModuleMember { .. }
            // The exception these read is the one in flight, which is state
            // rather than a value: nothing on the stack names it.
            | Inst::Catch { .. }
            | Inst::ExcClass { .. }
            | Inst::ClassRef { .. }
            | Inst::FunctionRef { .. }
            | Inst::Reraise => Vec::new(),
            Inst::Raise { exc } | Inst::ExcPush { exc, .. } => vec![exc],
            Inst::CheckBound { val, .. } => vec![val],
            Inst::ExcHandled { previous } => vec![previous],
            Inst::SetCause { exc, cause } => vec![exc, cause],
            Inst::ExcMatches { exc, cls, .. } => vec![exc, cls],
            Inst::MakeExc { cls, args, .. } => {
                let mut used = vec![cls];
                used.extend(args.iter_mut());
                used
            }
            Inst::CallStdlib { args, .. } => args.iter_mut().collect(),
            Inst::Bin { lhs, rhs, .. } | Inst::Cmp { lhs, rhs, .. } => vec![lhs, rhs],
            Inst::Un { val, .. }
            | Inst::StoreLocal { val, .. }
            | Inst::StoreGlobal { val, .. } => vec![val],
            Inst::FormatValue { val, spec, .. } => {
                let mut used = vec![val];
                if let Some(spec) = spec {
                    used.push(spec);
                }
                used
            }
            Inst::BuildString { parts, .. } => parts.iter_mut().collect(),
            Inst::BindClosure { .. } => Vec::new(),
            Inst::MakeFunction { defaults, kwdefaults, .. } => defaults.iter_mut().chain(kwdefaults.iter_mut()).collect(),
            Inst::MakeClosure { cells, .. } => vec![cells],
            Inst::GetAttr { obj, .. } => vec![obj],
            Inst::CallStar { sequence, .. } => vec![sequence],
            Inst::ContextExit { manager, .. } => vec![manager],
            Inst::GetIter { iterable, .. } => vec![iterable],
            Inst::MakeRange { start, end, step, .. } => vec![start, end, step],
            Inst::BuildSeq { items, .. } => items.iter_mut().collect(),
            Inst::BuildSet { items, .. } => items.iter_mut().collect(),
            Inst::Subscript { container, index, .. } => vec![container, index],
            Inst::Slice { container, start, end, step, .. } => {
                vec![container, start, end, step]
            }
            Inst::IndexTuple { container, items, .. } => {
                let mut used = vec![container];
                used.extend(items.iter_mut());
                used
            }
            Inst::SetSubscript { container, index, value } => vec![container, index, value],
            Inst::SetSlice { container, start, end, value, .. } => {
                vec![container, start, end, value]
            }
            Inst::BuildConstKeyMap { keys, values, .. } => {
                let mut used = vec![keys];
                used.extend(values.iter_mut());
                used
            }
            Inst::BuildMap { pairs, .. } => pairs
                .iter_mut()
                .flat_map(|(key, value)| [key, value])
                .collect(),
            Inst::SetSent { val } => vec![val],
            Inst::ListExtend { list, source } => vec![list, source],
            Inst::ListAppend { list, value } => vec![list, value],
            Inst::SetAdd { set, value } => vec![set, value],
            Inst::SetUpdate { set, source } => vec![set, source],
            Inst::SetAttr { obj, val, .. } => vec![obj, val],
            Inst::CallStatic { args, .. }
            | Inst::MakeGenerator { args, .. }
            | Inst::Construct { args, .. }
            | Inst::InitSubclass { args, .. } => args.iter_mut().collect(),
            // The keyword operands count: `print(x, sep=delim)` reads `delim`
            // as surely as it reads `x`, and a pass that could not see that --
            // `degen`'s spill list is the one that matters -- would let it die
            // across a suspension.
            Inst::CallBuiltin { args, key, reverse, sep, end, .. } => {
                let mut used: Vec<&mut ValueId> = args.iter_mut().collect();
                used.extend([key, reverse, sep, end].into_iter().flatten());
                used
            }
            Inst::CallValue { callee, args, .. } => {
                let mut used = vec![callee];
                used.extend(args.iter_mut());
                used
            }
            Inst::CallSuper { obj, args, .. } => {
                let mut used = vec![obj];
                used.extend(args.iter_mut());
                used
            }
            Inst::CallMethod { obj, args, .. } => {
                let mut used = vec![obj];
                used.extend(args.iter_mut());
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
        /// What the *exhausted* edge leaves behind, for a `yield from` rather
        /// than a `for`.
        ///
        /// `SEND` is this terminator with one difference: its two edges are both
        /// one deeper, because the exhausted one carries the sub-iterator's
        /// **return value** where a `for` carries nothing. Over a sequence that
        /// value is always `None` -- a list has no return value -- and codegen
        /// materialises it, which is why it is defined by the step and not by an
        /// edge, exactly like `element`.
        ///
        /// `None` for an ordinary `for`, where nothing at all comes out the
        /// exhausted side.
        exhausted: Option<ValueId>,
    },
    /// Step a generator: run `body` with the value it yielded, or `exit` once it
    /// reports it is done.
    ///
    /// The second loop shape, and the reason `ForIter` could not be it. A
    /// counted loop computes `has_next` from a length and fetches by index, and
    /// a generator has neither -- pointing `ForIter` at a generator id read a
    /// garbage length and left the loop exiting immediately, silently, with the
    /// right exit code. What a generator has is "step it again", and a flag that
    /// comes back beside the value.
    ///
    /// `item` obeys `ForIter`'s rule and for the same reason: the step produces
    /// it, so no edge can carry it, and it is `body`'s last parameter.
    ///
    /// Which loop a `for` is cannot be read off the bytecode -- it is the
    /// iterable's *tag* -- so the lowerer emits `ForIter` for both and the
    /// `drive` pass rewrites the ones the lattice proves are generators.
    StepGen {
        gen: ValueId,
        item: ValueId,
        body: BlockId,
        body_args: Vec<ValueId>,
        exit: BlockId,
        exit_args: Vec<ValueId>,
        /// The sub-generator's return value, for `yield from`. Here it is a real
        /// value rather than a `None`: the step that reports "done" returns it,
        /// which is precisely what `result = yield from g()` evaluates to.
        exhausted: Option<ValueId>,
    },
    Return(ValueId),
    /// Suspend: hand `value` to whoever stepped this generator, and continue at
    /// `resume` when it is stepped again.
    ///
    /// The only terminator whose edge does not transfer control now -- the
    /// function returns here and comes back later -- so `resume_args` are not
    /// values that travel. They are what has to *survive*, and the `degen` pass
    /// is what makes them: it spills each into a frame-backed local before the
    /// suspension and reloads it in `resume`, after which this terminator is
    /// gone. Codegen never sees one.
    ///
    /// Measured over `tests/`, `resume_args` is empty at 67 of the 72
    /// suspensions and never longer than two: a generator's locals already live
    /// in its frame, so only the operand stack can cross a yield.
    Yield {
        value: ValueId,
        resume: BlockId,
        resume_args: Vec<ValueId>,
    },
    /// What `degen` leaves where a `Yield` was: suspend with *nothing* crossing.
    ///
    /// The difference is the whole pass. `Yield` names values that have to
    /// survive; by the time this exists they live in frame-backed locals, so the
    /// only thing left to say is which value goes back to the caller and where
    /// the entry switch has to land on the next step. Codegen's arm is
    /// correspondingly total: record the resume point, clear `done`, return.
    ///
    /// `resume` is still an edge -- control does reach that block, only later --
    /// because a pass that could not see it would call the resume half of every
    /// generator dead code, and the tag lattice would lose every fact that
    /// crosses a suspension.
    Suspend {
        value: ValueId,
        resume: BlockId,
    },
    /// Stop the program with a message. Reached only by constructs pyib does not
    /// model -- `throw()` resumed into a `yield from`, a `StopIteration` escaping
    /// a generator body -- where CPython would raise something pyib has no
    /// equivalent for, and the emitter already emits exactly this.
    Trap(String),
    /// Leave the function with an exception in flight, for the caller's own
    /// propagation check to find.
    ///
    /// Only needed for an *explicit* raise that no handler covers: an implicit
    /// one in a block with no handler needs nothing, because codegen already
    /// emits that check-and-return after every call. No cleanup runs -- a list
    /// the caller might catch and read has to stay alive.
    Propagate,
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
            }
            | Terminator::StepGen {
                body,
                body_args,
                exit,
                exit_args,
                ..
            } => vec![(*body, body_args.as_slice()), (*exit, exit_args.as_slice())],
            // The resume edge, which is an edge in the CFG even though control
            // reaches it only on a later step -- passes that ask what follows a
            // block have to see it, or the resume half of a generator looks
            // like dead code.
            Terminator::Yield { resume, resume_args, .. } => {
                vec![(*resume, resume_args.as_slice())]
            }
            // Nothing travels: `degen` put it all in locals. The edge remains so
            // the resume half stays reachable -- see the variant's note.
            Terminator::Suspend { resume, .. } => vec![(*resume, &[])],
            Terminator::Return(_)
            | Terminator::Trap(_)
            | Terminator::Propagate
            | Terminator::Unset => Vec::new(),
        }
    }

    pub fn successors(&self) -> Vec<BlockId> {
        self.edges().into_iter().map(|(target, _)| target).collect()
    }

    pub fn used_values(&self) -> Vec<ValueId> {
        // A clone rather than a second match, for the reason `Inst::used_values`
        // gives: one definition of "what does this read", read two ways.
        let mut copy = self.clone();
        copy.used_values_mut().into_iter().map(|id| *id).collect()
    }

    /// Rename what this terminator reads, edge arguments included.
    pub fn replace_uses(&mut self, map: &BTreeMap<ValueId, ValueId>) {
        for slot in self.used_values_mut() {
            if let Some(replacement) = map.get(slot) {
                *slot = *replacement;
            }
        }
    }

    /// Every value this terminator reads, by mutable reference: the operands
    /// first, then each edge's arguments in edge order.
    ///
    /// `ForIter`'s element is missing on purpose -- the step *defines* it.
    pub fn used_values_mut(&mut self) -> Vec<&mut ValueId> {
        match self {
            Terminator::Jump { args, .. } => args.iter_mut().collect(),
            Terminator::Branch { cond, then_args, else_args, .. } => {
                let mut used = vec![cond];
                used.extend(then_args.iter_mut());
                used.extend(else_args.iter_mut());
                used
            }
            Terminator::ForIter { iter: stepped, body_args, exit_args, .. }
            | Terminator::StepGen { gen: stepped, body_args, exit_args, .. } => {
                let mut used = vec![stepped];
                used.extend(body_args.iter_mut());
                used.extend(exit_args.iter_mut());
                used
            }
            Terminator::Return(value) => vec![value],
            Terminator::Yield { value, resume_args, .. } => {
                let mut used = vec![value];
                used.extend(resume_args.iter_mut());
                used
            }
            Terminator::Suspend { value, .. } => vec![value],
            // The exception `Propagate` leaves with is in flight rather than
            // named, so it reads nothing here.
            Terminator::Trap(_) | Terminator::Propagate | Terminator::Unset => Vec::new(),
        }
    }
}

/// The exceptional edge: where a raise *anywhere in a block* lands, and what it
/// hands the handler.
///
/// It hangs off the block rather than off a terminator because pyib raises from
/// inside an instruction's emission — a bad index branches, builds the
/// instance and transfers from within the subscript being emitted — so the
/// landing target has to be reachable from arbitrarily deep in one
/// instruction's codegen. Making every raising call a terminator instead would
/// also make every call result a block parameter, for no gain (DESIGN.md,
/// *Exceptions in the IR*).
///
/// `args` is what the exception table's `depth` counts: the operand-stack
/// values that outlive the raise. The exception itself is not among them — it
/// is produced by `Inst::Catch` at the top of the handler, so this edge obeys
/// the same arity rule as every other one.
#[derive(Clone, PartialEq, Debug)]
pub struct Handler {
    pub block: BlockId,
    pub args: Vec<ValueId>,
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
    /// Where a raise in this block goes. `None` means it leaves the function,
    /// which is what an uncovered block does today on both paths.
    pub handler: Option<Handler>,
}

impl Block {
    pub fn new() -> Self {
        Self {
            params: Vec::new(),
            insts: Vec::new(),
            term: Terminator::Unset,
            handler: None,
        }
    }

    /// The first instruction a raise can come out of, by index.
    ///
    /// What licenses `Handler::args`: the edge can be taken at *any* raising
    /// point, so an argument has to be available at the earliest of them. The
    /// verifier turns that into a rule and the lowerer reads the stack there.
    pub fn first_raising(&self) -> Option<usize> {
        self.insts.iter().position(Inst::can_raise)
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
    /// The local a `*args` parameter binds, if there is one.
    ///
    /// Deliberately *not* counted in `param_count`. It arrives as one more
    /// `(value, tag)` pair, but it is not a parameter any caller passes
    /// positionally -- the extra positionals are packed into a tuple at the call
    /// site -- so counting it would have the parameter fixpoint join the first
    /// spare argument's tag into a local that always holds a tuple.
    pub vararg: Option<LocalId>,
    /// The local a `**kwargs` parameter binds, if there is one.
    ///
    /// Like `vararg`, not counted in `param_count`: extra keywords are packed
    /// into a dict at the call site and passed as one extra pair, so the
    /// dict's element type would otherwise join into the first spare
    /// positional's.
    pub kwarg: Option<LocalId>,
    /// Whether this unit is a generator, whose frame outlives each call and so
    /// cannot live in allocas. `degen` reads it; nothing else may.
    pub is_generator: bool,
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
            vararg: None,
            kwarg: None,
            is_generator: false,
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

    #[cfg(all(any(test, feature = "compact-ir"), target_os = "linux", target_pointer_width = "64"))]
    pub(crate) fn restore_snapshot_value_count(&mut self, count: u32) { self.next_value = count; }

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
