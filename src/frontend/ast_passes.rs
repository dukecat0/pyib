//! Whole-module AST pre-passes mirroring `src/python_bridge/` so
//! `PYIB_FRONTEND=source-only` lowers the same static idioms without invoking
//! CPython or importing unsupported stdlib modules.

use std::collections::{HashMap, HashSet};

use ruff_python_ast as ast;
use ruff_python_ast::visitor::Visitor;
use ruff_text_size::{Ranged, TextRange};

pub(super) const OVERLOAD_MODULE: &str = "$pyib$typing";
pub(super) const OVERLOAD_DUMMY: &str = "$pyib$overload_dummy$";
pub(super) const NAMEDTUPLE_LAYOUT: &str = "$pyib$namedtuple_layout$";
pub(super) const NAMEDTUPLE_PREFIX: &str = "$pyib$tuple_default$";

pub(super) fn overload_dummy_stmt() -> ast::Stmt {
    let mut stmt = parse_stmt(
        "def _placeholder(*args, **kwargs):\n    raise NotImplementedError(\"You should not call an overloaded function. A series of @overload-decorated functions outside a stub module should always be followed by an implementation that is not @overload-ed.\")\n",
    );
    if let ast::Stmt::FunctionDef(ref mut f) = stmt {
        f.name = ast::Identifier::new(OVERLOAD_DUMMY, f.name.range());
    }
    stmt
}

const ZIP_STAR_HELPER_SRC: &str = "\
def _pyib_zip_star(rows):
    columns = [list(row) for row in rows]
    if not columns:
        return []
    width = len(columns[0])
    for column in columns:
        if len(column) < width:
            width = len(column)
    result = []
    for i in range(width):
        row = []
        for column in columns:
            row.append(column[i])
        result.append(tuple(row))
    return result
";

const PARTIAL_HELPER_SRC: &str = "\
def _pyib_partial(function, *bound, **bound_keywords):
    def call(*args, **keywords):
        merged = dict(bound_keywords)
        merged.update(keywords)
        return function(*bound, *args, **merged)
    return call
";

const REDUCE_HELPER_SRC: &str = "\
def _pyib_reduce(function, iterable, *initial):
    values = list(iterable)
    if initial:
        result = initial[0]
        rest = values
    else:
        if not values:
            raise TypeError('reduce() of empty iterable with no initial value')
        result = values[0]
        rest = values[1:]
    for value in rest:
        result = function(result, value)
    return result
";

const BUILTIN_VALUES: &[&str] = &[
    "len", "abs", "repr", "ord", "chr", "hex", "sorted", "reversed", "sum", "any", "all", "min",
    "max", "round", "iter", "hash", "id", "next",
];

const FUNCTOOLS_SUPPORTED: &[&str] = &["reduce", "lru_cache", "cache", "wraps", "partial"];
const FUNCTOOLS_DECORATORS: &[&str] = &["lru_cache", "cache", "wraps"];

const NAMEDTUPLE_RUNTIME_HOOKS: &[&str] = &[
    "__abs__", "__abstractmethods__", "__add__", "__aenter__", "__aexit__", "__aiter__",
    "__alloc__", "__and__", "__anext__", "__annotations__", "__await__", "__base__", "__bases__",
    "__basicsize__", "__bool__", "__buffer__", "__bytes__", "__call__", "__ceil__", "__class__",
    "__class_getitem__", "__complex__", "__contains__", "__del__", "__delattr__", "__delete__",
    "__delitem__", "__dict__", "__dictoffset__", "__dir__", "__divmod__", "__doc__", "__enter__",
    "__eq__", "__exit__", "__flags__", "__float__", "__floor__", "__floordiv__", "__format__",
    "__fspath__", "__ge__", "__get__", "__getattr__", "__getattribute__", "__getformat__",
    "__getinitargs__", "__getitem__", "__getnewargs__", "__getnewargs_ex__", "__gt__", "__hash__",
    "__iadd__", "__iand__", "__ifloordiv__", "__ilshift__", "__imatmul__", "__imod__", "__imul__",
    "__index__", "__init__", "__init_subclass__", "__instancecheck__", "__int__", "__invert__",
    "__ior__", "__ipow__", "__irshift__", "__isub__", "__itemsize__", "__iter__", "__itruediv__",
    "__ixor__", "__le__", "__len__", "__length_hint__", "__lshift__", "__lt__", "__matmul__",
    "__missing__", "__mod__", "__module__", "__mro__", "__mro_entries__", "__mul__", "__name__",
    "__ne__", "__neg__", "__new__", "__next__", "__or__", "__pos__", "__pow__", "__prepare__",
    "__qualname__", "__radd__", "__rand__", "__rdivmod__", "__reduce__", "__reduce_ex__",
    "__release_buffer__", "__repr__", "__reversed__", "__rfloordiv__", "__rlshift__",
    "__rmatmul__", "__rmod__", "__rmul__", "__ror__", "__round__", "__rpow__", "__rrshift__",
    "__rshift__", "__rsub__", "__rtruediv__", "__rxor__", "__set__", "__set_format__",
    "__set_name__", "__setattr__", "__setitem__", "__setstate__", "__sizeof__", "__str__",
    "__sub__", "__subclasscheck__", "__subclasses__", "__subclasshook__", "__text_signature__",
    "__truediv__", "__trunc__", "__weakrefoffset__", "__xor__",
];

const NAMEDTUPLE_TUPLE_METHODS: &[&str] = &[
    "count", "index", "_make", "_replace", "_asdict", "_fields", "_field_defaults", "_source",
];

fn parse_stmt(src: &str) -> ast::Stmt {
    let mut body = ruff_python_parser::parse_module(src)
        .expect("valid synthetic helper")
        .into_syntax()
        .body;
    assert_eq!(body.len(), 1);
    body.pop().unwrap()
}

fn parse_expr(src: &str) -> ast::Expr {
    match parse_stmt(src) {
        ast::Stmt::Expr(e) => *e.value,
        _ => panic!("expected synthetic expr"),
    }
}

fn insert_after_header(body: &mut Vec<ast::Stmt>, stmt: ast::Stmt, skip_all_imports: bool) {
    let mut index = 0;
    if let Some(ast::Stmt::Expr(e)) = body.first() {
        if matches!(&*e.value, ast::Expr::StringLiteral(_)) {
            index = 1;
        }
    }
    while index < body.len() {
        let skip = match &body[index] {
            ast::Stmt::ImportFrom(s) => skip_all_imports || s.module.as_deref() == Some("__future__"),
            ast::Stmt::Import(_) => skip_all_imports,
            _ => false,
        };
        if !skip {
            break;
        }
        index += 1;
    }
    body.insert(index, stmt);
}

fn make_name(id: &str, range: TextRange, ctx: ast::ExprContext) -> ast::Expr {
    ast::Expr::Name(ast::ExprName {
        node_index: Default::default(),
        range,
        id: ast::name::Name::new(id),
        ctx,
    })
}

// ---------------------------------------------------------------------------
// Generic statement/expression mutating visitor helpers
// ---------------------------------------------------------------------------

fn visit_stmts_mut(stmts: &mut [ast::Stmt], f: &mut impl FnMut(&mut ast::Stmt), e: &mut impl FnMut(&mut ast::Expr)) {
    for stmt in stmts.iter_mut() {
        visit_stmt_mut(stmt, f, e);
    }
}

fn visit_stmt_mut(stmt: &mut ast::Stmt, f: &mut impl FnMut(&mut ast::Stmt), e: &mut impl FnMut(&mut ast::Expr)) {
    match stmt {
        ast::Stmt::FunctionDef(s) => {
            for d in &mut s.decorator_list {
                visit_expr_mut(&mut d.expression, e);
            }
            for p in s.parameters.posonlyargs.iter_mut().chain(s.parameters.args.iter_mut()).chain(s.parameters.kwonlyargs.iter_mut()) {
                if let Some(d) = &mut p.default {
                    visit_expr_mut(d, e);
                }
            }
            visit_stmts_mut(&mut s.body, f, e);
        }
        ast::Stmt::ClassDef(s) => {
            for d in &mut s.decorator_list {
                visit_expr_mut(&mut d.expression, e);
            }
            if let Some(args) = &mut s.arguments {
                for a in args.args.iter_mut() {
                    visit_expr_mut(a, e);
                }
                for k in args.keywords.iter_mut() {
                    visit_expr_mut(&mut k.value, e);
                }
            }
            visit_stmts_mut(&mut s.body, f, e);
        }
        ast::Stmt::Return(s) => {
            if let Some(v) = &mut s.value {
                visit_expr_mut(v, e);
            }
        }
        ast::Stmt::Assign(s) => {
            for t in &mut s.targets {
                visit_expr_mut(t, e);
            }
            visit_expr_mut(&mut s.value, e);
        }
        ast::Stmt::AugAssign(s) => {
            visit_expr_mut(&mut s.target, e);
            visit_expr_mut(&mut s.value, e);
        }
        ast::Stmt::AnnAssign(s) => {
            visit_expr_mut(&mut s.target, e);
            if let Some(v) = &mut s.value {
                visit_expr_mut(v, e);
            }
        }
        ast::Stmt::Delete(s) => {
            for t in &mut s.targets {
                visit_expr_mut(t, e);
            }
        }
        ast::Stmt::For(s) => {
            visit_expr_mut(&mut s.target, e);
            visit_expr_mut(&mut s.iter, e);
            visit_stmts_mut(&mut s.body, f, e);
            visit_stmts_mut(&mut s.orelse, f, e);
        }
        ast::Stmt::While(s) => {
            visit_expr_mut(&mut s.test, e);
            visit_stmts_mut(&mut s.body, f, e);
            visit_stmts_mut(&mut s.orelse, f, e);
        }
        ast::Stmt::If(s) => {
            visit_expr_mut(&mut s.test, e);
            visit_stmts_mut(&mut s.body, f, e);
            for clause in &mut s.elif_else_clauses {
                if let Some(t) = &mut clause.test {
                    visit_expr_mut(t, e);
                }
                visit_stmts_mut(&mut clause.body, f, e);
            }
        }
        ast::Stmt::With(s) => {
            for item in &mut s.items {
                visit_expr_mut(&mut item.context_expr, e);
                if let Some(v) = &mut item.optional_vars {
                    visit_expr_mut(v, e);
                }
            }
            visit_stmts_mut(&mut s.body, f, e);
        }
        ast::Stmt::Try(s) => {
            visit_stmts_mut(&mut s.body, f, e);
            for handler in &mut s.handlers {
                let ast::ExceptHandler::ExceptHandler(h) = handler;
                if let Some(t) = &mut h.type_ {
                    visit_expr_mut(t, e);
                }
                visit_stmts_mut(&mut h.body, f, e);
            }
            visit_stmts_mut(&mut s.orelse, f, e);
            visit_stmts_mut(&mut s.finalbody, f, e);
        }
        ast::Stmt::Raise(s) => {
            if let Some(exc) = &mut s.exc {
                visit_expr_mut(exc, e);
            }
            if let Some(cause) = &mut s.cause {
                visit_expr_mut(cause, e);
            }
        }
        ast::Stmt::Assert(s) => {
            visit_expr_mut(&mut s.test, e);
            if let Some(msg) = &mut s.msg {
                visit_expr_mut(msg, e);
            }
        }
        ast::Stmt::Expr(s) => visit_expr_mut(&mut s.value, e),
        _ => {}
    }
    f(stmt);
}

fn visit_expr_mut(expr: &mut ast::Expr, e: &mut impl FnMut(&mut ast::Expr)) {
    match expr {
        ast::Expr::BoolOp(x) => {
            for v in &mut x.values {
                visit_expr_mut(v, e);
            }
        }
        ast::Expr::Named(x) => {
            visit_expr_mut(&mut x.target, e);
            visit_expr_mut(&mut x.value, e);
        }
        ast::Expr::BinOp(x) => {
            visit_expr_mut(&mut x.left, e);
            visit_expr_mut(&mut x.right, e);
        }
        ast::Expr::UnaryOp(x) => visit_expr_mut(&mut x.operand, e),
        ast::Expr::Lambda(x) => {
            if let Some(params) = &mut x.parameters {
                for p in params.posonlyargs.iter_mut().chain(params.args.iter_mut()).chain(params.kwonlyargs.iter_mut()) {
                    if let Some(d) = &mut p.default {
                        visit_expr_mut(d, e);
                    }
                }
            }
            visit_expr_mut(&mut x.body, e);
        }
        ast::Expr::If(x) => {
            visit_expr_mut(&mut x.test, e);
            visit_expr_mut(&mut x.body, e);
            visit_expr_mut(&mut x.orelse, e);
        }
        ast::Expr::Dict(x) => {
            for item in &mut x.items {
                if let Some(k) = &mut item.key {
                    visit_expr_mut(k, e);
                }
                visit_expr_mut(&mut item.value, e);
            }
        }
        ast::Expr::Set(x) => {
            for elt in &mut x.elts {
                visit_expr_mut(elt, e);
            }
        }
        ast::Expr::ListComp(x) => {
            visit_expr_mut(&mut x.elt, e);
            visit_comps_mut(&mut x.generators, e);
        }
        ast::Expr::SetComp(x) => {
            visit_expr_mut(&mut x.elt, e);
            visit_comps_mut(&mut x.generators, e);
        }
        ast::Expr::DictComp(x) => {
            if let Some(k) = &mut x.key {
                visit_expr_mut(k, e);
            }
            visit_expr_mut(&mut x.value, e);
            visit_comps_mut(&mut x.generators, e);
        }
        ast::Expr::Generator(x) => {
            visit_expr_mut(&mut x.elt, e);
            visit_comps_mut(&mut x.generators, e);
        }
        ast::Expr::Yield(x) => {
            if let Some(v) = &mut x.value {
                visit_expr_mut(v, e);
            }
        }
        ast::Expr::YieldFrom(x) => visit_expr_mut(&mut x.value, e),
        ast::Expr::Await(x) => visit_expr_mut(&mut x.value, e),
        ast::Expr::Compare(x) => {
            visit_expr_mut(&mut x.left, e);
            for c in &mut x.comparators {
                visit_expr_mut(c, e);
            }
        }
        ast::Expr::Call(x) => {
            visit_expr_mut(&mut x.func, e);
            for a in x.arguments.args.iter_mut() {
                visit_expr_mut(a, e);
            }
            for k in x.arguments.keywords.iter_mut() {
                visit_expr_mut(&mut k.value, e);
            }
        }
        ast::Expr::FString(x) => {
            for part in x.value.iter_mut() {
                if let ast::FStringPart::FString(fs) = part {
                    for elem in &mut fs.elements {
                        if let ast::InterpolatedStringElement::Interpolation(i) = elem {
                            visit_expr_mut(&mut i.expression, e);
                        }
                    }
                }
            }
        }
        ast::Expr::Attribute(x) => visit_expr_mut(&mut x.value, e),
        ast::Expr::Subscript(x) => {
            visit_expr_mut(&mut x.value, e);
            visit_expr_mut(&mut x.slice, e);
        }
        ast::Expr::Starred(x) => visit_expr_mut(&mut x.value, e),
        ast::Expr::List(x) => {
            for elt in &mut x.elts {
                visit_expr_mut(elt, e);
            }
        }
        ast::Expr::Tuple(x) => {
            for elt in &mut x.elts {
                visit_expr_mut(elt, e);
            }
        }
        ast::Expr::Slice(x) => {
            if let Some(l) = &mut x.lower {
                visit_expr_mut(l, e);
            }
            if let Some(u) = &mut x.upper {
                visit_expr_mut(u, e);
            }
            if let Some(s) = &mut x.step {
                visit_expr_mut(s, e);
            }
        }
        _ => {}
    }
    e(expr);
}

fn visit_comps_mut(comps: &mut [ast::Comprehension], e: &mut impl FnMut(&mut ast::Expr)) {
    for c in comps {
        visit_expr_mut(&mut c.target, e);
        visit_expr_mut(&mut c.iter, e);
        for f in &mut c.ifs {
            visit_expr_mut(f, e);
        }
    }
}

// ---------------------------------------------------------------------------
// Pass 1: FunctoolsLite
// ---------------------------------------------------------------------------

struct FunctoolsScan {
    module_names: HashSet<String>,
    member_names: HashMap<String, String>,
    bad: bool,
    bare_module_seen: bool,
}

impl FunctoolsScan {
    fn is_module_head(expr: &ast::Expr, module_names: &HashSet<String>) -> bool {
        matches!(expr, ast::Expr::Name(n) if module_names.contains(n.id.as_str()))
    }

    fn member_of<'a>(&'a self, expr: &'a ast::Expr) -> Option<&'a str> {
        match expr {
            ast::Expr::Attribute(a) => {
                if let ast::Expr::Name(n) = &*a.value {
                    if self.module_names.contains(n.id.as_str()) {
                        return Some(a.attr.as_str());
                    }
                }
                None
            }
            ast::Expr::Name(n) => self.member_names.get(n.id.as_str()).map(String::as_str),
            _ => None,
        }
    }
}

impl<'a> Visitor<'a> for FunctoolsScan {
    fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
        if self.bad || self.bare_module_seen {
            return;
        }
        ast::visitor::walk_stmt(self, stmt);
    }

    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        if self.bad || self.bare_module_seen {
            return;
        }
        match expr {
            ast::Expr::Attribute(a) => {
                if matches!(a.attr.as_str(), "cache_info" | "cache_clear" | "cache_parameters") {
                    self.bad = true;
                    return;
                }
                if Self::is_module_head(&a.value, &self.module_names) {
                    if !FUNCTOOLS_SUPPORTED.contains(&a.attr.as_str()) {
                        self.bad = true;
                    }
                    // Consume the attribute head so we don't flag it as a bare name.
                    return;
                }
                ast::visitor::walk_expr(self, expr);
            }
            ast::Expr::Name(n) if self.module_names.contains(n.id.as_str()) => {
                self.bare_module_seen = true;
            }
            ast::Expr::Call(c) => {
                if self.member_of(&c.func) == Some("partial") {
                    if let Some(ast::Expr::Name(n)) = c.arguments.args.first() {
                        if BUILTIN_VALUES.contains(&n.id.as_str()) {
                            self.bad = true;
                            return;
                        }
                    }
                }
                ast::visitor::walk_expr(self, expr);
            }
            _ => ast::visitor::walk_expr(self, expr),
        }
    }
}

pub(super) fn lower_functools_lite(body: &mut Vec<ast::Stmt>) {
    let mut module_names = HashSet::new();
    let mut member_names = HashMap::new();
    struct ImportCollector<'m> {
        module_names: &'m mut HashSet<String>,
        member_names: &'m mut HashMap<String, String>,
    }
    impl<'a> Visitor<'a> for ImportCollector<'_> {
        fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
            match stmt {
                ast::Stmt::Import(s) => {
                    for alias in &s.names {
                        if alias.name.as_str() == "functools" {
                            let local = alias.asname.as_ref().unwrap_or(&alias.name).to_string();
                            self.module_names.insert(local);
                        }
                    }
                }
                ast::Stmt::ImportFrom(s) if s.level == 0 && s.module.as_deref() == Some("functools") => {
                    for alias in &s.names {
                        let local = alias.asname.as_ref().unwrap_or(&alias.name).to_string();
                        self.member_names.insert(local, alias.name.to_string());
                    }
                }
                _ => ast::visitor::walk_stmt(self, stmt),
            }
        }
    }
    {
        let mut collector = ImportCollector {
            module_names: &mut module_names,
            member_names: &mut member_names,
        };
        for stmt in body.iter() {
            collector.visit_stmt(stmt);
        }
    }
    if module_names.is_empty() && member_names.is_empty() {
        return;
    }
    if member_names.values().any(|m| !FUNCTOOLS_SUPPORTED.contains(&m.as_str())) {
        return;
    }
    let mut scan = FunctoolsScan {
        module_names: module_names.clone(),
        member_names: member_names.clone(),
        bad: false,
        bare_module_seen: false,
    };
    for stmt in body.iter() {
        scan.visit_stmt(stmt);
    }
    if scan.bad || scan.bare_module_seen {
        return;
    }

    let member_of = |expr: &ast::Expr| -> Option<String> {
        match expr {
            ast::Expr::Attribute(a) => match &*a.value {
                ast::Expr::Name(n) if module_names.contains(n.id.as_str()) => Some(a.attr.to_string()),
                _ => None,
            },
            ast::Expr::Name(n) => member_names.get(n.id.as_str()).cloned(),
            _ => None,
        }
    };

    let mut needs_partial = false;
    let mut needs_reduce = false;

    let mut on_stmt = |stmt: &mut ast::Stmt| {
        if let ast::Stmt::FunctionDef(f) = stmt {
            f.decorator_list.retain(|d| {
                let target = match &d.expression {
                    ast::Expr::Call(c) => &*c.func,
                    other => other,
                };
                match member_of(target).as_deref() {
                    Some("wraps") => matches!(&d.expression, ast::Expr::Call(c)
                        if c.arguments.args.len() == 1 && c.arguments.keywords.is_empty()).then_some(false).unwrap_or(false),
                    Some(m) if FUNCTOOLS_DECORATORS.contains(&m) => false,
                    _ => true,
                }
            });
        }
    };

    let mut on_expr = |expr: &mut ast::Expr| {
        if let ast::Expr::Call(c) = expr {
            match member_of(&c.func).as_deref() {
                Some("partial") => {
                    needs_partial = true;
                    let range = c.func.range();
                    c.func = Box::new(make_name("_pyib_partial", range, ast::ExprContext::Load));
                    if let Some(first) = c.arguments.args.first_mut() {
                        if let ast::Expr::Attribute(a) = first {
                            if a.ctx == ast::ExprContext::Load {
                                let target_expr = first.clone();
                                let mut wrapper = parse_expr(
                                    "lambda *_pyib_args, **_pyib_keywords: _placeholder(*_pyib_args, **_pyib_keywords)",
                                );
                                if let ast::Expr::Lambda(ref mut lam) = wrapper {
                                    if let ast::Expr::Call(ref mut inner) = *lam.body {
                                        inner.func = Box::new(target_expr);
                                    }
                                }
                                *first = wrapper;
                            }
                        }
                    }
                }
                Some("reduce") => {
                    needs_reduce = true;
                    let range = c.func.range();
                    c.func = Box::new(make_name("_pyib_reduce", range, ast::ExprContext::Load));
                    if let Some(first) = c.arguments.args.first_mut() {
                        if let ast::Expr::Name(n) = first {
                            if BUILTIN_VALUES.contains(&n.id.as_str()) {
                                let bname = n.id.as_str().to_owned();
                                let wrapper = parse_expr(&format!(
                                    "lambda _pyib_left, _pyib_right: {bname}(_pyib_left, _pyib_right)"
                                ));
                                *first = wrapper;
                            }
                        }
                    }
                }
                _ => {}
            }
        }
    };

    expand_functools_wraps(body, &member_of);
    visit_stmts_mut(body, &mut on_stmt, &mut on_expr);
    strip_functools_imports(body);
    if needs_partial {
        insert_after_header(body, parse_stmt(PARTIAL_HELPER_SRC), false);
    }
    if needs_reduce {
        insert_after_header(body, parse_stmt(REDUCE_HELPER_SRC), false);
    }
}

fn expand_functools_wraps<S>(stmts: &mut S, member_of: &impl Fn(&ast::Expr) -> Option<String>)
where
    S: Default + IntoIterator<Item = ast::Stmt> + From<Vec<ast::Stmt>>,
{
    let items: Vec<ast::Stmt> = std::mem::take(stmts).into_iter().collect();
    let mut out = Vec::with_capacity(items.len());
    for mut stmt in items {
        match &mut stmt {
            ast::Stmt::FunctionDef(f) => {
                expand_functools_wraps(&mut f.body, member_of);
                let mut wrapped_exprs = Vec::new();
                let mut kept = Vec::new();
                for d in f.decorator_list.drain(..) {
                    let is_wraps = matches!(&d.expression, ast::Expr::Call(c)
                        if member_of(&c.func).as_deref() == Some("wraps")
                            && c.arguments.args.len() == 1
                            && c.arguments.keywords.is_empty());
                    if is_wraps {
                        if let ast::Expr::Call(c) = d.expression {
                            wrapped_exprs.push(c.arguments.args[0].clone());
                        }
                    } else {
                        kept.push(d);
                    }
                }
                f.decorator_list = kept.into();
                let fname = f.name.to_string();
                let range = f.range();
                out.push(stmt);
                for (idx, expr) in wrapped_exprs.into_iter().enumerate() {
                    let tmp = format!("_pyib_wraps_{idx}");
                    out.push(ast::Stmt::Assign(ast::StmtAssign {
                        node_index: Default::default(),
                        range,
                        targets: vec![make_name(&tmp, range, ast::ExprContext::Store)],
                        value: Box::new(expr),
                    }));
                    for attr in ["__module__", "__name__", "__qualname__", "__doc__"] {
                        out.push(ast::Stmt::Assign(ast::StmtAssign {
                            node_index: Default::default(),
                            range,
                            targets: vec![ast::Expr::Attribute(ast::ExprAttribute {
                                node_index: Default::default(),
                                range,
                                value: Box::new(make_name(&fname, range, ast::ExprContext::Load)),
                                attr: ast::Identifier::new(attr, range),
                                ctx: ast::ExprContext::Store,
                            })],
                            value: Box::new(ast::Expr::Attribute(ast::ExprAttribute {
                                node_index: Default::default(),
                                range,
                                value: Box::new(make_name(&tmp, range, ast::ExprContext::Load)),
                                attr: ast::Identifier::new(attr, range),
                                ctx: ast::ExprContext::Load,
                            })),
                        }));
                    }
                    out.push(ast::Stmt::Assign(ast::StmtAssign {
                        node_index: Default::default(),
                        range,
                        targets: vec![ast::Expr::Attribute(ast::ExprAttribute {
                            node_index: Default::default(),
                            range,
                            value: Box::new(make_name(&fname, range, ast::ExprContext::Load)),
                            attr: ast::Identifier::new("__wrapped__", range),
                            ctx: ast::ExprContext::Store,
                        })],
                        value: Box::new(make_name(&tmp, range, ast::ExprContext::Load)),
                    }));
                }
                continue;
            }
            ast::Stmt::ClassDef(s) => expand_functools_wraps(&mut s.body, member_of),
            ast::Stmt::If(s) => {
                expand_functools_wraps(&mut s.body, member_of);
                for c in &mut s.elif_else_clauses {
                    expand_functools_wraps(&mut c.body, member_of);
                }
            }
            ast::Stmt::For(s) => {
                expand_functools_wraps(&mut s.body, member_of);
                expand_functools_wraps(&mut s.orelse, member_of);
            }
            ast::Stmt::While(s) => {
                expand_functools_wraps(&mut s.body, member_of);
                expand_functools_wraps(&mut s.orelse, member_of);
            }
            ast::Stmt::With(s) => expand_functools_wraps(&mut s.body, member_of),
            ast::Stmt::Try(s) => {
                expand_functools_wraps(&mut s.body, member_of);
                for h in &mut s.handlers {
                    let ast::ExceptHandler::ExceptHandler(h) = h;
                    expand_functools_wraps(&mut h.body, member_of);
                }
                expand_functools_wraps(&mut s.orelse, member_of);
                expand_functools_wraps(&mut s.finalbody, member_of);
            }
            _ => {}
        }
        out.push(stmt);
    }
    *stmts = S::from(out);
}

fn strip_functools_imports<S>(stmts: &mut S)
where
    S: Default + IntoIterator<Item = ast::Stmt> + From<Vec<ast::Stmt>>,
{
    let mut kept: Vec<ast::Stmt> = std::mem::take(stmts).into_iter().collect();
    kept.retain_mut(|stmt| match stmt {
        ast::Stmt::Import(s) => {
            s.names.retain(|a| a.name.as_str() != "functools");
            !s.names.is_empty()
        }
        ast::Stmt::ImportFrom(s) if s.level == 0 && s.module.as_deref() == Some("functools") => false,
        ast::Stmt::FunctionDef(s) => {
            strip_functools_imports(&mut s.body);
            true
        }
        ast::Stmt::ClassDef(s) => {
            strip_functools_imports(&mut s.body);
            true
        }
        ast::Stmt::If(s) => {
            strip_functools_imports(&mut s.body);
            for c in &mut s.elif_else_clauses {
                strip_functools_imports(&mut c.body);
            }
            true
        }
        ast::Stmt::For(s) => {
            strip_functools_imports(&mut s.body);
            strip_functools_imports(&mut s.orelse);
            true
        }
        ast::Stmt::While(s) => {
            strip_functools_imports(&mut s.body);
            strip_functools_imports(&mut s.orelse);
            true
        }
        ast::Stmt::With(s) => {
            strip_functools_imports(&mut s.body);
            true
        }
        ast::Stmt::Try(s) => {
            strip_functools_imports(&mut s.body);
            for ast::ExceptHandler::ExceptHandler(h) in &mut s.handlers {
                strip_functools_imports(&mut h.body);
            }
            strip_functools_imports(&mut s.orelse);
            strip_functools_imports(&mut s.finalbody);
            true
        }
        _ => true,
    });
    *stmts = S::from(kept);
}

// ---------------------------------------------------------------------------
// Pass 2: zip(*rows)
// ---------------------------------------------------------------------------

pub(super) fn lower_zip_star(body: &mut Vec<ast::Stmt>) {
    struct ZipShadowed(bool);
    impl<'a> Visitor<'a> for ZipShadowed {
        fn visit_expr(&mut self, expr: &'a ast::Expr) {
            if let ast::Expr::Name(n) = expr {
                if n.id.as_str() == "zip" && matches!(n.ctx, ast::ExprContext::Store | ast::ExprContext::Del) {
                    self.0 = true;
                }
            }
            ast::visitor::walk_expr(self, expr);
        }
        fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
            match stmt {
                ast::Stmt::FunctionDef(f) if f.name.as_str() == "zip" => self.0 = true,
                ast::Stmt::ClassDef(c) if c.name.as_str() == "zip" => self.0 = true,
                _ => {}
            }
            ast::visitor::walk_stmt(self, stmt);
        }
        fn visit_parameter(&mut self, p: &'a ast::Parameter) {
            if p.name.as_str() == "zip" {
                self.0 = true;
            }
        }
    }
    let mut shadowed = ZipShadowed(false);
    for stmt in body.iter() {
        shadowed.visit_stmt(stmt);
    }
    if shadowed.0 {
        return;
    }

    let mut needs_helper = false;
    let mut noop_stmt = |_stmt: &mut ast::Stmt| {};
    let mut on_expr = |expr: &mut ast::Expr| {
        if let ast::Expr::Call(c) = expr {
            if matches!(&*c.func, ast::Expr::Name(n) if n.id.as_str() == "zip")
                && c.arguments.args.len() == 1
                && c.arguments.keywords.is_empty()
            {
                if let ast::Expr::Starred(starred) = &c.arguments.args[0] {
                    needs_helper = true;
                    let range = c.func.range();
                    c.func = Box::new(make_name("_pyib_zip_star", range, ast::ExprContext::Load));
                    c.arguments.args = Box::new([(*starred.value).clone()]);
                }
            }
        }
    };
    visit_stmts_mut(body, &mut noop_stmt, &mut on_expr);
    if needs_helper {
        insert_after_header(body, parse_stmt(ZIP_STAR_HELPER_SRC), true);
    }
}

// ---------------------------------------------------------------------------
// Shared invalidation collector for `typing.overload` and `typing.NamedTuple`
// ---------------------------------------------------------------------------

struct TypingInvalidator {
    invalid: HashSet<String>,
    ignored_imports: HashSet<*const ast::Alias>,
    star_targets: Vec<String>,
}

impl<'a> Visitor<'a> for TypingInvalidator {
    fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
        match stmt {
            ast::Stmt::FunctionDef(f) => {
                self.invalid.insert(f.name.to_string());
                for p in f.parameters.posonlyargs.iter().chain(f.parameters.args.iter()).chain(f.parameters.kwonlyargs.iter()) {
                    self.invalid.insert(p.parameter.name.to_string());
                }
                if let Some(v) = &f.parameters.vararg {
                    self.invalid.insert(v.name.to_string());
                }
                if let Some(k) = &f.parameters.kwarg {
                    self.invalid.insert(k.name.to_string());
                }
            }
            ast::Stmt::ClassDef(c) => {
                self.invalid.insert(c.name.to_string());
            }
            ast::Stmt::Import(s) => {
                for alias in &s.names {
                    if alias.name.as_str() == "*" {
                        for t in &self.star_targets {
                            self.invalid.insert(t.clone());
                        }
                    } else if !self.ignored_imports.contains(&(alias as *const ast::Alias)) {
                        let local = alias
                            .asname
                            .as_ref()
                            .map(|n| n.to_string())
                            .unwrap_or_else(|| alias.name.split('.').next().unwrap_or("").to_owned());
                        self.invalid.insert(local);
                    }
                }
            }
            ast::Stmt::ImportFrom(s) => {
                for alias in &s.names {
                    if alias.name.as_str() == "*" {
                        for t in &self.star_targets {
                            self.invalid.insert(t.clone());
                        }
                    } else if !self.ignored_imports.contains(&(alias as *const ast::Alias)) {
                        let local = alias
                            .asname
                            .as_ref()
                            .map(|n| n.to_string())
                            .unwrap_or_else(|| alias.name.split('.').next().unwrap_or("").to_owned());
                        self.invalid.insert(local);
                    }
                }
            }
            _ => {}
        }
        ast::visitor::walk_stmt(self, stmt);
    }

    fn visit_except_handler(&mut self, handler: &'a ast::ExceptHandler) {
        let ast::ExceptHandler::ExceptHandler(h) = handler;
        if let Some(name) = &h.name {
            self.invalid.insert(name.to_string());
        }
        ast::visitor::walk_except_handler(self, handler);
    }

    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        match expr {
            ast::Expr::Name(n) if matches!(n.ctx, ast::ExprContext::Store | ast::ExprContext::Del) => {
                self.invalid.insert(n.id.to_string());
            }
            ast::Expr::Attribute(a) if matches!(a.ctx, ast::ExprContext::Store | ast::ExprContext::Del) => {
                let mut root = &*a.value;
                while let ast::Expr::Attribute(inner) = root {
                    root = &*inner.value;
                }
                if let ast::Expr::Name(n) = root {
                    self.invalid.insert(n.id.to_string());
                }
            }
            _ => {}
        }
        ast::visitor::walk_expr(self, expr);
    }
}

fn collect_typing_imports(
    body: &[ast::Stmt],
    symbol: &str,
) -> (HashMap<String, usize>, HashMap<String, usize>, HashSet<*const ast::Alias>) {
    let mut aliases = HashMap::new();
    let mut modules = HashMap::new();
    let mut ignored = HashSet::new();
    for stmt in body {
        match stmt {
            ast::Stmt::ImportFrom(s) if s.level == 0 && s.module.as_deref() == Some("typing") => {
                for alias in &s.names {
                    if alias.name.as_str() == symbol {
                        let local = alias.asname.as_ref().unwrap_or(&alias.name).to_string();
                        aliases.insert(local, s.range().start().to_usize());
                        ignored.insert(alias as *const ast::Alias);
                    }
                }
            }
            ast::Stmt::Import(s) => {
                for alias in &s.names {
                    if alias.name.as_str() == "typing" {
                        let local = alias.asname.as_ref().unwrap_or(&alias.name).to_string();
                        modules.insert(local, s.range().start().to_usize());
                        ignored.insert(alias as *const ast::Alias);
                    }
                }
            }
            _ => {}
        }
    }
    (aliases, modules, ignored)
}

fn is_typing_symbol(
    expr: &ast::Expr,
    symbol: &str,
    aliases: &HashMap<String, usize>,
    modules: &HashMap<String, usize>,
    invalid: &HashSet<String>,
) -> bool {
    let offset = expr.range().start().to_usize();
    match expr {
        ast::Expr::Name(n) => {
            !invalid.contains(n.id.as_str())
                && aliases.get(n.id.as_str()).is_some_and(|&pos| offset > pos)
        }
        ast::Expr::Attribute(a) if a.attr.as_str() == symbol => {
            if let ast::Expr::Name(n) = &*a.value {
                !invalid.contains(n.id.as_str())
                    && modules.get(n.id.as_str()).is_some_and(|&pos| offset > pos)
            } else {
                false
            }
        }
        _ => false,
    }
}

struct NameCollector {
    names: HashSet<String>,
}

impl<'a> Visitor<'a> for NameCollector {
    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        if let ast::Expr::Name(n) = expr {
            self.names.insert(n.id.to_string());
        }
        ast::visitor::walk_expr(self, expr);
    }
}

// ---------------------------------------------------------------------------
// Pass 3: typing.overload
// ---------------------------------------------------------------------------

pub(super) fn lower_overloads(
    body: &mut Vec<ast::Stmt>,
    is_stdlib_typing: impl FnOnce() -> bool,
) -> Result<bool, String> {
    let (aliases, modules, ignored) = collect_typing_imports(body, "overload");
    if aliases.is_empty() && modules.is_empty() {
        return Ok(false);
    }
    if !is_stdlib_typing() {
        return Ok(false);
    }
    let mut star_targets: Vec<String> = aliases.keys().chain(modules.keys()).cloned().collect();
    star_targets.push("staticmethod".to_owned());
    star_targets.push("classmethod".to_owned());
    let mut inv = TypingInvalidator {
        invalid: HashSet::new(),
        ignored_imports: ignored,
        star_targets,
    };
    for stmt in body.iter() {
        inv.visit_stmt(stmt);
    }
    let invalid = inv.invalid;

    let mut serial = 0usize;
    let mut used = false;
    rewrite_overload_suite(body, &aliases, &modules, &invalid, 0, 0, false, &mut serial, &mut used)?;
    Ok(used)
}

fn is_protocol_class(c: &ast::StmtClassDef) -> bool {
    let Some(args) = &c.arguments else {
        return false;
    };
    args.args.iter().any(|base| {
        let target = match base {
            ast::Expr::Subscript(s) => &*s.value,
            other => other,
        };
        match target {
            ast::Expr::Name(n) => n.id.as_str() == "Protocol",
            ast::Expr::Attribute(a) => a.attr.as_str() == "Protocol",
            _ => false,
        }
    })
}

#[allow(clippy::too_many_arguments)]
fn rewrite_overload_suite<S>(
    stmts: &mut S,
    aliases: &HashMap<String, usize>,
    modules: &HashMap<String, usize>,
    invalid: &HashSet<String>,
    depth: usize,
    classes: usize,
    in_protocol: bool,
    serial: &mut usize,
    used: &mut bool,
) -> Result<(), String>
where
    S: Default + IntoIterator<Item = ast::Stmt> + From<Vec<ast::Stmt>>,
{
    let is_overload_dec = |d: &ast::Decorator| {
        is_typing_symbol(&d.expression, "overload", aliases, modules, invalid)
    };
    let is_decl = |s: &ast::Stmt| match s {
        ast::Stmt::FunctionDef(f) => f.decorator_list.iter().any(is_overload_dec),
        _ => false,
    };

    let old: Vec<ast::Stmt> = std::mem::take(stmts).into_iter().collect();
    let mut result = Vec::with_capacity(old.len());
    let mut iter = old.into_iter().peekable();

    while let Some(stmt) = iter.next() {
        if !is_decl(&stmt) {
            let mut stmt = stmt;
            match &mut stmt {
                ast::Stmt::FunctionDef(f) => {
                    rewrite_overload_suite(&mut f.body, aliases, modules, invalid, depth + 1, classes, false, serial, used)?;
                }
                ast::Stmt::ClassDef(c) => {
                    let proto = is_protocol_class(c);
                    rewrite_overload_suite(&mut c.body, aliases, modules, invalid, depth, classes + 1, proto, serial, used)?;
                }
                ast::Stmt::For(s) => {
                    rewrite_overload_suite(&mut s.body, aliases, modules, invalid, depth + 1, classes, false, serial, used)?;
                    rewrite_overload_suite(&mut s.orelse, aliases, modules, invalid, depth + 1, classes, false, serial, used)?;
                }
                ast::Stmt::While(s) => {
                    rewrite_overload_suite(&mut s.body, aliases, modules, invalid, depth + 1, classes, false, serial, used)?;
                    rewrite_overload_suite(&mut s.orelse, aliases, modules, invalid, depth + 1, classes, false, serial, used)?;
                }
                ast::Stmt::If(s) => {
                    rewrite_overload_suite(&mut s.body, aliases, modules, invalid, depth, classes, in_protocol, serial, used)?;
                    for c in &mut s.elif_else_clauses {
                        rewrite_overload_suite(&mut c.body, aliases, modules, invalid, depth, classes, in_protocol, serial, used)?;
                    }
                }
                ast::Stmt::With(s) => {
                    rewrite_overload_suite(&mut s.body, aliases, modules, invalid, depth, classes, in_protocol, serial, used)?;
                }
                ast::Stmt::Try(s) => {
                    rewrite_overload_suite(&mut s.body, aliases, modules, invalid, depth, classes, in_protocol, serial, used)?;
                    for ast::ExceptHandler::ExceptHandler(h) in &mut s.handlers {
                        rewrite_overload_suite(&mut h.body, aliases, modules, invalid, depth, classes, in_protocol, serial, used)?;
                    }
                    rewrite_overload_suite(&mut s.orelse, aliases, modules, invalid, depth, classes, in_protocol, serial, used)?;
                    rewrite_overload_suite(&mut s.finalbody, aliases, modules, invalid, depth, classes, in_protocol, serial, used)?;
                }
                _ => {}
            }
            result.push(stmt);
            continue;
        }
        if depth > 0 || classes > 1 {
            return Err("native overload: nested or loop-defined declarations are not supported".to_owned());
        }
        let name = match &stmt {
            ast::Stmt::FunctionDef(f) => f.name.to_string(),
            _ => unreachable!(),
        };
        let mut stubs = vec![stmt];
        while let Some(next) = iter.peek() {
            if is_decl(next) {
                if let ast::Stmt::FunctionDef(f) = next {
                    if f.name.as_str() == name {
                        stubs.push(iter.next().unwrap());
                        continue;
                    }
                }
            }
            break;
        }
        let has_impl = match iter.peek() {
            Some(impl_stmt) => {
                matches!(impl_stmt, ast::Stmt::FunctionDef(f) if f.name.as_str() == name)
                    && !is_decl(impl_stmt)
            }
            None => false,
        };
        if !has_impl && !in_protocol {
            return Err(format!("native overload: {name} requires a contiguous following implementation"));
        }

        let mut descriptor = false;
        for stub_stmt in stubs {
            let ast::Stmt::FunctionDef(stub) = stub_stmt else { unreachable!() };
            if descriptor && func_defaults_or_decs_read(&stub, &name) {
                return Err("native overload: references to a structural stub descriptor are not supported".to_owned());
            }
            let overload_count = stub.decorator_list.iter().filter(|d| is_overload_dec(d)).count();
            let others: Vec<_> = stub.decorator_list.iter().filter(|d| !is_overload_dec(d)).collect();
            if overload_count != 1
                || others.len() > 1
                || (!others.is_empty() && classes == 0)
                || others.iter().any(|d| match &d.expression {
                    ast::Expr::Name(n) => {
                        !matches!(n.id.as_str(), "staticmethod" | "classmethod")
                            || invalid.contains(n.id.as_str())
                    }
                    _ => true,
                })
            {
                return Err("native overload: extra or rebound stub decorators are not supported".to_owned());
            }
            descriptor = !others.is_empty() && std::ptr::eq(others[0], &stub.decorator_list[0]);
            *serial += 1;
            let range = stub.range();
            let mut helper = stub.clone();
            helper.name = ast::Identifier::new(format!("$pyib$overload_stub${serial}"), range);
            helper.decorator_list.clear();
            helper.body = vec![ast::Stmt::Pass(ast::StmtPass {
                node_index: Default::default(),
                range,
            })].into();
            result.push(ast::Stmt::FunctionDef(helper));
            result.push(ast::Stmt::Assign(ast::StmtAssign {
                node_index: Default::default(),
                range,
                targets: vec![make_name(&name, range, ast::ExprContext::Store)],
                value: Box::new(make_name(OVERLOAD_DUMMY, range, ast::ExprContext::Load)),
            }));
        }
        if has_impl {
            if let Some(ast::Stmt::FunctionDef(imp)) = iter.peek() {
                if descriptor && func_defaults_or_decs_read(imp, &name) {
                    return Err("native overload: references to a structural stub descriptor are not supported".to_owned());
                }
            }
        }
        *used = true;
    }
    *stmts = S::from(result);
    Ok(())
}

fn func_defaults_or_decs_read(f: &ast::StmtFunctionDef, name: &str) -> bool {
    let mut collector = NameCollector {
        names: HashSet::new(),
    };
    for d in &f.decorator_list {
        collector.visit_expr(&d.expression);
    }
    for p in f.parameters.posonlyargs.iter().chain(f.parameters.args.iter()).chain(f.parameters.kwonlyargs.iter()) {
        if let Some(def) = &p.default {
            collector.visit_expr(def);
        }
    }
    collector.names.contains(name)
}

// ---------------------------------------------------------------------------
// Pass 4: typing.NamedTuple
// ---------------------------------------------------------------------------

struct ForbiddenCheck {
    forbidden: bool,
}

impl<'a> Visitor<'a> for ForbiddenCheck {
    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        if self.forbidden {
            return;
        }
        match expr {
            ast::Expr::Lambda(_)
            | ast::Expr::ListComp(_)
            | ast::Expr::SetComp(_)
            | ast::Expr::DictComp(_)
            | ast::Expr::Generator(_)
            | ast::Expr::Named(_)
            | ast::Expr::Yield(_)
            | ast::Expr::YieldFrom(_)
            | ast::Expr::Await(_) => {
                self.forbidden = true;
                return;
            }
            ast::Expr::Name(n)
                if matches!(
                    n.id.as_str(),
                    "locals"
                        | "globals"
                        | "vars"
                        | "eval"
                        | "exec"
                        | "super"
                        | "__class__"
                        | "__dict__"
                        | "__module__"
                        | "__qualname__"
                        | "__annotations__"
                ) =>
            {
                self.forbidden = true;
                return;
            }
            _ => {}
        }
        ast::visitor::walk_expr(self, expr);
    }
}

struct GeneratorCheck(bool);
impl<'a> Visitor<'a> for GeneratorCheck {
    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        if matches!(expr, ast::Expr::Yield(_) | ast::Expr::YieldFrom(_)) {
            self.0 = true;
        }
        ast::visitor::walk_expr(self, expr);
    }
}

pub(super) fn lower_namedtuples(
    body: &mut [ast::Stmt],
    is_stdlib_typing: impl FnOnce() -> bool,
) -> Result<HashSet<String>, String> {
    let (aliases, modules, ignored) = collect_typing_imports(body, "NamedTuple");
    if aliases.is_empty() && modules.is_empty() {
        return Ok(HashSet::new());
    }
    if !is_stdlib_typing() {
        return Ok(HashSet::new());
    }
    let star_targets: Vec<String> = aliases.keys().chain(modules.keys()).cloned().collect();
    let mut inv = TypingInvalidator {
        invalid: HashSet::new(),
        ignored_imports: ignored,
        star_targets,
    };
    for stmt in body.iter() {
        inv.visit_stmt(stmt);
    }
    let invalid = inv.invalid;

    let mut class_counts: HashMap<String, usize> = HashMap::new();
    for stmt in body.iter() {
        if let ast::Stmt::ClassDef(c) = stmt {
            *class_counts.entry(c.name.to_string()).or_default() += 1;
        }
    }

    let is_nt = |expr: &ast::Expr| {
        let base = match expr {
            ast::Expr::Subscript(s) => &*s.value,
            other => other,
        };
        is_typing_symbol(base, "NamedTuple", &aliases, &modules, &invalid)
    };

    let mut lowered = HashSet::new();
    let mut serial = 0usize;

    for stmt in body.iter_mut() {
        let ast::Stmt::ClassDef(cls) = stmt else { continue };
        let Some(ref args) = cls.arguments else { continue };
        if !args.args.iter().any(is_nt) {
            continue;
        }
        if !args.keywords.is_empty()
            || args.args.len() != 1
            || !is_typing_symbol(&args.args[0], "NamedTuple", &aliases, &modules, &invalid)
            || cls.type_params.is_some()
        {
            return Err("native NamedTuple: nested, generic, or multiple-base declarations (not supported)".to_owned());
        }
        if class_counts.get(cls.name.as_str()).copied().unwrap_or(0) != 1 {
            return Err("native NamedTuple: repeated declarations (not supported)".to_owned());
        }

        let methods: HashSet<String> = cls
            .body
            .iter()
            .filter_map(|s| match s {
                ast::Stmt::FunctionDef(f) => Some(f.name.to_string()),
                _ => None,
            })
            .collect();
        let mut fields: Vec<String> = Vec::new();
        let mut defaults: Vec<ast::Expr> = Vec::new();
        let mut new_body: Vec<ast::Stmt> = Vec::new();
        let mut namespace: HashMap<String, String> = HashMap::new();
        let mut seen_methods: HashSet<String> = HashSet::new();

        for item in std::mem::take(&mut cls.body) {
            match item {
                ast::Stmt::AnnAssign(a) if matches!(&*a.target, ast::Expr::Name(_)) => {
                    let ast::Expr::Name(target) = &*a.target else { unreachable!() };
                    let name = target.id.to_string();
                    if name.starts_with('_') || fields.contains(&name) {
                        return Err("native NamedTuple: private or repeated fields (not supported)".to_owned());
                    }
                    if !defaults.is_empty() && a.value.is_none() {
                        return Err("native NamedTuple: required field following a default (not supported)".to_owned());
                    }
                    fields.push(name.clone());
                    let range = a.range();
                    if let Some(value) = a.value {
                        let mut forbidden = ForbiddenCheck { forbidden: false };
                        forbidden.visit_expr(&value);
                        if forbidden.forbidden {
                            return Err("native NamedTuple: field defaults requiring a runtime class namespace (not supported)".to_owned());
                        }
                        let mut reads = NameCollector { names: HashSet::new() };
                        reads.visit_expr(&value);
                        if reads.names.iter().any(|n| {
                            fields.contains(n) || methods.contains(n) || n == cls.name.as_str()
                        }) {
                            return Err("native NamedTuple: defaults reading class-local fields (not supported)".to_owned());
                        }
                        serial += 1;
                        let captured = format!("{NAMEDTUPLE_PREFIX}{serial}");
                        new_body.push(ast::Stmt::Assign(ast::StmtAssign {
                            node_index: Default::default(),
                            range,
                            targets: vec![make_name(&captured, range, ast::ExprContext::Store)],
                            value,
                        }));
                        namespace.insert(name, captured.clone());
                        defaults.push(make_name(&captured, range, ast::ExprContext::Load));
                    }
                }
                ast::Stmt::FunctionDef(mut method) => {
                    let mname = method.name.to_string();
                    if seen_methods.contains(&mname) {
                        return Err("native NamedTuple: async or repeated method declarations (not supported)".to_owned());
                    }
                    let protocol = matches!(mname.as_str(), "__repr__" | "__str__" | "__bool__");
                    if (NAMEDTUPLE_RUNTIME_HOOKS.contains(&mname.as_str()) && !protocol)
                        || NAMEDTUPLE_TUPLE_METHODS.contains(&mname.as_str())
                    {
                        return Err(format!(
                            "native NamedTuple: custom special or tuple method {}.{} (not supported)",
                            cls.name, mname
                        ));
                    }
                    if protocol {
                        let mut gen = GeneratorCheck(false);
                        for s in &method.body {
                            gen.visit_stmt(s);
                        }
                        let pos_count = method.parameters.posonlyargs.len() + method.parameters.args.len();
                        let has_defaults = method.parameters.posonlyargs.iter().chain(&method.parameters.args).any(|p| p.default.is_some());
                        if !method.decorator_list.is_empty()
                            || has_defaults
                            || !method.parameters.kwonlyargs.is_empty()
                            || method.parameters.vararg.is_some()
                            || method.parameters.kwarg.is_some()
                            || pos_count != 1
                            || gen.0
                        {
                            return Err("native NamedTuple: special methods require an undecorated one-receiver signature (not supported)".to_owned());
                        }
                    }
                    if method.decorator_list.len() > 1
                        || method.decorator_list.iter().any(|d| match &d.expression {
                            ast::Expr::Name(n) => {
                                !matches!(n.id.as_str(), "property" | "staticmethod" | "classmethod")
                                    || invalid.contains(n.id.as_str())
                            }
                            _ => true,
                        })
                    {
                        return Err(format!(
                            "native NamedTuple: custom, rebound, or writable method descriptors on {}.{} (not supported)",
                            cls.name, mname
                        ));
                    }
                    let mut body_names = NameCollector { names: HashSet::new() };
                    body_names.visit_stmt(&ast::Stmt::FunctionDef(method.clone()));
                    if body_names.names.contains("super") || body_names.names.contains("__class__") {
                        return Err("native NamedTuple: tuple base or lexical class-cell access (not supported)".to_owned());
                    }
                    seen_methods.insert(mname);
                    if !namespace.is_empty() {
                        let mut replace_expr = |e: &mut ast::Expr| {
                            if let ast::Expr::Name(n) = e {
                                if n.ctx == ast::ExprContext::Load {
                                    if let Some(captured) = namespace.get(n.id.as_str()) {
                                        *e = make_name(captured, n.range(), ast::ExprContext::Load);
                                    }
                                }
                            }
                        };
                        for p in method
                            .parameters
                            .posonlyargs
                            .iter_mut()
                            .chain(method.parameters.args.iter_mut())
                            .chain(method.parameters.kwonlyargs.iter_mut())
                        {
                            if let Some(def) = &mut p.default {
                                visit_expr_mut(def, &mut replace_expr);
                            }
                        }
                    }
                    new_body.push(ast::Stmt::FunctionDef(method));
                }
                ast::Stmt::Assign(a)
                    if matches!(&*a.value, ast::Expr::Name(n) if n.id.as_str() == OVERLOAD_DUMMY) =>
                {
                    new_body.push(ast::Stmt::Assign(a));
                }
                ast::Stmt::Pass(p) => new_body.push(ast::Stmt::Pass(p)),
                ast::Stmt::Expr(e) if is_const_expr(&e.value) => new_body.push(ast::Stmt::Expr(e)),
                _ => {
                    return Err("native NamedTuple: custom members or computed class namespaces (not supported)".to_owned());
                }
            }
        }
        if fields.iter().any(|f| methods.contains(f)) {
            return Err("native NamedTuple: methods or descriptors replacing fields (not supported)".to_owned());
        }

        let range = cls.range();
        let params = if fields.is_empty() {
            "_pyib_nt_self, /".to_owned()
        } else {
            format!("_pyib_nt_self, /, {}", fields.join(", "))
        };
        let ret_tuple = if fields.is_empty() {
            "()".to_owned()
        } else if fields.len() == 1 {
            format!("({},)", fields[0])
        } else {
            format!("({})", fields.join(", "))
        };
        let mut init_stmt = parse_stmt(&format!("def __init__({params}):\n    return {ret_tuple}\n"));
        if let ast::Stmt::FunctionDef(ref mut f) = init_stmt {
            f.parameters.posonlyargs[0].parameter.name =
                ast::Identifier::new("$pyib$namedtuple_self$", range);
            let def_start = f.parameters.args.len() - defaults.len();
            for (i, d) in defaults.into_iter().enumerate() {
                f.parameters.args[def_start + i].default = Some(Box::new(d));
            }
        }
        new_body.push(init_stmt);

        let mut layout_parts = vec![cls.name.to_string()];
        layout_parts.extend(fields);
        let layout_str = layout_parts.join("\n");
        new_body.push(ast::Stmt::Assign(ast::StmtAssign {
            node_index: Default::default(),
            range,
            targets: vec![make_name(NAMEDTUPLE_LAYOUT, range, ast::ExprContext::Store)],
            value: Box::new(ast::Expr::StringLiteral(ast::ExprStringLiteral {
                node_index: Default::default(),
                range,
                value: ast::StringLiteralValue::single(ast::StringLiteral {
                    node_index: Default::default(),
                    range,
                    value: layout_str.into_boxed_str(),
                    flags: ast::StringLiteralFlags::empty(),
                }),
            })),
        }));

        cls.body = new_body.into();
        cls.arguments = None;
        lowered.insert(cls.name.to_string());
    }
    Ok(lowered)
}

const ABSTRACT_HELPER_SRC: &str = "\
def _pyib_abstract_class(message, *args):
    raise TypeError(message)
";

// ---------------------------------------------------------------------------
// Pass 5: AbstractInstantiation (mirroring src/python_bridge/mod.rs)
// ---------------------------------------------------------------------------

pub(super) fn lower_abstract_instantiation(body: &mut Vec<ast::Stmt>) {
    let classes: HashMap<String, &ast::StmtClassDef> = body
        .iter()
        .filter_map(|s| match s {
            ast::Stmt::ClassDef(c) => Some((c.name.to_string(), c)),
            _ => None,
        })
        .collect();
    if classes.is_empty() {
        return;
    }

    fn is_abstract_method(item: &ast::Stmt) -> bool {
        matches!(item, ast::Stmt::FunctionDef(f) if f.decorator_list.iter().any(|d| match &d.expression {
            ast::Expr::Name(n) => n.id.as_str() == "abstractmethod",
            ast::Expr::Attribute(a) => a.attr.as_str() == "abstractmethod",
            _ => false,
        }))
    }

    fn class_info(
        name: &str,
        classes: &HashMap<String, &ast::StmtClassDef>,
        memo: &mut HashMap<String, (bool, HashSet<String>)>,
        depth: usize,
    ) -> (bool, HashSet<String>) {
        if let Some(cached) = memo.get(name) {
            return cached.clone();
        }
        let Some(node) = classes.get(name) else {
            return (false, HashSet::new());
        };
        if depth > 50 {
            return (false, HashSet::new());
        }
        let mut is_abc = node.arguments.as_ref().is_some_and(|args| {
            args.keywords.iter().any(|k| {
                k.arg.as_deref() == Some("metaclass")
                    && matches!(&k.value, ast::Expr::Name(n) if n.id.as_str() == "ABCMeta")
                    || (k.arg.as_deref() == Some("metaclass")
                        && matches!(&k.value, ast::Expr::Attribute(a) if a.attr.as_str() == "ABCMeta"))
            })
        });
        let mut inherited = HashSet::new();
        if let Some(args) = &node.arguments {
            for base in args.args.iter() {
                let base_name = match base {
                    ast::Expr::Name(n) => Some(n.id.as_str()),
                    ast::Expr::Attribute(a) => Some(a.attr.as_str()),
                    _ => None,
                };
                if let Some(bname) = base_name {
                    if matches!(bname, "ABC" | "ABCMeta") {
                        is_abc = true;
                    } else if classes.contains_key(bname) {
                        let (base_abc, base_abs) = class_info(bname, classes, memo, depth + 1);
                        is_abc |= base_abc;
                        inherited.extend(base_abs);
                    }
                }
            }
        }
        let mut defined = HashSet::new();
        let mut own = HashSet::new();
        for item in &node.body {
            match item {
                ast::Stmt::FunctionDef(f) => {
                    defined.insert(f.name.to_string());
                    if is_abstract_method(item) {
                        own.insert(f.name.to_string());
                    }
                }
                ast::Stmt::Assign(a) => {
                    for t in &a.targets {
                        if let ast::Expr::Name(n) = t {
                            defined.insert(n.id.to_string());
                        }
                    }
                }
                _ => {}
            }
        }
        let mut missing = own;
        for m in inherited {
            if !defined.contains(&m) {
                missing.insert(m);
            }
        }
        let res = (is_abc, missing);
        memo.insert(name.to_owned(), res.clone());
        res
    }

    struct ReboundCollector(HashSet<String>);
    impl<'a> Visitor<'a> for ReboundCollector {
        fn visit_expr(&mut self, expr: &'a ast::Expr) {
            if let ast::Expr::Name(n) = expr {
                if n.ctx == ast::ExprContext::Store {
                    self.0.insert(n.id.to_string());
                }
            }
            ast::visitor::walk_expr(self, expr);
        }
    }
    let mut rebound = ReboundCollector(HashSet::new());
    for stmt in body.iter() {
        rebound.visit_stmt(stmt);
    }

    let mut memo = HashMap::new();
    let mut messages: HashMap<String, String> = HashMap::new();
    let mut markers: HashMap<String, String> = HashMap::new();
    for name in classes.keys() {
        let (is_abc, missing) = class_info(name, &classes, &mut memo, 0);
        if is_abc {
            let mut names: Vec<String> = missing.iter().cloned().collect();
            names.sort();
            markers.insert(name.clone(), names.join("\n"));
        }
        if is_abc && !missing.is_empty() && !rebound.0.contains(name) {
            let mut names: Vec<String> = missing.into_iter().collect();
            names.sort();
            let noun = if names.len() == 1 { "method" } else { "methods" };
            let quoted: Vec<String> = names.iter().map(|n| format!("'{n}'")).collect();
            messages.insert(
                name.clone(),
                format!(
                    "Can't instantiate abstract class {name} without an implementation for abstract {noun} {}",
                    quoted.join(", ")
                ),
            );
        }
    }
    if !markers.is_empty() {
        for stmt in body.iter_mut() {
            if let ast::Stmt::ClassDef(c) = stmt {
                if let Some(joined) = markers.get(c.name.as_str()) {
                    let range = c.range;
                    let marker = ast::Stmt::Assign(ast::StmtAssign {
                        node_index: Default::default(),
                        range,
                        targets: vec![make_name("$pyib$abstract$", range, ast::ExprContext::Store)],
                        value: Box::new(ast::Expr::StringLiteral(ast::ExprStringLiteral {
                            node_index: Default::default(),
                            range,
                            value: ast::StringLiteralValue::single(ast::StringLiteral {
                                node_index: Default::default(),
                                range,
                                value: joined.clone().into_boxed_str(),
                                flags: ast::StringLiteralFlags::empty(),
                            }),
                        })),
                    });
                    c.body.insert(0, marker);
                }
            }
        }
    }
    if messages.is_empty() {
        return;
    }

    let mut needs_helper = false;
    let mut noop_stmt = |_s: &mut ast::Stmt| {};
    let mut on_expr = |expr: &mut ast::Expr| {
        if let ast::Expr::Call(c) = expr {
            if let ast::Expr::Name(n) = &*c.func {
                if let Some(msg) = messages.get(n.id.as_str()) {
                    needs_helper = true;
                    let range = c.func.range();
                    let msg_expr = ast::Expr::StringLiteral(ast::ExprStringLiteral {
                        node_index: Default::default(),
                        range,
                        value: ast::StringLiteralValue::single(ast::StringLiteral {
                            node_index: Default::default(),
                            range,
                            value: msg.clone().into_boxed_str(),
                            flags: ast::StringLiteralFlags::empty(),
                        }),
                    });
                    let mut new_args = Vec::with_capacity(1 + c.arguments.args.len());
                    new_args.push(msg_expr);
                    new_args.extend(c.arguments.args.iter().cloned());
                    c.func = Box::new(make_name("_pyib_abstract_class", range, ast::ExprContext::Load));
                    c.arguments.args = new_args.into_boxed_slice();
                    c.arguments.keywords = Default::default();
                }
            }
        }
    };
    visit_stmts_mut(body, &mut noop_stmt, &mut on_expr);
    if needs_helper {
        insert_after_header(body, parse_stmt(ABSTRACT_HELPER_SRC), false);
    }
}

fn is_const_expr(expr: &ast::Expr) -> bool {
    matches!(
        expr,
        ast::Expr::StringLiteral(_)
            | ast::Expr::BytesLiteral(_)
            | ast::Expr::NumberLiteral(_)
            | ast::Expr::BooleanLiteral(_)
            | ast::Expr::NoneLiteral(_)
            | ast::Expr::EllipsisLiteral(_)
    )
}
