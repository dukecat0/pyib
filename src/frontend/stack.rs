//! Native AST lowering for classes and imported modules.
//!
//! Emits the normalized stack instructions already consumed by `ir::lower`.
//! These are constructed from Ruff's AST; no Python interpreter, disassembly or
//! bytecode fallback is involved. Keeping class/import/default metadata in this
//! shared representation avoids a second, disagreeing class layout analysis.
use super::{
    hir::Span,
    parse::{Diagnostic, Source},
    Loaded,
};
use crate::compiler::CodeUnit;
use crate::python_bridge::{ExceptionEntry, PyInstruction};
use ruff_python_ast as ast;
use ruff_text_size::Ranged;
use serde_json::{json, Value};
use std::collections::{HashMap, HashSet};
use std::path::Path;

type Result<T> = std::result::Result<T, Diagnostic>;

pub fn load(path: &Path) -> Result<Loaded> {
    let mut units = Vec::new();
    let mut visited = HashSet::new();
    let root = path.parent().unwrap_or(Path::new("."));
    visit(path, "__main__", false, root, &mut visited, &mut units)?;
    Ok(Loaded {
        units,
        source: Some(super::SourceProgram::default()),
        fallback: None,
    })
}

fn visit(
    path: &Path,
    module: &str,
    package: bool,
    root: &Path,
    visited: &mut HashSet<String>,
    units: &mut Vec<CodeUnit>,
) -> Result<()> {
    if !visited.insert(module.to_owned()) {
        return Ok(());
    }
    let source = Source::read(path).map_err(|e| Diagnostic {
        path: path.to_owned(),
        line: 1,
        column: 1,
        message: e.to_string(),
    })?;
    let tree = super::parse::parse(&source)?;
    let mut imports = Vec::new();
    collect_imports(&tree.body, module, package, &mut imports);
    let mut emitter = Emitter::new(&source, module, "<module>", package, false, Vec::new());
    emitter.body(&tree.body)?;
    emitter.emit("RETURN_CONST", None, Value::Null, "");
    let children = std::mem::take(&mut emitter.children);
    for name in imports {
        // Parent packages initialize before their imported submodules.
        let components: Vec<_> = name.split('.').collect();
        for count in 1..=components.len() {
            let name = components[..count].join(".");
            let relative = name.replace('.', "/");
            let file = root.join(format!("{relative}.py"));
            let init = root.join(&relative).join("__init__.py");
            if init.is_file() {
                visit(&init, &name, true, root, visited, units)?;
            } else if file.is_file() {
                visit(&file, &name, false, root, visited, units)?;
            }
            // Otherwise this is a builtin (or unavailable) module, resolved by
            // the same registry the bytecode frontend uses. Never import it here.
        }
    }
    // Runtime module initializers run in unit order, so a module's dependencies
    // must precede its own body (definitions alone would hide an ordering bug).
    units.push(emitter.unit);
    units.extend(children);
    Ok(())
}

fn import_name(module: &str, package: bool, level: u32, name: &str) -> String {
    if level == 0 {
        return name.to_owned();
    }
    let mut parts: Vec<_> = module.split('.').collect();
    if !package {
        parts.pop();
    }
    for _ in 1..level {
        parts.pop();
    }
    if !name.is_empty() {
        parts.push(name);
    }
    parts.join(".")
}

fn collect_imports(body: &[ast::Stmt], module: &str, package: bool, out: &mut Vec<String>) {
    for stmt in body {
        match stmt {
            ast::Stmt::Import(s) => {
                for alias in &s.names {
                    out.push(alias.name.to_string());
                }
            }
            ast::Stmt::ImportFrom(s) => {
                let name = import_name(
                    module,
                    package,
                    s.level,
                    s.module.as_ref().map(|s| s.as_str()).unwrap_or(""),
                );
                out.push(name.clone());
                for alias in &s.names {
                    out.push(format!("{name}.{}", alias.name));
                }
            }
            ast::Stmt::FunctionDef(s) => collect_imports(&s.body, module, package, out),
            ast::Stmt::ClassDef(s) => collect_imports(&s.body, module, package, out),
            ast::Stmt::If(s) => {
                collect_imports(&s.body, module, package, out);
                for c in &s.elif_else_clauses {
                    collect_imports(&c.body, module, package, out);
                }
            }
            ast::Stmt::While(s) => {
                collect_imports(&s.body, module, package, out);
                collect_imports(&s.orelse, module, package, out);
            }
            ast::Stmt::For(s) => {
                collect_imports(&s.body, module, package, out);
                collect_imports(&s.orelse, module, package, out);
            }
            ast::Stmt::Try(s) => {
                collect_imports(&s.body, module, package, out);
                collect_imports(&s.orelse, module, package, out);
                collect_imports(&s.finalbody, module, package, out);
                for h in &s.handlers {
                    let ast::ExceptHandler::ExceptHandler(h) = h;
                    collect_imports(&h.body, module, package, out);
                }
            }
            _ => {}
        }
    }
}

struct Loop {
    head: usize,
    breaks: Vec<usize>,
    iterator: bool,
}
struct Emitter<'a> {
    source: &'a Source,
    unit: CodeUnit,
    children: Vec<CodeUnit>,
    function: bool,
    loops: Vec<Loop>,
    handlers: usize,
    temp: usize,
}
impl<'a> Emitter<'a> {
    fn new(
        source: &'a Source,
        module: &str,
        scope: &str,
        package: bool,
        function: bool,
        params: Vec<String>,
    ) -> Self {
        Self {
            source,
            unit: CodeUnit {
                name: format!("{module}:{scope}"),
                module: module.to_owned(),
                simple_name: scope.rsplit('.').next().unwrap_or(scope).to_owned(),
                is_module_body: scope == "<module>",
                is_package: package,
                arg_count: params.len(),
                positional_count: params.len(),
                posonly_count: 0,
                method_default_globals: HashMap::new(),
                method_default_error: None,
                method_decorator_global: None,
                vararg_name: None,
                kwarg_name: None,
                is_generator: false,
                stack_size: 256,
                varnames: params,
                freevars: Vec::new(),
                instructions: Vec::new(),
                exception_table: Vec::new(),
            },
            children: Vec::new(),
            function,
            loops: Vec::new(),
            handlers: 0,
            temp: 0,
        }
    }
    fn error<T>(&self, node: &impl Ranged, message: impl Into<String>) -> Result<T> {
        let r = node.range();
        Err(self
            .source
            .diagnose(Span::new(r.start().to_usize(), r.end().to_usize()), message))
    }
    fn emit(&mut self, op: &str, arg: Option<i64>, value: Value, repr: &str) -> usize {
        let offset = self.unit.instructions.len();
        let argrepr = if repr.is_empty() {
            value.as_str().unwrap_or("").to_owned()
        } else {
            repr.to_owned()
        };
        self.unit.instructions.push(PyInstruction {
            opname: op.to_owned(),
            arg,
            argval: value,
            argrepr,
            offset,
        });
        offset
    }
    fn op(&mut self, op: &str) {
        self.emit(op, None, Value::Null, "");
    }
    fn number(&mut self, op: &str, n: usize) {
        self.emit(op, Some(n as i64), json!(n), "");
    }
    fn constant(&mut self, v: Value) {
        self.emit("LOAD_CONST", None, v, "");
    }
    fn jump(&mut self, op: &str) -> usize {
        self.emit(op, None, json!(0), "")
    }
    fn patch(&mut self, jump: usize) {
        self.unit.instructions[jump].argval = json!(self.unit.instructions.len());
    }
    fn back(&mut self, head: usize) {
        self.emit("JUMP_BACKWARD", None, json!(head), "");
    }
    fn local(&mut self, name: &str) {
        if self.function && !self.unit.varnames.iter().any(|n| n == name) {
            self.unit.varnames.push(name.to_owned());
        }
    }
    fn load_name(&mut self, name: &str) {
        let op = if self.function && self.unit.varnames.iter().any(|n| n == name) {
            "LOAD_FAST"
        } else if self.function {
            "LOAD_GLOBAL"
        } else {
            "LOAD_NAME"
        };
        self.emit(op, Some(0), json!(name), name);
    }
    fn store_name(&mut self, name: &str) {
        self.local(name);
        self.emit(
            if self.function {
                "STORE_FAST"
            } else {
                "STORE_NAME"
            },
            None,
            json!(name),
            name,
        );
    }
    fn temporary(&mut self) -> String {
        let name = format!(".source{}", self.temp);
        self.temp += 1;
        self.local(&name);
        name
    }
    fn body(&mut self, body: &[ast::Stmt]) -> Result<()> {
        for stmt in body {
            self.stmt(stmt)?;
        }
        Ok(())
    }
    fn bind_target(&mut self, target: &ast::Expr) {
        match target {
            ast::Expr::Name(n) => self.local(n.id.as_str()),
            ast::Expr::Tuple(t) => {
                for e in &t.elts {
                    self.bind_target(e)
                }
            }
            ast::Expr::List(t) => {
                for e in &t.elts {
                    self.bind_target(e)
                }
            }
            _ => {}
        }
    }
    fn bindings(&mut self, body: &[ast::Stmt]) {
        for stmt in body {
            match stmt {
                ast::Stmt::Assign(s) => {
                    for t in &s.targets {
                        self.bind_target(t)
                    }
                }
                ast::Stmt::AugAssign(s) => self.bind_target(&s.target),
                ast::Stmt::AnnAssign(s) => self.bind_target(&s.target),
                ast::Stmt::For(s) => {
                    self.bind_target(&s.target);
                    self.bindings(&s.body);
                    self.bindings(&s.orelse);
                }
                ast::Stmt::While(s) => {
                    self.bindings(&s.body);
                    self.bindings(&s.orelse);
                }
                ast::Stmt::If(s) => {
                    self.bindings(&s.body);
                    for c in &s.elif_else_clauses {
                        self.bindings(&c.body);
                    }
                }
                ast::Stmt::Try(s) => {
                    self.bindings(&s.body);
                    self.bindings(&s.orelse);
                    self.bindings(&s.finalbody);
                    for h in &s.handlers {
                        let ast::ExceptHandler::ExceptHandler(h) = h;
                        if let Some(n) = &h.name {
                            self.local(n.as_str());
                        }
                        self.bindings(&h.body);
                    }
                }
                ast::Stmt::Import(s) => {
                    for a in &s.names {
                        self.local(
                            a.asname
                                .as_ref()
                                .map(|n| n.as_str())
                                .unwrap_or(a.name.as_str().split('.').next().unwrap()),
                        );
                    }
                }
                ast::Stmt::ImportFrom(s) => {
                    for a in &s.names {
                        self.local(
                            a.asname
                                .as_ref()
                                .map(|n| n.as_str())
                                .unwrap_or(a.name.as_str()),
                        );
                    }
                }
                _ => {}
            }
        }
    }
    fn stmt(&mut self, stmt: &ast::Stmt) -> Result<()> {
        match stmt {
            ast::Stmt::Pass(_) => {}
            ast::Stmt::Expr(s) => {
                self.expr(&s.value)?;
                self.op("POP_TOP");
            }
            ast::Stmt::Assign(s) => {
                self.expr(&s.value)?;
                for (i, t) in s.targets.iter().enumerate() {
                    if i + 1 < s.targets.len() {
                        self.number("COPY", 1);
                    }
                    self.store(t)?;
                }
            }
            ast::Stmt::AnnAssign(s) => {
                if let Some(v) = &s.value {
                    self.expr(v)?;
                    self.store(&s.target)?;
                }
            }
            ast::Stmt::AugAssign(s) => {
                // Evaluate complex targets only once, in Python's order.
                match &*s.target {
                    ast::Expr::Name(_) => {
                        self.expr(&s.target)?;
                        self.expr(&s.value)?;
                        self.binary(s.op, true);
                        self.store(&s.target)?;
                    }
                    ast::Expr::Attribute(a) => {
                        self.expr(&a.value)?;
                        let obj = self.temporary();
                        self.store_name(&obj);
                        self.load_name(&obj);
                        self.emit("LOAD_ATTR", Some(0), json!(a.attr.as_str()), "");
                        self.expr(&s.value)?;
                        self.binary(s.op, true);
                        self.load_name(&obj);
                        self.emit("STORE_ATTR", None, json!(a.attr.as_str()), "");
                    }
                    ast::Expr::Subscript(a) => {
                        self.expr(&a.value)?;
                        let obj = self.temporary();
                        self.store_name(&obj);
                        self.expr(&a.slice)?;
                        let idx = self.temporary();
                        self.store_name(&idx);
                        self.load_name(&obj);
                        self.load_name(&idx);
                        self.op("BINARY_SUBSCR");
                        self.expr(&s.value)?;
                        self.binary(s.op, true);
                        self.load_name(&obj);
                        self.load_name(&idx);
                        self.op("STORE_SUBSCR");
                    }
                    _ => return self.error(s, "unsupported augmented assignment target"),
                }
            }
            ast::Stmt::Return(s) => {
                if !self.function {
                    return self.error(s, "return outside function");
                }
                if self.handlers > 0 {
                    return self.error(
                        s,
                        "return inside a source exception handler is not supported",
                    );
                }
                if let Some(v) = &s.value {
                    self.expr(v)?;
                } else {
                    self.constant(Value::Null);
                }
                for _ in 0..self.loops.iter().filter(|l| l.iterator).count() {
                    self.number("SWAP", 2);
                    self.op("POP_TOP");
                }
                self.op("RETURN_VALUE");
            }
            ast::Stmt::If(s) => {
                let mut exits = Vec::new();
                self.expr(&s.test)?;
                let j = self.jump("POP_JUMP_IF_FALSE");
                self.body(&s.body)?;
                exits.push(self.jump("JUMP_FORWARD"));
                self.patch(j);
                for clause in &s.elif_else_clauses {
                    let j = if let Some(t) = &clause.test {
                        self.expr(t)?;
                        Some(self.jump("POP_JUMP_IF_FALSE"))
                    } else {
                        None
                    };
                    self.body(&clause.body)?;
                    exits.push(self.jump("JUMP_FORWARD"));
                    if let Some(j) = j {
                        self.patch(j);
                    }
                }
                for j in exits {
                    self.patch(j);
                }
            }
            ast::Stmt::While(s) => {
                let head = self.unit.instructions.len();
                self.expr(&s.test)?;
                let done = self.jump("POP_JUMP_IF_FALSE");
                self.loops.push(Loop {
                    head,
                    breaks: Vec::new(),
                    iterator: false,
                });
                self.body(&s.body)?;
                self.back(head);
                self.patch(done);
                let loop_ = self.loops.pop().unwrap();
                self.body(&s.orelse)?;
                for j in loop_.breaks {
                    self.patch(j);
                }
            }
            ast::Stmt::For(s) => {
                if s.is_async {
                    return self.error(s, "async for is unsupported");
                }
                self.expr(&s.iter)?;
                self.op("GET_ITER");
                let head = self.unit.instructions.len();
                let done = self.jump("FOR_ITER");
                self.store(&s.target)?;
                self.loops.push(Loop {
                    head,
                    breaks: Vec::new(),
                    iterator: true,
                });
                self.body(&s.body)?;
                self.back(head);
                self.patch(done);
                self.op("END_FOR");
                let loop_ = self.loops.pop().unwrap();
                self.body(&s.orelse)?;
                for j in loop_.breaks {
                    self.patch(j);
                }
            }
            ast::Stmt::Break(s) => {
                if self.handlers > 0 {
                    return self.error(s, "break inside an exception handler is unsupported");
                }
                let Some(l) = self.loops.last() else {
                    return self.error(s, "break outside loop");
                };
                if l.iterator {
                    self.op("POP_TOP");
                }
                let j = self.jump("JUMP_FORWARD");
                self.loops.last_mut().unwrap().breaks.push(j);
            }
            ast::Stmt::Continue(s) => {
                if self.handlers > 0 {
                    return self.error(s, "continue inside an exception handler is unsupported");
                }
                let Some(l) = self.loops.last() else {
                    return self.error(s, "continue outside loop");
                };
                self.back(l.head);
            }
            ast::Stmt::Raise(s) => {
                if s.cause.is_some() {
                    return self.error(s, "source raise from is unsupported");
                }
                if let Some(e) = &s.exc {
                    self.expr(e)?;
                    self.number("RAISE_VARARGS", 1);
                } else {
                    self.number("RAISE_VARARGS", 0);
                }
            }
            ast::Stmt::Assert(s) => {
                self.expr(&s.test)?;
                let done = self.jump("POP_JUMP_IF_TRUE");
                self.op("LOAD_ASSERTION_ERROR");
                if let Some(m) = &s.msg {
                    self.expr(m)?;
                    self.number("CALL", 0);
                }
                self.number("RAISE_VARARGS", 1);
                self.patch(done);
            }
            ast::Stmt::FunctionDef(s) => self.function_def(s)?,
            ast::Stmt::ClassDef(s) => self.class_def(s)?,
            ast::Stmt::Import(s) => {
                for a in &s.names {
                    self.constant(json!(0));
                    self.constant(Value::Null);
                    self.emit("IMPORT_NAME", None, json!(a.name.as_str()), "");
                    self.store_name(
                        a.asname
                            .as_ref()
                            .map(|n| n.as_str())
                            .unwrap_or(a.name.as_str().split('.').next().unwrap()),
                    );
                }
            }
            ast::Stmt::ImportFrom(s) => {
                if s.names.iter().any(|a| a.name.as_str() == "*") {
                    return self.error(s, "source star imports are unsupported");
                }
                self.constant(json!(s.level));
                self.constant(json!(s
                    .names
                    .iter()
                    .map(|a| a.name.as_str())
                    .collect::<Vec<_>>()));
                self.emit(
                    "IMPORT_NAME",
                    None,
                    json!(s.module.as_ref().map(|s| s.as_str()).unwrap_or("")),
                    "",
                );
                for a in &s.names {
                    self.emit("IMPORT_FROM", None, json!(a.name.as_str()), "");
                    self.store_name(
                        a.asname
                            .as_ref()
                            .map(|n| n.as_str())
                            .unwrap_or(a.name.as_str()),
                    );
                }
                self.op("POP_TOP");
            }
            ast::Stmt::Try(s) => self.try_stmt(s)?,
            _ => return self.error(stmt, "this statement is outside the native source subset"),
        }
        Ok(())
    }
    fn store(&mut self, target: &ast::Expr) -> Result<()> {
        match target {
            ast::Expr::Name(n) => self.store_name(n.id.as_str()),
            ast::Expr::Attribute(a) => {
                self.expr(&a.value)?;
                self.emit("STORE_ATTR", None, json!(a.attr.as_str()), "");
            }
            ast::Expr::Subscript(s) => {
                self.expr(&s.value)?;
                self.expr(&s.slice)?;
                self.op("STORE_SUBSCR");
            }
            ast::Expr::Tuple(t) => {
                self.number("UNPACK_SEQUENCE", t.elts.len());
                for e in &t.elts {
                    self.store(e)?;
                }
            }
            ast::Expr::List(t) => {
                self.number("UNPACK_SEQUENCE", t.elts.len());
                for e in &t.elts {
                    self.store(e)?;
                }
            }
            _ => return self.error(target, "unsupported assignment target"),
        }
        Ok(())
    }
    fn function_def(&mut self, s: &ast::StmtFunctionDef) -> Result<()> {
        if self.function || s.is_async || !s.decorator_list.is_empty() {
            return self.error(
                s,
                "nested, async or decorated source functions are unsupported",
            );
        }
        if s.parameters.vararg.is_some()
            || s.parameters.kwarg.is_some()
            || !s.parameters.kwonlyargs.is_empty()
        {
            return self.error(
                s,
                "source variadic and keyword-only parameters are unsupported",
            );
        }
        let mut params = Vec::new();
        let mut defaults = Vec::new();
        for p in s
            .parameters
            .posonlyargs
            .iter()
            .chain(s.parameters.args.iter())
        {
            params.push(p.parameter.name.to_string());
            if let Some(d) = &p.default {
                let Some(v) = literal(d) else {
                    return self.error(&**d, "source defaults must be constants");
                };
                defaults.push(v);
            }
        }
        let scope = self.unit.name.split_once(':').unwrap().1;
        let qual = if scope == "<module>" {
            s.name.to_string()
        } else {
            format!("{scope}.{}", s.name)
        };
        let mut child = Self::new(
            self.source,
            &self.unit.module,
            &qual,
            self.unit.is_package,
            true,
            params,
        );
        child.bindings(&s.body);
        child.body(&s.body)?;
        child.emit("RETURN_CONST", None, Value::Null, "");
        self.children.push(child.unit);
        self.children.extend(child.children);
        let flags = if defaults.is_empty() {
            0
        } else {
            self.constant(Value::Array(defaults));
            1
        };
        self.constant(json!(format!("<code object {} at source>", s.name)));
        self.number("MAKE_FUNCTION", flags);
        self.store_name(s.name.as_str());
        Ok(())
    }
    fn class_def(&mut self, s: &ast::StmtClassDef) -> Result<()> {
        if self.function || !self.unit.is_module_body || !s.decorator_list.is_empty() {
            return self.error(s, "nested or decorated source classes are unsupported");
        }
        let mut child = Self::new(
            self.source,
            &self.unit.module,
            s.name.as_str(),
            self.unit.is_package,
            false,
            Vec::new(),
        );
        for stmt in &s.body {
            match stmt {
                ast::Stmt::FunctionDef(_) | ast::Stmt::Pass(_) => {}
                ast::Stmt::Expr(e) if matches!(&*e.value, ast::Expr::StringLiteral(_)) => {}
                ast::Stmt::Assign(a)
                    if literal(&a.value).is_some()
                        && a.targets.iter().all(|t| matches!(t, ast::Expr::Name(_))) => {}
                _ => {
                    return self.error(
                        stmt,
                        "source class bodies support methods and constant attributes",
                    )
                }
            }
        }
        child.constant(json!(s.name.as_str()));
        child.store_name("__qualname__");
        child.body(&s.body)?;
        child.emit("RETURN_CONST", None, Value::Null, "");
        self.children.push(child.unit);
        self.children.extend(child.children);
        self.op("PUSH_NULL");
        self.op("LOAD_BUILD_CLASS");
        self.constant(json!(format!("<code object {} at source>", s.name)));
        self.number("MAKE_FUNCTION", 0);
        self.constant(json!(s.name.as_str()));
        let mut count = 2;
        if let Some(args) = &s.arguments {
            if !args.keywords.is_empty() {
                return self.error(s, "source metaclass keywords are unsupported");
            }
            for base in &args.args {
                self.expr(base)?;
                count += 1;
            }
        }
        self.number("CALL", count);
        self.store_name(s.name.as_str());
        Ok(())
    }
    fn binary(&mut self, op: ast::Operator, inplace: bool) {
        let op = match op {
            ast::Operator::Add => "+",
            ast::Operator::Sub => "-",
            ast::Operator::Mult => "*",
            ast::Operator::MatMult => "@",
            ast::Operator::Div => "/",
            ast::Operator::FloorDiv => "//",
            ast::Operator::Mod => "%",
            ast::Operator::Pow => "**",
            ast::Operator::LShift => "<<",
            ast::Operator::RShift => ">>",
            ast::Operator::BitOr => "|",
            ast::Operator::BitAnd => "&",
            ast::Operator::BitXor => "^",
        };
        let repr = if inplace {
            format!("{op}=")
        } else {
            op.to_owned()
        };
        self.emit("BINARY_OP", None, Value::Null, &repr);
    }
    fn sequence(&mut self, items: &[ast::Expr], tuple: bool) -> Result<()> {
        if items.len() <= 64 {
            for item in items {
                self.expr(item)?;
            }
            self.number(
                if tuple { "BUILD_TUPLE" } else { "BUILD_LIST" },
                items.len(),
            );
        } else {
            // Do not put an entire large literal on the bounded scratch stack.
            self.number("BUILD_LIST", 0);
            for item in items {
                self.expr(item)?;
                self.number("LIST_APPEND", 1);
            }
            if tuple {
                self.emit(
                    "CALL_INTRINSIC_1",
                    None,
                    Value::Null,
                    "INTRINSIC_LIST_TO_TUPLE",
                );
            }
        }
        Ok(())
    }

    fn expr(&mut self, expr: &ast::Expr) -> Result<()> {
        if let Some(v) = literal(expr) {
            self.constant(v);
            return Ok(());
        }
        match expr {
            ast::Expr::Name(n) => self.load_name(n.id.as_str()),
            ast::Expr::Attribute(a) => {
                self.expr(&a.value)?;
                self.emit("LOAD_ATTR", Some(0), json!(a.attr.as_str()), "");
            }
            ast::Expr::Slice(s) => {
                for bound in [&s.lower, &s.upper] {
                    if let Some(value) = bound {
                        self.expr(value)?;
                    } else {
                        self.constant(Value::Null);
                    }
                }
                if let Some(step) = &s.step {
                    self.expr(step)?;
                    self.number("BUILD_SLICE", 3);
                } else {
                    self.number("BUILD_SLICE", 2);
                }
            }
            ast::Expr::Subscript(s) => {
                self.expr(&s.value)?;
                self.expr(&s.slice)?;
                self.op("BINARY_SUBSCR");
            }
            ast::Expr::BinOp(s) => {
                self.expr(&s.left)?;
                self.expr(&s.right)?;
                self.binary(s.op, false);
            }
            ast::Expr::UnaryOp(s) => {
                self.expr(&s.operand)?;
                self.op(match s.op {
                    ast::UnaryOp::USub => "UNARY_NEGATIVE",
                    ast::UnaryOp::UAdd => "UNARY_POSITIVE",
                    ast::UnaryOp::Not => "UNARY_NOT",
                    ast::UnaryOp::Invert => "UNARY_INVERT",
                });
            }
            ast::Expr::List(s) => self.sequence(&s.elts, false)?,
            ast::Expr::Tuple(s) => self.sequence(&s.elts, true)?,
            ast::Expr::Set(s) => {
                for e in &s.elts {
                    self.expr(e)?;
                }
                self.number("BUILD_SET", s.elts.len());
            }
            ast::Expr::Dict(s) => {
                for pair in &s.items {
                    let Some(k) = &pair.key else {
                        return self.error(s, "source dictionary unpacking is unsupported");
                    };
                    self.expr(k)?;
                    self.expr(&pair.value)?;
                }
                self.number("BUILD_MAP", s.items.len());
            }
            ast::Expr::Call(s) => {
                match &*s.func {
                    ast::Expr::Attribute(a) => {
                        self.expr(&a.value)?;
                        self.emit("LOAD_METHOD", Some(1), json!(a.attr.as_str()), "");
                    }
                    _ => {
                        self.op("PUSH_NULL");
                        self.expr(&s.func)?;
                    }
                }
                for a in &s.arguments.args {
                    self.expr(a)?;
                }
                let mut names = Vec::new();
                for k in &s.arguments.keywords {
                    let Some(n) = &k.arg else {
                        return self.error(s, "source **keyword expansion is unsupported");
                    };
                    names.push(n.to_string());
                    self.expr(&k.value)?;
                }
                if !names.is_empty() {
                    self.emit("KW_NAMES", None, json!(names), "");
                }
                self.number("CALL", s.arguments.args.len() + s.arguments.keywords.len());
            }
            ast::Expr::Compare(s) => {
                // Spill intermediate operands to evaluate chained comparisons once.
                self.expr(&s.left)?;
                let left = self.temporary();
                self.store_name(&left);
                let mut jumps = Vec::new();
                for (i, (op, right)) in s.ops.iter().zip(s.comparators.iter()).enumerate() {
                    self.load_name(&left);
                    self.expr(right)?;
                    if i + 1 < s.ops.len() {
                        self.number("COPY", 1);
                        self.store_name(&left);
                    }
                    match op {
                        ast::CmpOp::Is | ast::CmpOp::IsNot => {
                            self.number("IS_OP", usize::from(*op == ast::CmpOp::IsNot))
                        }
                        ast::CmpOp::In | ast::CmpOp::NotIn => {
                            self.number("CONTAINS_OP", usize::from(*op == ast::CmpOp::NotIn))
                        }
                        _ => {
                            let repr = match op {
                                ast::CmpOp::Eq => "==",
                                ast::CmpOp::NotEq => "!=",
                                ast::CmpOp::Lt => "<",
                                ast::CmpOp::LtE => "<=",
                                ast::CmpOp::Gt => ">",
                                ast::CmpOp::GtE => ">=",
                                _ => unreachable!(),
                            };
                            self.emit("COMPARE_OP", None, Value::Null, repr);
                        }
                    }
                    if i + 1 < s.ops.len() {
                        self.number("COPY", 1);
                        jumps.push(self.jump("POP_JUMP_IF_FALSE"));
                        self.op("POP_TOP");
                    }
                }
                for j in jumps {
                    self.patch(j);
                }
            }
            ast::Expr::BoolOp(s) => {
                let mut jumps = Vec::new();
                for (i, e) in s.values.iter().enumerate() {
                    self.expr(e)?;
                    if i + 1 < s.values.len() {
                        self.number("COPY", 1);
                        jumps.push(self.jump(if s.op == ast::BoolOp::And {
                            "POP_JUMP_IF_FALSE"
                        } else {
                            "POP_JUMP_IF_TRUE"
                        }));
                        self.op("POP_TOP");
                    }
                }
                for j in jumps {
                    self.patch(j);
                }
            }
            ast::Expr::If(s) => {
                self.expr(&s.test)?;
                let j = self.jump("POP_JUMP_IF_FALSE");
                self.expr(&s.body)?;
                let done = self.jump("JUMP_FORWARD");
                self.patch(j);
                self.expr(&s.orelse)?;
                self.patch(done);
            }
            _ => return self.error(expr, "this expression is outside the native source subset"),
        }
        Ok(())
    }
    fn try_stmt(&mut self, s: &ast::StmtTry) -> Result<()> {
        if !s.finalbody.is_empty() || s.is_star {
            return self.error(s, "source finally and except* are unsupported");
        }
        let depth = self.loops.iter().filter(|l| l.iterator).count() + self.handlers;
        let start = self.unit.instructions.len();
        self.op("NOP");
        self.body(&s.body)?;
        let end = self.unit.instructions.len();
        self.body(&s.orelse)?;
        let mut exits = vec![self.jump("JUMP_FORWARD")];
        let target = self.unit.instructions.len();
        self.unit.exception_table.push(ExceptionEntry {
            start,
            end,
            target,
            depth,
            lasti: false,
        });
        self.op("PUSH_EXC_INFO");
        self.handlers += 1;
        let mut cleanup_ranges = Vec::new();
        let protected_start = target;
        for handler in &s.handlers {
            let ast::ExceptHandler::ExceptHandler(h) = handler;
            let mut next = None;
            if let Some(t) = &h.type_ {
                self.expr(t)?;
                self.op("CHECK_EXC_MATCH");
                next = Some(self.jump("POP_JUMP_IF_FALSE"));
            }
            if let Some(n) = &h.name {
                self.store_name(n.as_str());
            } else {
                self.op("POP_TOP");
            }
            self.body(&h.body)?;
            let body_end = self.unit.instructions.len();
            self.op("POP_EXCEPT");
            exits.push(self.jump("JUMP_FORWARD"));
            cleanup_ranges.push((protected_start, body_end));
            if let Some(j) = next {
                self.patch(j);
            }
        }
        self.handlers -= 1;
        self.number("RERAISE", 0);
        // Restore the enclosing handler on a new error or unmatched clause.
        let cleanup = self.unit.instructions.len();
        self.number("COPY", 3);
        self.op("POP_EXCEPT");
        self.number("RERAISE", 1);
        // Cover handler code, excluding POP_EXCEPT (which already restores it).
        let mut begin = target;
        for (_, end) in cleanup_ranges {
            if begin < end {
                self.unit.exception_table.push(ExceptionEntry {
                    start: begin,
                    end,
                    target: cleanup,
                    depth: depth + 1,
                    lasti: true,
                });
            }
            begin = end + 2;
        }
        if begin < cleanup {
            self.unit.exception_table.push(ExceptionEntry {
                start: begin,
                end: cleanup,
                target: cleanup,
                depth: depth + 1,
                lasti: true,
            });
        }
        for j in exits {
            self.patch(j);
        }
        Ok(())
    }
}

fn literal(expr: &ast::Expr) -> Option<Value> {
    match expr {
        ast::Expr::NumberLiteral(n) => match &n.value {
            ast::Number::Int(n) => n.as_i64().map(|n| json!(n)),
            ast::Number::Float(n) if n.is_finite() => Some(json!(n)),
            _ => None,
        },
        ast::Expr::StringLiteral(s) => Some(json!(s.value.to_str())),
        ast::Expr::BooleanLiteral(s) => Some(json!(s.value)),
        ast::Expr::NoneLiteral(_) => Some(Value::Null),
        ast::Expr::UnaryOp(s) if s.op == ast::UnaryOp::USub => literal(&s.operand)
            .and_then(|v| v.as_i64().and_then(|n| n.checked_neg()).map(|n| json!(n))),
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn module(text: &str) -> Vec<CodeUnit> {
        let source = Source::new("native.py".into(), text.to_owned());
        let tree = super::super::parse::parse(&source).unwrap();
        let mut emitter = Emitter::new(&source, "__main__", "<module>", false, false, Vec::new());
        emitter.body(&tree.body).unwrap();
        emitter.emit("RETURN_CONST", None, Value::Null, "");
        let mut units = vec![emitter.unit];
        units.extend(emitter.children);
        units
    }

    #[test]
    fn class_metadata_and_method_defaults_use_shared_shapes() {
        let units = module("class Counter:\n    def __init__(self, start=3):\n        self.value = start\n    def add(self, step):\n        self.value += step\nc = Counter()\n");
        let class = units.iter().find(|u| u.name == "__main__:Counter").unwrap();
        assert!(crate::ir::lower::is_class_body(class));
        let init = units
            .iter()
            .find(|u| u.name == "__main__:Counter.__init__")
            .unwrap();
        assert_eq!(&init.varnames[..2], ["self", "start"]);
        assert!(class
            .instructions
            .iter()
            .any(|i| i.opname == "MAKE_FUNCTION" && i.arg == Some(1)));
        assert!(init
            .instructions
            .iter()
            .any(|i| i.opname == "STORE_ATTR" && i.argval == "value"));
    }

    #[test]
    fn imports_keep_aliases_levels_and_member_names() {
        let units = module("from .helpers import Thing as Alias\nimport os.path as paths\n");
        let instrs = &units[0].instructions;
        assert_eq!(instrs[0].argval, 1);
        assert!(instrs
            .iter()
            .any(|i| i.opname == "IMPORT_FROM" && i.argrepr == "Thing"));
        assert!(instrs
            .iter()
            .any(|i| i.opname == "STORE_NAME" && i.argval == "Alias"));
        assert!(instrs
            .iter()
            .any(|i| i.opname == "IMPORT_NAME" && i.argrepr == "os.path"));
    }

    #[test]
    fn large_literals_use_bounded_stack_construction() {
        let text = format!("values = [{}]\n", vec!["1"; 1100].join(","));
        let units = module(&text);
        assert!(units[0]
            .instructions
            .iter()
            .any(|i| i.opname == "BUILD_LIST" && i.arg == Some(0)));
        assert_eq!(
            units[0]
                .instructions
                .iter()
                .filter(|i| i.opname == "LIST_APPEND")
                .count(),
            1100
        );
    }
}
