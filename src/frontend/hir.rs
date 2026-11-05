//! The source frontend's intermediate form: names resolved, spans attached.
//!
//! HIR sits between ruff's AST and `crate::ir` for one reason -- name
//! resolution. Whether `x` is a local slot, a module-level global, a compiled
//! function or a builtin is a scope question, and answering it while walking
//! expressions means answering it once per occurrence with the scope only half
//! built. `resolve` answers it for a whole function first; `lower` then walks a
//! tree where every name already says what it is.
//!
//! Everything here carries a `Span`, which is the property the bytecode
//! frontend cannot have: `dis` hands back offsets into a code object, and by
//! then the source is gone. A refusal or a runtime diagnostic can name a line
//! and a column because these are byte offsets into the file that produced them.

// Spans are attached to every node, and several are not read yet -- a refusal
// is raised where it is found, so the statement-level ones only matter once
// something downstream reports against source. They are kept rather than added
// per consumer because a node that carries a span sometimes is a node whose
// span is missing exactly when a diagnostic wants it.
#![allow(dead_code)]

/// A byte range in the source file. Ranges, not line/column pairs: the mapping
/// to a line is `parse::Source`'s job and only the *reported* spans need it, so
/// carrying the cheap form here keeps the tree small.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub struct Span {
    pub start: usize,
    pub end: usize,
}

impl Span {
    pub fn new(start: usize, end: usize) -> Self {
        Self { start, end }
    }
}

/// A whole compiled file. One `Function` per code unit, module body first, in
/// the order the bytecode frontend produces them so both paths key the same
/// compile on the same names.
#[derive(Debug)]
pub struct Module {
    pub name: String,
    pub functions: Vec<Function>,
}

#[derive(Debug)]
pub struct Function {
    /// `__main__:f`, matching `CodeUnit::name`. The compile keys everything on
    /// this, so it has to be spelled exactly as the bytecode frontend spells it.
    pub qualname: String,
    pub module: String,
    pub simple_name: String,
    /// Parameter names, in declaration order. Always a prefix of `locals`.
    pub params: Vec<String>,
    /// Every slot this function binds: parameters first, then the names its
    /// body assigns. A module body has none -- it binds globals.
    pub locals: Vec<String>,
    pub is_module_body: bool,
    pub body: Vec<Stmt>,
    pub span: Span,
}

/// Where a name lives, decided once by `resolve`.
#[derive(Clone, PartialEq, Eq, Debug)]
pub enum Place {
    /// A function-local slot. Named rather than indexed because `ir::Func`
    /// interns locals by name anyway, and a name survives a refusal message.
    Local(String),
    /// A module-level binding, qualified `module:name`, which is the key the
    /// IR's `LoadGlobal` and codegen's global table both use.
    Global(String),
}

#[derive(Clone, Debug)]
pub enum Stmt {
    /// An expression evaluated for its effect. The value is dropped, which in
    /// SSA means nothing at all has to happen to it.
    Expr(Expr),
    Assign {
        target: Place,
        value: Expr,
        span: Span,
    },
    If {
        test: Expr,
        then: Vec<Stmt>,
        orelse: Vec<Stmt>,
        span: Span,
    },
    While {
        test: Expr,
        body: Vec<Stmt>,
        span: Span,
    },
    /// `for target in iterable:`. The iterable is an ordinary expression --
    /// which one of `ir`'s loop shapes it becomes is decided from its tag,
    /// downstream, exactly as it is on the bytecode path.
    For {
        target: Place,
        iterable: Expr,
        body: Vec<Stmt>,
        span: Span,
    },
    Return {
        value: Option<Expr>,
        span: Span,
    },
    Break(Span),
    Continue(Span),
    /// `pass`, and the `def` statement of a nested-free program: the function
    /// is compiled as its own unit, so its definition site emits nothing.
    Pass,
}

#[derive(Clone, PartialEq, Debug)]
pub enum Const {
    None,
    Bool(bool),
    Int(i64),
    BigInt(String),
    Float(f64),
    Str(String),
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum BinOp {
    InPlace(&'static str),
    Add,
    Sub,
    Mul,
    MatMul,
    TrueDiv,
    FloorDiv,
    Mod,
    Pow,
    Shl,
    Shr,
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
    Is,
    IsNot,
    In,
    NotIn,
}

#[derive(Clone, Debug)]
pub enum Expr {
    Dict { pairs: Vec<(Expr, Expr)>, span: Span },
    Const(Const, Span),
    Load(Place, Span),
    Bin {
        op: BinOp,
        lhs: Box<Expr>,
        rhs: Box<Expr>,
        span: Span,
    },
    Un {
        op: UnOp,
        val: Box<Expr>,
        span: Span,
    },
    /// A comparison chain, already unfolded: `a < b < c` is two `Cmp`s joined
    /// by an `And`, which is what the language means and what the bytecode
    /// frontend gets from CPython having done the same.
    Cmp {
        op: CmpOp,
        lhs: Box<Expr>,
        rhs: Box<Expr>,
        span: Span,
    },
    /// `and` / `or`, short-circuiting. Two operands, not CPython's n-ary form:
    /// the lowering is a branch either way, and pairs mean one shape to lower.
    BoolOp {
        and: bool,
        lhs: Box<Expr>,
        rhs: Box<Expr>,
        span: Span,
    },
    /// `body if test else orelse`.
    IfExp {
        test: Box<Expr>,
        body: Box<Expr>,
        orelse: Box<Expr>,
        span: Span,
    },
    /// A call to another compiled unit, resolved here because the set of
    /// compiled units is known before any body is walked.
    CallStatic {
        /// The callee's *bare* name. `ir::Inst::CallStatic` accepts a qualified
        /// one, but the tag fixpoint resolves a callee by qualifying what it is
        /// handed, so a name that arrives already qualified resolves to
        /// nothing and leaves the callee's parameters at `Top`.
        func: String,
        args: Vec<Expr>,
        span: Span,
    },
    /// A call to a builtin the IR names. The set is closed -- an unknown name
    /// is a refusal, not a guess -- and `ir::Builtin` is that set.
    CallBuiltin {
        builtin: crate::ir::Builtin,
        args: Vec<Expr>,
        span: Span,
    },
    /// `range(...)`, with its three bounds made explicit. Its own node for the
    /// reason `ir::Inst::MakeRange` is its own instruction: the bounds are a
    /// compile-time side channel downstream, and anything that loses them
    /// silently iterates from zero by one.
    Range {
        start: Box<Expr>,
        end: Box<Expr>,
        step: Box<Expr>,
        span: Span,
    },
    /// `{a, b}`. Not a `Seq`: duplicates fold and the order is the table's,
    /// which is why the IR gives it a separate instruction too.
    Set {
        items: Vec<Expr>,
        span: Span,
    },
    /// `[a, b]` and `(a, b)`: the same allocation, differing in the tag.
    Seq {
        items: Vec<Expr>,
        tuple: bool,
        span: Span,
    },
    /// `container[index]`.
    Subscript {
        container: Box<Expr>,
        index: Box<Expr>,
        span: Span,
    },
}

impl Expr {
    pub fn span(&self) -> Span {
        match self {
            Expr::Const(_, span)
            | Expr::Load(_, span)
            | Expr::Bin { span, .. }
            | Expr::Un { span, .. }
            | Expr::Cmp { span, .. }
            | Expr::BoolOp { span, .. }
            | Expr::IfExp { span, .. }
            | Expr::CallStatic { span, .. }
            | Expr::CallBuiltin { span, .. }
            | Expr::Range { span, .. }
            | Expr::Set { span, .. }
            | Expr::Dict { span, .. }
            | Expr::Seq { span, .. }
            | Expr::Subscript { span, .. } => *span,
        }
    }
}
