//! AST → HIR: scopes resolved, subset enforced.
//!
//! Two jobs, and they are the same job. Deciding what `x` refers to is scope
//! analysis; deciding that `with` has no meaning here is subset analysis; both
//! are answered per name and per node while walking a tree whose scopes are
//! already known. So this walks each function twice -- once to collect what it
//! binds, once to build the HIR against that -- and everything it cannot place
//! comes back as a `Diagnostic` naming the construct and pointing at it.
//!
//! **Refusing is the contract.** A construct outside the subset must produce a
//! named error rather than a guess, because the whole program falls back to the
//! bytecode frontend on the strength of that answer. A silent misreading here
//! would compile to something that runs and is wrong, which no differential
//! test can distinguish from a slow day.

use std::collections::{BTreeSet, HashSet};

use ruff_python_ast as ast;
use ruff_text_size::Ranged;

use super::hir::{BinOp, CmpOp, Const, Expr, Function, Module, Place, Span, Stmt, UnOp};
use super::parse::{Diagnostic, Source};
use crate::ir::Builtin;

type Fallible<T> = Result<T, Diagnostic>;

fn span_of(node: &impl Ranged) -> Span {
    let range = node.range();
    Span::new(range.start().to_usize(), range.end().to_usize())
}

/// What the module binds at its top level, gathered before any body is walked.
///
/// Both halves have to be known first: a function calling `helper` needs the
/// name to be a callee rather than an undefined global, and a function reading
/// `LIMIT` needs it to be a global rather than a typo -- and either may be
/// written below the function that uses it.
struct ModuleScope {
    /// Bare names of the module's `def`s.
    functions: HashSet<String>,
    /// Bare names of its module-level variables.
    globals: HashSet<String>,
}

pub struct Resolver<'a> {
    source: &'a Source,
    module: String,
    scope: ModuleScope,
    /// The function being walked: its locals, or `None` in the module body,
    /// where every binding is a global.
    locals: Option<HashSet<String>>,
    /// The locals every path to the statement being walked has assigned.
    /// A read of any other local is refused, which sends the program to the
    /// stack lowering: that one marks the read and raises UnboundLocalError
    /// when it misses, as CPython does (`ir::lower::mark_unbound_checks`).
    assigned: HashSet<String>,
    /// Qualified names of every module-level variable, for the compile's
    /// globals table. Collected here because the bytecode path collects it from
    /// `STORE_NAME`, and a source unit has no instructions to scan.
    pub module_globals: BTreeSet<String>,
    /// Every string constant the program mentions, in first-seen order. Same
    /// reason: the compile interns these off the bytecode, and there is none.
    pub strings: Vec<String>,
    seen_strings: HashSet<String>,
    /// Whether the program needs the list tables. A tuple is a list at runtime,
    /// so both turn this on.
    pub uses_list: bool,
    /// Whether it needs the dict tables. Only `dict()` can reach them from
    /// inside the subset -- a dict literal is refused -- but the flag has to be
    /// right for the one that can.
    pub uses_dict: bool,
    /// Whether it builds a set. Nothing in the compile gates on this yet -- the
    /// set tables live in the runtime and cost a program that never touches
    /// them nothing -- so it is carried for the report rather than for codegen.
    pub uses_set: bool,
}

/// Resolve a parsed module into HIR.
pub fn resolve(source: &Source, module_name: &str, tree: &ast::ModModule) -> Fallible<Resolved> {
    let scope = collect_module_scope(source, &tree.body)?;
    let mut resolver = Resolver {
        source,
        module: module_name.to_owned(),
        scope,
        locals: None,
        assigned: HashSet::new(),
        module_globals: BTreeSet::new(),
        strings: Vec::new(),
        seen_strings: HashSet::new(),
        uses_list: false,
        uses_dict: false,
        uses_set: false,
    };

    // The module body first, then each `def`, which is the order the bytecode
    // frontend emits units in (`convert_code` walks `co_consts` after the code
    // object itself). Downstream keys everything by name, but the module body
    // being first is what `main` relies on to run the initialiser.
    let mut functions = vec![resolver.module_body(&tree.body)?];
    for stmt in &tree.body {
        if let ast::Stmt::FunctionDef(def) = stmt {
            functions.push(resolver.function(def)?);
        }
    }

    for name in &resolver.scope.globals {
        resolver
            .module_globals
            .insert(format!("{module_name}:{name}"));
    }

    Ok(Resolved {
        module: Module {
            name: module_name.to_owned(),
            functions,
        },
        module_globals: resolver.module_globals,
        strings: resolver.strings,
        uses_list: resolver.uses_list,
        uses_dict: resolver.uses_dict,
        uses_set: resolver.uses_set,
    })
}

/// HIR plus the whole-program facts a source unit has no bytecode to yield.
pub struct Resolved {
    pub module: Module,
    pub module_globals: BTreeSet<String>,
    pub strings: Vec<String>,
    pub uses_list: bool,
    pub uses_dict: bool,
    pub uses_set: bool,
}

fn collect_module_scope(source: &Source, body: &[ast::Stmt]) -> Fallible<ModuleScope> {
    let mut functions = HashSet::new();
    let mut globals = HashSet::new();
    for stmt in body {
        match stmt {
            ast::Stmt::FunctionDef(def) => {
                if !def.decorator_list.is_empty() {
                    return Err(source.diagnose(span_of(def), "a decorator is not supported"));
                }
                if def.is_async {
                    return Err(source.diagnose(span_of(def), "`async def` is not supported"));
                }
                if !functions.insert(def.name.to_string()) {
                    return Err(source.diagnose(
                        span_of(def),
                        format!("`{}` is defined more than once", def.name),
                    ));
                }
            }
            _ => collect_bindings(stmt, &mut globals),
        }
    }
    // A name that is both a `def` and an assigned variable has two answers to
    // "what does this refer to", and which one wins would depend on where the
    // reference is. The bytecode path resolves it dynamically through the
    // global; this frontend refuses rather than pick.
    if let Some(name) = functions.iter().find(|name| globals.contains(*name)) {
        let span = body
            .iter()
            .find(|stmt| matches!(stmt, ast::Stmt::FunctionDef(def) if def.name.as_str() == name))
            .map(span_of)
            .unwrap_or(Span::new(0, 0));
        return Err(source.diagnose(
            span,
            format!("`{name}` is both a function and a variable"),
        ));
    }
    Ok(ModuleScope { functions, globals })
}

/// Names a statement binds, gathered recursively through nested blocks.
///
/// Deliberately syntactic: a name assigned anywhere in a scope is a slot of
/// that scope for the whole of it, even before the assignment runs. That is
/// Python's rule, and the reason `x = x + 1` with no prior `x` is an error
/// rather than a global read.
fn collect_bindings(stmt: &ast::Stmt, into: &mut HashSet<String>) {
    let bind = |target: &ast::Expr, into: &mut HashSet<String>| {
        if let ast::Expr::Name(name) = target {
            into.insert(name.id.to_string());
        }
    };
    match stmt {
        ast::Stmt::Assign(assign) => {
            for target in &assign.targets {
                bind(target, into);
            }
        }
        ast::Stmt::AugAssign(assign) => bind(&assign.target, into),
        ast::Stmt::AnnAssign(assign) => {
            if assign.value.is_some() {
                bind(&assign.target, into);
            }
        }
        ast::Stmt::For(loop_) => {
            bind(&loop_.target, into);
            for inner in loop_.body.iter().chain(loop_.orelse.iter()) {
                collect_bindings(inner, into);
            }
        }
        ast::Stmt::While(loop_) => {
            for inner in loop_.body.iter().chain(loop_.orelse.iter()) {
                collect_bindings(inner, into);
            }
        }
        ast::Stmt::If(branch) => {
            for inner in &branch.body {
                collect_bindings(inner, into);
            }
            for clause in &branch.elif_else_clauses {
                for inner in &clause.body {
                    collect_bindings(inner, into);
                }
            }
        }
        _ => {}
    }
}

impl<'a> Resolver<'a> {
    fn refuse<T>(&self, span: Span, message: impl Into<String>) -> Fallible<T> {
        Err(self.source.diagnose(span, message))
    }

    fn qualname(&self, name: &str) -> String {
        format!("{}:{}", self.module, name)
    }

    fn module_body(&mut self, body: &[ast::Stmt]) -> Fallible<Function> {
        self.locals = None;
        let span = Span::new(0, self.source.text.len());
        let statements = self.block(body)?;
        Ok(Function {
            qualname: self.qualname("<module>"),
            module: self.module.clone(),
            simple_name: "<module>".to_owned(),
            params: Vec::new(),
            locals: Vec::new(),
            is_module_body: true,
            body: statements,
            span,
        })
    }

    fn function(&mut self, def: &ast::StmtFunctionDef) -> Fallible<Function> {
        let span = span_of(def);
        let parameters = &def.parameters;
        if parameters.vararg.is_some() {
            return self.refuse(span, "a `*args` parameter is not supported yet");
        }
        if parameters.kwarg.is_some() {
            return self.refuse(span, "a `**kwargs` parameter is not supported");
        }
        if !parameters.kwonlyargs.is_empty() {
            return self.refuse(span, "a keyword-only parameter is not supported yet");
        }
        let mut params = Vec::new();
        for parameter in parameters.posonlyargs.iter().chain(parameters.args.iter()) {
            if parameter.default.is_some() {
                return self.refuse(
                    span_of(parameter),
                    "a parameter default is not supported yet",
                );
            }
            params.push(parameter.parameter.name.to_string());
        }

        // Parameters are slots too, and they come first so `LocalId` and the
        // call site's argument order are the same list.
        let mut bound: HashSet<String> = params.iter().cloned().collect();
        for stmt in &def.body {
            collect_bindings(stmt, &mut bound);
        }
        let mut locals = params.clone();
        for name in &bound {
            if !locals.contains(name) {
                locals.push(name.clone());
            }
        }
        // Sorted after the parameters so the order does not depend on a hash
        // iteration, which would make the printed IR differ run to run.
        locals[params.len()..].sort();

        self.locals = Some(bound);
        self.assigned = params.iter().cloned().collect();
        let body = self.block(&def.body)?;
        self.locals = None;

        Ok(Function {
            qualname: self.qualname(&def.name),
            module: self.module.clone(),
            simple_name: def.name.to_string(),
            params,
            locals,
            is_module_body: false,
            body,
            span,
        })
    }

    fn block(&mut self, body: &[ast::Stmt]) -> Fallible<Vec<Stmt>> {
        let mut out = Vec::new();
        for stmt in body {
            out.push(self.stmt(stmt)?);
        }
        Ok(out)
    }

    fn stmt(&mut self, stmt: &ast::Stmt) -> Fallible<Stmt> {
        let span = span_of(stmt);
        match stmt {
            // A `def` at module level is compiled as its own unit and reached
            // by name, so its definition site has nothing to emit. A `def`
            // anywhere else is a closure, which pyib does not model.
            ast::Stmt::FunctionDef(def) => match self.locals.is_none() {
                true => Ok(Stmt::Pass),
                false => self.refuse(span_of(def), "a nested `def` is not supported"),
            },
            ast::Stmt::Pass(_) => Ok(Stmt::Pass),
            ast::Stmt::Expr(expr) => Ok(Stmt::Expr(self.expr(&expr.value)?)),
            ast::Stmt::Assign(assign) => {
                let [target] = &assign.targets[..] else {
                    return self.refuse(span, "chained assignment is not supported yet");
                };
                let value = self.expr(&assign.value)?;
                let target = self.target(target)?;
                Ok(Stmt::Assign {
                    target,
                    value,
                    span,
                })
            }
            // `x: int = 1` is an ordinary assignment; a bare `x: int` exists
            // only to write `__annotations__`, which pyib has nothing to write
            // it to. The bytecode frontend erases annotations for the same
            // reason -- see `EraseAnnotations` in python_bridge.rs.
            ast::Stmt::AnnAssign(assign) => match &assign.value {
                None => Ok(Stmt::Pass),
                Some(value) => {
                    let value = self.expr(value)?;
                    let target = self.target(&assign.target)?;
                    Ok(Stmt::Assign {
                        target,
                        value,
                        span,
                    })
                }
            },
            ast::Stmt::AugAssign(assign) => {
                let op = self.bin_op(assign.op, span)?;
                let op = BinOp::InPlace(match op {
                    BinOp::Add => "+=", BinOp::Sub => "-=", BinOp::Mul => "*=",
                    BinOp::TrueDiv => "/=", BinOp::FloorDiv => "//=", BinOp::Mod => "%=",
                    BinOp::Pow => "**=", BinOp::InPlace(_) => unreachable!(),
                    BinOp::MatMul => return self.refuse(span, "array @= is not supported"),
                    BinOp::Shl => "<<=", BinOp::Shr => ">>=",
                });
                if let ast::Expr::Name(name) = assign.target.as_ref() {
                    self.check_assigned(&name.id, span_of(assign.target.as_ref()))?;
                }
                let target = self.target(&assign.target)?;
                let lhs = Expr::Load(target.clone(), span_of(assign.target.as_ref()));
                let rhs = self.expr(&assign.value)?;
                Ok(Stmt::Assign {
                    target,
                    value: Expr::Bin {
                        op,
                        lhs: Box::new(lhs),
                        rhs: Box::new(rhs),
                        span,
                    },
                    span,
                })
            }
            ast::Stmt::Return(ret) => {
                let value = match &ret.value {
                    Some(value) => Some(self.expr(value)?),
                    None => None,
                };
                self.unreachable();
                Ok(Stmt::Return { value, span })
            }
            ast::Stmt::If(branch) => self.if_stmt(branch),
            ast::Stmt::While(loop_) => {
                if !loop_.orelse.is_empty() {
                    return self.refuse(span, "`while ... else` is not supported");
                }
                let test = self.expr(&loop_.test)?;
                // The body may not run, and runs first with what was assigned
                // before the loop; a later iteration only ever has more.
                let before = self.assigned.clone();
                let body = self.block(&loop_.body)?;
                self.assigned = before;
                Ok(Stmt::While { test, body, span })
            }
            ast::Stmt::For(loop_) => {
                if loop_.is_async {
                    return self.refuse(span, "`async for` is not supported");
                }
                if !loop_.orelse.is_empty() {
                    return self.refuse(span, "`for ... else` is not supported");
                }
                let iterable = self.expr(&loop_.iter)?;
                let before = self.assigned.clone();
                let target = self.target(&loop_.target)?;
                let body = self.block(&loop_.body)?;
                self.assigned = before;
                Ok(Stmt::For {
                    target,
                    iterable,
                    body,
                    span,
                })
            }
            ast::Stmt::Break(_) => {
                self.unreachable();
                Ok(Stmt::Break(span))
            }
            ast::Stmt::Continue(_) => {
                self.unreachable();
                Ok(Stmt::Continue(span))
            }
            ast::Stmt::ClassDef(_) => self.refuse(span, "`class` is not supported yet"),
            ast::Stmt::Import(_) | ast::Stmt::ImportFrom(_) => {
                self.refuse(span, "`import` is not supported yet")
            }
            ast::Stmt::Try(_) => self.refuse(span, "`try` is not supported yet"),
            ast::Stmt::Raise(_) => self.refuse(span, "`raise` is not supported yet"),
            ast::Stmt::With(_) => self.refuse(span, "`with` is not supported yet"),
            ast::Stmt::Assert(_) => self.refuse(span, "`assert` is not supported yet"),
            ast::Stmt::Match(_) => self.refuse(span, "`match` is not supported yet"),
            ast::Stmt::Global(_) => self.refuse(span, "`global` is not supported yet"),
            ast::Stmt::Nonlocal(_) => self.refuse(span, "`nonlocal` is not supported"),
            ast::Stmt::Delete(_) => self.refuse(span, "`del` is not supported"),
            other => self.refuse(span, format!("{} is not supported", statement_name(other))),
        }
    }

    /// `if` and its `elif`/`else` chain. ruff keeps the chain flat, with each
    /// `elif` a clause carrying a test; Python's meaning is nested, so this
    /// rebuilds the nesting from the tail up.
    fn if_stmt(&mut self, branch: &ast::StmtIf) -> Fallible<Stmt> {
        let span = span_of(branch);
        let test = self.expr(&branch.test)?;
        // Every clause starts from what was assigned before the `if` (a test
        // assigns nothing: `:=` is refused), and what follows has only what
        // every clause -- or, with no `else`, the fall-through -- assigned.
        let before = self.assigned.clone();
        let then = self.block(&branch.body)?;
        let mut after = std::mem::replace(&mut self.assigned, before.clone());
        if !branch.elif_else_clauses.iter().any(|clause| clause.test.is_none()) {
            after.retain(|name| before.contains(name));
        }

        let mut orelse: Vec<Stmt> = Vec::new();
        for clause in branch.elif_else_clauses.iter().rev() {
            self.assigned = before.clone();
            let body = self.block(&clause.body)?;
            after.retain(|name| self.assigned.contains(name));
            orelse = match &clause.test {
                // `else`: the tail, and there is at most one.
                None => body,
                Some(test) => {
                    // Tests run before any clause body.
                    let clause_end = std::mem::replace(&mut self.assigned, before.clone());
                    let test = self.expr(test)?;
                    self.assigned = clause_end;
                    vec![Stmt::If {
                        test,
                        then: body,
                        orelse,
                        span: span_of(clause),
                    }]
                }
            };
        }

        self.assigned = after;
        Ok(Stmt::If {
            test,
            then,
            orelse,
            span,
        })
    }

    /// After a `return`, `break` or `continue`: nothing that follows in the
    /// block runs from here, so this path constrains no later read.
    fn unreachable(&mut self) {
        if let Some(locals) = &self.locals {
            self.assigned = locals.clone();
        }
    }

    fn check_assigned(&self, name: &str, span: Span) -> Fallible<()> {
        if self.is_local(name) && !self.assigned.contains(name) {
            return self.refuse(span, format!("`{name}` may be read before it is assigned"));
        }
        Ok(())
    }

    /// The place an assignment writes.
    fn target(&mut self, target: &ast::Expr) -> Fallible<Place> {
        let span = span_of(target);
        match target {
            ast::Expr::Name(name) => Ok(self.place(&name.id)),
            ast::Expr::Tuple(_) | ast::Expr::List(_) => {
                self.refuse(span, "unpacking assignment is not supported yet")
            }
            ast::Expr::Attribute(_) => self.refuse(span, "attribute assignment is not supported yet"),
            ast::Expr::Subscript(_) => self.refuse(span, "item assignment is not supported yet"),
            _ => self.refuse(span, "this assignment target is not supported"),
        }
    }

    /// Where a bound name lives. In a function it is a local unless the
    /// function never binds it; in a module body every binding is a global,
    /// which is what `STORE_NAME` means there.
    fn place(&mut self, name: &str) -> Place {
        match &self.locals {
            Some(locals) if locals.contains(name) => {
                self.assigned.insert(name.to_owned());
                Place::Local(name.to_owned())
            }
            _ => {
                self.scope.globals.insert(name.to_owned());
                Place::Global(name.to_owned())
            }
        }
    }

    fn expr(&mut self, expr: &ast::Expr) -> Fallible<Expr> {
        let span = span_of(expr);
        match expr {
            ast::Expr::NumberLiteral(literal) => match &literal.value {
                ast::Number::Int(value) => {
                    let decimal = crate::numeric::source_integer_decimal(&value.to_string());
                    let value = match crate::numeric::small_integer(&decimal) {
                        Some(value) => Const::Int(value),
                        _ => Const::BigInt(decimal),
                    };
                    Ok(Expr::Const(value, span))
                }
                ast::Number::Float(value) => Ok(Expr::Const(Const::Float(*value), span)),
                ast::Number::Complex { .. } => self.refuse(span, "complex numbers are not supported"),
            },
            ast::Expr::StringLiteral(literal) => {
                let value = literal.value.to_str().to_owned();
                self.intern(&value);
                Ok(Expr::Const(Const::Str(value), span))
            }
            ast::Expr::BooleanLiteral(literal) => Ok(Expr::Const(Const::Bool(literal.value), span)),
            ast::Expr::NoneLiteral(_) => Ok(Expr::Const(Const::None, span)),
            ast::Expr::Name(name) => self.load(&name.id, span),
            ast::Expr::BinOp(binary) => {
                let op = self.bin_op(binary.op, span)?;
                let lhs = Box::new(self.expr(&binary.left)?);
                let rhs = Box::new(self.expr(&binary.right)?);
                Ok(Expr::Bin { op, lhs, rhs, span })
            }
            ast::Expr::UnaryOp(unary) => {
                let op = match unary.op {
                    ast::UnaryOp::USub => UnOp::Neg,
                    ast::UnaryOp::Not => UnOp::Not,
                    // `+x` is the identity for every type pyib has.
                    ast::UnaryOp::UAdd => return self.expr(&unary.operand),
                    ast::UnaryOp::Invert => {
                        return self.refuse(span, "`~` is not supported")
                    }
                };
                let val = self.expr(&unary.operand)?;
                if op == UnOp::Neg {
                    match val {
                        Expr::Const(Const::BigInt(decimal), _) => {
                            let negative = decimal.strip_prefix('-').map(str::to_owned)
                                .unwrap_or_else(|| format!("-{decimal}"));
                            let value = crate::numeric::small_integer(&negative)
                                .map(Const::Int).unwrap_or(Const::BigInt(negative));
                            return Ok(Expr::Const(value, span));
                        }
                        Expr::Const(Const::Int(value), _) => {
                            let value = match value.checked_neg() {
                                Some(value) => Const::Int(value),
                                None => Const::BigInt(value.to_string().trim_start_matches('-').to_owned()),
                            };
                            return Ok(Expr::Const(value, span));
                        }
                        _ => {}
                    }
                }
                let val = Box::new(val);
                Ok(Expr::Un { op, val, span })
            }
            ast::Expr::Compare(compare) => self.compare(compare),
            ast::Expr::BoolOp(bool_op) => {
                let and = matches!(bool_op.op, ast::BoolOp::And);
                let mut values = bool_op.values.iter();
                let first = values
                    .next()
                    .expect("the parser never builds an empty boolean operation");
                let mut acc = self.expr(first)?;
                for value in values {
                    let rhs = self.expr(value)?;
                    acc = Expr::BoolOp {
                        and,
                        lhs: Box::new(acc),
                        rhs: Box::new(rhs),
                        span,
                    };
                }
                Ok(acc)
            }
            ast::Expr::If(conditional) => {
                let test = Box::new(self.expr(&conditional.test)?);
                let body = Box::new(self.expr(&conditional.body)?);
                let orelse = Box::new(self.expr(&conditional.orelse)?);
                Ok(Expr::IfExp {
                    test,
                    body,
                    orelse,
                    span,
                })
            }
            ast::Expr::Call(call) => self.call(call),
            ast::Expr::List(list) => {
                self.uses_list = true;
                let items = list
                    .elts
                    .iter()
                    .map(|item| self.expr(item))
                    .collect::<Fallible<Vec<_>>>()?;
                Ok(Expr::Seq {
                    items,
                    tuple: false,
                    span,
                })
            }
            ast::Expr::Tuple(tuple) => {
                self.uses_list = true;
                let items = tuple
                    .elts
                    .iter()
                    .map(|item| self.expr(item))
                    .collect::<Fallible<Vec<_>>>()?;
                Ok(Expr::Seq {
                    items,
                    tuple: true,
                    span,
                })
            }
            ast::Expr::Subscript(subscript) => {
                if matches!(subscript.slice.as_ref(), ast::Expr::Slice(_)) {
                    return self.refuse(span, "a slice is not supported yet");
                }
                let container = Box::new(self.expr(&subscript.value)?);
                let index = Box::new(self.expr(&subscript.slice)?);
                Ok(Expr::Subscript {
                    container,
                    index,
                    span,
                })
            }
            ast::Expr::Attribute(attribute) => self.refuse(
                span,
                format!("`.{}` is not supported yet", attribute.attr),
            ),
            ast::Expr::FString(_) => self.refuse(span, "an f-string is not supported yet"),
            ast::Expr::ListComp(_) | ast::Expr::SetComp(_) | ast::Expr::DictComp(_) => {
                self.refuse(span, "a comprehension is not supported yet")
            }
            ast::Expr::Dict(dict) => {
                self.uses_dict = true;
                let mut pairs = Vec::new();
                for item in &dict.items {
                    let Some(key) = &item.key else { return self.refuse(span, "dictionary unpacking is not supported yet"); };
                    pairs.push((self.expr(key)?, self.expr(&item.value)?));
                }
                Ok(Expr::Dict { pairs, span })
            },
            ast::Expr::Set(set) => {
                // A set holds its members in the list tables only while they are
                // on their way in -- `pyib_set_from_list` takes a list -- so the
                // program needs them either way.
                self.uses_list = true;
                self.uses_set = true;
                let items = set
                    .elts
                    .iter()
                    .map(|item| self.expr(item))
                    .collect::<Fallible<Vec<_>>>()?;
                Ok(Expr::Set { items, span })
            }
            ast::Expr::Lambda(_) => self.refuse(span, "`lambda` is not supported"),
            ast::Expr::Named(_) => self.refuse(span, "`:=` is not supported yet"),
            ast::Expr::Yield(_) | ast::Expr::YieldFrom(_) => {
                self.refuse(span, "`yield` is not supported yet")
            }
            ast::Expr::Starred(_) => self.refuse(span, "a starred argument is not supported yet"),
            _ => self.refuse(span, "this expression is not supported"),
        }
    }

    /// A comparison chain. `a < b < c` means `a < b and b < c` with `b`
    /// evaluated once; pyib's subset has no way to name that temporary, so a
    /// chain whose middle is anything but a name or a literal is refused rather
    /// than evaluated twice.
    fn compare(&mut self, compare: &ast::ExprCompare) -> Fallible<Expr> {
        let span = span_of(compare);
        let mut lhs_ast: &ast::Expr = &compare.left;
        let mut acc: Option<Expr> = None;
        for (index, op) in compare.ops.iter().enumerate() {
            let rhs_ast = &compare.comparators[index];
            if index > 0 && !is_repeatable(lhs_ast) {
                return self.refuse(
                    span_of(lhs_ast),
                    "a chained comparison is only supported when its middle is a name or a literal",
                );
            }
            let op = match op {
                ast::CmpOp::Eq => CmpOp::Eq,
                ast::CmpOp::NotEq => CmpOp::Ne,
                ast::CmpOp::Lt => CmpOp::Lt,
                ast::CmpOp::LtE => CmpOp::Le,
                ast::CmpOp::Gt => CmpOp::Gt,
                ast::CmpOp::GtE => CmpOp::Ge,
                ast::CmpOp::Is => CmpOp::Is,
                ast::CmpOp::IsNot => CmpOp::IsNot,
                ast::CmpOp::In => CmpOp::In,
                ast::CmpOp::NotIn => CmpOp::NotIn,
            };
            let lhs = Box::new(self.expr(lhs_ast)?);
            let rhs = Box::new(self.expr(rhs_ast)?);
            let step = Expr::Cmp {
                op,
                lhs,
                rhs,
                span: span_of(rhs_ast),
            };
            acc = Some(match acc {
                None => step,
                Some(previous) => Expr::BoolOp {
                    and: true,
                    lhs: Box::new(previous),
                    rhs: Box::new(step),
                    span,
                },
            });
            lhs_ast = rhs_ast;
        }
        Ok(acc.expect("the parser never builds a comparison with no operator"))
    }

    fn call(&mut self, call: &ast::ExprCall) -> Fallible<Expr> {
        let span = span_of(call);
        if !call.arguments.keywords.is_empty() {
            return self.refuse(span, "a keyword argument is not supported yet");
        }
        let ast::Expr::Name(callee) = call.func.as_ref() else {
            return self.refuse(span, "only a call to a named function is supported");
        };
        let name = callee.id.as_str();

        // A local shadows everything: `def f(len): return len(x)` calls the
        // parameter, not the builtin. pyib has no first-class functions, so
        // that is a refusal rather than a dispatch.
        if self.is_local(name) || self.scope.globals.contains(name) {
            return self.refuse(span, format!("calling the variable `{name}` is not supported"));
        }

        let mut args = Vec::new();
        for arg in call.arguments.args.iter() {
            args.push(self.expr(arg)?);
        }

        // A user function wins over a builtin of the same name, which is the
        // rule the bytecode lowerer applies too: a program defining its own
        // `bool` calls its own.
        if self.scope.functions.contains(name) {
            return Ok(Expr::CallStatic {
                // Bare, not qualified. `Inst::CallStatic` accepts either, but
                // the tag fixpoint resolves a callee with `Symbols::resolve`,
                // which qualifies what it is given -- so a name already
                // carrying `__main__:` resolves to `__main__:__main__:s`,
                // misses, and the callee's parameters never get seeded. The
                // symptom is subtle rather than loud: every parameter stays
                // `Top`, so a range passed to a function iterates from zero.
                func: name.to_owned(),
                args,
                span,
            });
        }

        if name == "range" {
            return self.range(args, span);
        }

        let Some(builtin) = Builtin::from_name(name) else {
            return self.refuse(span, format!("`{name}` is not a function this program defines"));
        };
        // Everything that builds or walks a sequence needs the list tables,
        // which the bytecode path learns from the same set of names.
        if matches!(
            builtin,
            Builtin::List
                | Builtin::Tuple
                | Builtin::Reversed
                | Builtin::Sum
                | Builtin::Min
                | Builtin::Max
                | Builtin::Sorted
                | Builtin::Enumerate
                | Builtin::Zip
                | Builtin::Any
                | Builtin::All
                | Builtin::DivMod
                | Builtin::Map
        ) {
            self.uses_list = true;
        }
        if builtin == Builtin::Dict {
            self.uses_dict = true;
        }
        if builtin == Builtin::Set {
            self.uses_set = true;
            self.uses_list = true;
        }
        Ok(Expr::CallBuiltin {
            builtin,
            args,
            span,
        })
    }

    /// `range(stop)`, `range(start, stop)`, `range(start, stop, step)`. The
    /// missing bounds are materialised here rather than left implicit, because
    /// everything downstream reads all three off the instruction.
    fn range(&mut self, args: Vec<Expr>, span: Span) -> Fallible<Expr> {
        let zero = Expr::Const(Const::Int(0), span);
        let one = Expr::Const(Const::Int(1), span);
        let mut args = args.into_iter();
        let (start, end, step) = match (args.next(), args.next(), args.next(), args.next()) {
            (Some(end), None, None, None) => (zero, end, one),
            (Some(start), Some(end), None, None) => (start, end, one),
            (Some(start), Some(end), Some(step), None) => (start, end, step),
            _ => return self.refuse(span, "`range` takes one to three arguments"),
        };
        Ok(Expr::Range {
            start: Box::new(start),
            end: Box::new(end),
            step: Box::new(step),
            span,
        })
    }

    fn load(&mut self, name: &str, span: Span) -> Fallible<Expr> {
        if self.is_local(name) {
            self.check_assigned(name, span)?;
            return Ok(Expr::Load(Place::Local(name.to_owned()), span));
        }
        if self.scope.globals.contains(name) {
            return Ok(Expr::Load(Place::Global(name.to_owned()), span));
        }
        // A function or a builtin read outside call position would have to
        // become a value, and pyib's `MakeFunction` / `FunctionRef` pair is not
        // wired through this frontend yet. Naming which it was makes the
        // refusal actionable.
        if self.scope.functions.contains(name) {
            return self.refuse(span, format!("using the function `{name}` as a value"));
        }
        if Builtin::from_name(name).is_some() || name == "range" {
            return self.refuse(span, format!("using the builtin `{name}` as a value"));
        }
        self.refuse(span, format!("`{name}` is not defined"))
    }

    fn is_local(&self, name: &str) -> bool {
        self.locals
            .as_ref()
            .is_some_and(|locals| locals.contains(name))
    }

    fn intern(&mut self, value: &str) {
        if self.seen_strings.insert(value.to_owned()) {
            self.strings.push(value.to_owned());
        }
    }

    fn bin_op(&self, op: ast::Operator, span: Span) -> Fallible<BinOp> {
        match op {
            ast::Operator::Add => Ok(BinOp::Add),
            ast::Operator::Sub => Ok(BinOp::Sub),
            ast::Operator::Mult => Ok(BinOp::Mul),
            ast::Operator::MatMult => Ok(BinOp::MatMul),
            ast::Operator::Div => Ok(BinOp::TrueDiv),
            ast::Operator::FloorDiv => Ok(BinOp::FloorDiv),
            ast::Operator::Mod => Ok(BinOp::Mod),
            ast::Operator::Pow => Ok(BinOp::Pow),
            ast::Operator::LShift => Ok(BinOp::Shl),
            ast::Operator::RShift => Ok(BinOp::Shr),
            // Other bit operations remain outside the source subset.
            ast::Operator::BitOr
            | ast::Operator::BitXor
            | ast::Operator::BitAnd => self.refuse(span, "this operator is not supported"),
        }
    }
}

/// Whether an expression can be evaluated twice with the same result and no
/// effect, which is what a chained comparison's middle operand needs.
fn is_repeatable(expr: &ast::Expr) -> bool {
    matches!(
        expr,
        ast::Expr::Name(_)
            | ast::Expr::NumberLiteral(_)
            | ast::Expr::StringLiteral(_)
            | ast::Expr::BooleanLiteral(_)
            | ast::Expr::NoneLiteral(_)
    )
}

fn statement_name(stmt: &ast::Stmt) -> &'static str {
    match stmt {
        ast::Stmt::TypeAlias(_) => "a type alias",
        ast::Stmt::IpyEscapeCommand(_) => "an IPython escape",
        _ => "this statement",
    }
}
