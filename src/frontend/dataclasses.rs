//! Native AST lowering for `@dataclass` mirroring
//! `src/python_bridge/python_dataclasses.py` and `python_class_specs.py`.
//!
//! Reads annotations before erasure and emits ordinary native methods without
//! importing CPython's `dataclasses.py`.

use std::collections::{HashMap, HashSet};

use ruff_python_ast as ast;
use ruff_python_ast::visitor::Visitor;
use ruff_text_size::{Ranged, TextRange};

pub(super) const FACTORY_PREFIX: &str = "$pyib$dataclass_factory$";
const MISSING_PREFIX: &str = "$pyib$dataclass_missing$";
const REPR_PREFIX: &str = "$pyib$dataclass_repr$";
const IMPORT_PREFIX: &str = "$pyib$dataclass_import$";
const ACTIVE_VAR: &str = "$pyib$active";

#[derive(Clone)]
struct FieldSettings {
    init: bool,
    repr: bool,
    compare: bool,
    kw_only: bool,
}

#[derive(Clone)]
struct FieldInfo {
    settings: FieldSettings,
    default: Option<ast::Expr>,
    factory: Option<String>,
    factory_module: String,
}

#[derive(Clone)]
pub(super) struct ClassSpec {
    line: usize,
    mro: Vec<String>,
    fields: Option<Vec<(String, FieldInfo)>>,
    values: HashMap<String, ast::Expr>,
    members: HashSet<String>,
    methods: HashSet<String>,
    exported: bool,
    error: Option<String>,
}

/// Cross-module registry of static class recipes used by dataclass inheritance.
pub(super) struct ClassSpecRegistry {
    registry: HashMap<String, ClassSpec>,
    serial: usize,
}

impl ClassSpecRegistry {
    pub(super) fn new() -> Self {
        let mut registry = HashMap::new();
        registry.insert(
            "$builtins:object".to_owned(),
            ClassSpec {
                line: 0,
                mro: vec!["$builtins:object".to_owned()],
                fields: None,
                values: HashMap::new(),
                members: HashSet::new(),
                methods: HashSet::new(),
                exported: true,
                error: None,
            },
        );
        registry.insert(
            "$builtins:threading.local".to_owned(),
            ClassSpec {
                line: 0,
                mro: vec![
                    "$builtins:threading.local".to_owned(),
                    "$builtins:object".to_owned(),
                ],
                fields: None,
                values: HashMap::new(),
                members: HashSet::new(),
                methods: HashSet::new(),
                exported: true,
                error: None,
            },
        );
        Self {
            registry,
            serial: 0,
        }
    }

    pub(super) fn clone_snapshot(&self) -> Self {
        Self {
            registry: self.registry.clone(),
            serial: self.serial,
        }
    }

    fn next_serial(&mut self) -> usize {
        self.serial += 1;
        self.serial
    }
}

#[derive(Clone)]
struct Binding {
    line: usize,
    is_class: bool,
    external: Option<String>,
}

struct ModuleBindings {
    module: String,
    is_package: bool,
    bindings: HashMap<String, Vec<Binding>>,
}

impl ModuleBindings {
    fn new(body: &[ast::Stmt], module: &str, is_package: bool) -> Self {
        let mut mb = Self {
            module: module.to_owned(),
            is_package,
            bindings: HashMap::new(),
        };
        for stmt in body {
            mb.visit_stmt(stmt);
        }
        for sites in mb.bindings.values_mut() {
            sites.sort_by_key(|b| b.line);
        }
        mb
    }

    fn add(&mut self, name: &str, line: usize, is_class: bool, external: Option<String>) {
        self.bindings.entry(name.to_owned()).or_default().push(Binding {
            line,
            is_class,
            external,
        });
    }

    fn resolve(&self, expr: &ast::Expr, line: usize, registry: &HashMap<String, ClassSpec>) -> Result<String, String> {
        let mut parts = Vec::new();
        let mut cur = expr;
        while let ast::Expr::Attribute(a) = cur {
            parts.insert(0, a.attr.as_str());
            cur = &*a.value;
        }
        let ast::Expr::Name(n) = cur else {
            return Err("computed or generic base classes".to_owned());
        };
        let name = n.id.as_str();
        let sites: Vec<_> = self
            .bindings
            .get(name)
            .map(|v| v.iter().filter(|b| b.line < line).collect())
            .unwrap_or_default();
        let Some(binding) = sites.last() else {
            if name == "object" && parts.is_empty() && !self.bindings.contains_key(name) {
                return Ok("$builtins:object".to_owned());
            }
            return Err(format!("base {name} is not statically available"));
        };
        let (key, info) = if let Some(ref ext) = binding.external {
            let mut full = ext.clone();
            for p in parts {
                full.push('.');
                full.push_str(p);
            }
            if full == "threading.local" || full == "_thread._local" {
                return Ok("$builtins:threading.local".to_owned());
            }
            let (mod_name, cls_name) = full.rsplit_once('.').unwrap_or(("", &full));
            let key = format!("{mod_name}:{cls_name}");
            let Some(info) = registry.get(&key).filter(|i| i.exported) else {
                return Err(format!("base {full} has no static native class recipe"));
            };
            (key, info)
        } else {
            let key = format!("{}:{name}", self.module);
            let Some(info) = registry.get(&key) else {
                return Err(format!("rebound or dynamic base {name}"));
            };
            if !parts.is_empty() || !binding.is_class || info.line != binding.line || !info.exported {
                return Err(format!("rebound or dynamic base {name}"));
            }
            (key, info)
        };
        if let Some(ref err) = info.error {
            return Err(format!("base {key}: {err}"));
        }
        Ok(info.mro[0].clone())
    }

    fn bases(&self, cls: &ast::StmtClassDef, registry: &HashMap<String, ClassSpec>) -> Result<Vec<String>, String> {
        let base_exprs: &[ast::Expr] = cls
            .arguments
            .as_ref()
            .map(|a| a.args.as_ref())
            .unwrap_or(&[]);
        let bases = if base_exprs.is_empty() {
            vec!["$builtins:object".to_owned()]
        } else {
            base_exprs
                .iter()
                .map(|b| self.resolve(b, cls.range().start().to_usize(), registry))
                .collect::<Result<Vec<_>, _>>()?
        };
        let mut pending: Vec<Vec<String>> = bases
            .iter()
            .map(|b| registry[b].mro.clone())
            .collect();
        pending.push(bases);
        let mut result = Vec::new();
        while pending.iter().any(|s| !s.is_empty()) {
            pending.retain(|s| !s.is_empty());
            let head = pending
                .iter()
                .map(|s| &s[0])
                .find(|cand| pending.iter().all(|other| !other[1..].contains(*cand)))
                .cloned();
            let Some(head) = head else {
                return Err("inconsistent or repeated base classes".to_owned());
            };
            for seq in &mut pending {
                if seq[0] == head {
                    seq.remove(0);
                }
            }
            result.push(head);
        }
        Ok(result)
    }

    fn publish(&self, registry: &mut HashMap<String, ClassSpec>) {
        for (name, sites) in &self.bindings {
            if let Some(last) = sites.last() {
                if let Some(ref ext) = last.external {
                    let (mod_name, cls_name) = ext.rsplit_once('.').unwrap_or(("", ext));
                    let key = format!("{mod_name}:{cls_name}");
                    if let Some(target) = registry.get(&key).filter(|i| i.exported).cloned() {
                        registry.insert(format!("{}:{name}", self.module), target);
                    }
                }
            }
        }
    }

    fn record(
        &self,
        cls: &ast::StmtClassDef,
        fields: Option<Vec<(String, FieldInfo)>>,
        namedtuple_classes: &HashSet<String>,
        registry: &mut HashMap<String, ClassSpec>,
    ) {
        let key = format!("{}:{}", self.module, cls.name);
        let line = cls.range().start().to_usize();
        let mut values = HashMap::new();
        let mut members = HashSet::new();
        let mut methods = HashSet::new();
        let exported = self
            .bindings
            .get(cls.name.as_str())
            .and_then(|s| s.last())
            .is_some_and(|b| b.is_class && b.line == line);
        let mut info = ClassSpec {
            line,
            mro: vec![key.clone()],
            fields,
            values: HashMap::new(),
            members: HashSet::new(),
            methods: HashSet::new(),
            exported,
            error: None,
        };
        let res = (|| -> Result<(), String> {
            if namedtuple_classes.contains(cls.name.as_str()) {
                return Err("native NamedTuple bases require immutable tuple layouts".to_owned());
            }
            let class_decls = self
                .bindings
                .get(cls.name.as_str())
                .map(|s| s.iter().filter(|b| b.is_class).count())
                .unwrap_or(0);
            if class_decls != 1 {
                return Err("repeated class declarations".to_owned());
            }
            if !cls.decorator_list.is_empty()
                || cls.arguments.as_ref().is_some_and(|a| !a.keywords.is_empty())
            {
                return Err("decorated or custom-metaclass namespace".to_owned());
            }
            let mro = self.bases(cls, registry)?;
            let mut full_mro = vec![key.clone()];
            full_mro.extend(mro.clone());
            info.mro = full_mro;
            for stmt in &cls.body {
                match stmt {
                    ast::Stmt::Assign(a)
                        if matches!(&*a.value, ast::Expr::Name(n) if n.id.as_str() == super::ast_passes::OVERLOAD_DUMMY) =>
                    {
                        continue;
                    }
                    ast::Stmt::FunctionDef(f)
                        if f.name.as_str().starts_with("$pyib$overload_stub$")
                            || f.name.as_str().starts_with(FACTORY_PREFIX) =>
                    {
                        continue;
                    }
                    ast::Stmt::Assign(a)
                        if a.targets.iter().all(|t| {
                            matches!(t, ast::Expr::Name(n) if n.id.as_str().starts_with(FACTORY_PREFIX))
                        }) =>
                    {
                        continue;
                    }
                    ast::Stmt::FunctionDef(f) => {
                        members.insert(f.name.to_string());
                        let is_prop = f.decorator_list.iter().any(|d| match &d.expression {
                            ast::Expr::Name(n) => n.id.as_str() == "property",
                            ast::Expr::Attribute(a) => a.attr.as_str() == "property",
                            _ => false,
                        });
                        if !is_prop {
                            methods.insert(f.name.to_string());
                        }
                    }
                    ast::Stmt::Assign(a) => {
                        let Some(val) = scalar_const(&a.value) else {
                            return Err("non-scalar class namespace".to_owned());
                        };
                        for t in &a.targets {
                            let ast::Expr::Name(n) = t else {
                                return Err("computed class namespace".to_owned());
                            };
                            values.insert(n.id.to_string(), val.clone());
                            members.insert(n.id.to_string());
                        }
                    }
                    ast::Stmt::AnnAssign(a) => {
                        if let Some(ref v) = a.value {
                            let Some(val) = scalar_const(v) else {
                                return Err("non-scalar class namespace".to_owned());
                            };
                            let ast::Expr::Name(n) = &*a.target else {
                                return Err("computed class namespace".to_owned());
                            };
                            values.insert(n.id.to_string(), val);
                            members.insert(n.id.to_string());
                        }
                    }
                    ast::Stmt::Pass(_) => {}
                    ast::Stmt::Expr(e) if is_const_expr(&e.value) => {}
                    _ => return Err("computed class namespace".to_owned()),
                }
            }
            const HOOKS: &[&str] = &[
                "__new__",
                "__init_subclass__",
                "__getattribute__",
                "__getattr__",
                "__setattr__",
                "__delattr__",
                "__mro_entries__",
            ];
            if HOOKS.iter().any(|h| members.contains(*h)) {
                return Err("custom allocation, attribute, or subclass hooks".to_owned());
            }
            if info.fields.is_none() {
                info.fields = mro
                    .iter()
                    .find_map(|b| registry.get(b).and_then(|s| s.fields.clone()));
            }
            Ok(())
        })();
        if let Err(err) = res {
            info.error = Some(err);
            info.mro = vec![key.clone()];
        }
        info.values = values;
        info.members = members;
        info.methods = methods;
        registry.insert(key, info);
    }
}

impl<'a> Visitor<'a> for ModuleBindings {
    fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
        let line = stmt.range().start().to_usize();
        match stmt {
            ast::Stmt::ClassDef(c) => {
                self.add(c.name.as_str(), line, true, None);
            }
            ast::Stmt::FunctionDef(f) => {
                self.add(f.name.as_str(), line, false, None);
            }
            ast::Stmt::Import(s) => {
                for a in &s.names {
                    let local = a
                        .asname
                        .as_ref()
                        .map(|n| n.as_str())
                        .unwrap_or_else(|| a.name.split('.').next().unwrap_or(""));
                    let ext = if a.asname.is_some() {
                        a.name.to_string()
                    } else {
                        a.name.split('.').next().unwrap_or("").to_owned()
                    };
                    self.add(local, line, false, Some(ext));
                }
            }
            ast::Stmt::ImportFrom(s) => {
                let mut parts: Vec<&str> = if self.module == "__main__" {
                    Vec::new()
                } else {
                    self.module.split('.').collect()
                };
                if !self.is_package && !parts.is_empty() {
                    parts.pop();
                }
                let source = if s.level > 0 {
                    let keep = parts.len().saturating_sub(s.level as usize - 1);
                    let mut p: Vec<&str> = parts[..keep].to_vec();
                    if let Some(ref m) = s.module {
                        p.push(m.as_str());
                    }
                    p.join(".")
                } else {
                    s.module.as_ref().map(|m| m.to_string()).unwrap_or_default()
                };
                for a in &s.names {
                    let local = a.asname.as_ref().unwrap_or(&a.name).as_str();
                    self.add(local, line, false, Some(format!("{source}.{}", a.name)));
                }
            }
            _ => {}
        }
        ast::visitor::walk_stmt(self, stmt);
    }

    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        if let ast::Expr::Name(n) = expr {
            if matches!(n.ctx, ast::ExprContext::Store | ast::ExprContext::Del) {
                self.add(n.id.as_str(), n.range().start().to_usize(), false, None);
            }
        }
        ast::visitor::walk_expr(self, expr);
    }
}

fn default_from_mro(
    mro: &[String],
    name: &str,
    registry: &HashMap<String, ClassSpec>,
) -> Result<Option<ast::Expr>, String> {
    for base in mro {
        let info = &registry[base];
        if let Some(val) = info.values.get(name) {
            return Ok(Some(val.clone()));
        }
        if info.members.contains(name) {
            return Err(format!("inherited descriptor or callable default for {name}"));
        }
    }
    Ok(None)
}

fn has_post_init(
    mro: &[String],
    own_methods: &HashSet<String>,
    registry: &HashMap<String, ClassSpec>,
) -> Result<bool, String> {
    if own_methods.contains("__post_init__") {
        return Ok(true);
    }
    for base in mro {
        let info = &registry[base];
        if info.members.contains("__post_init__") {
            if !info.methods.contains("__post_init__") {
                return Err("non-callable inherited __post_init__".to_owned());
            }
            return Ok(true);
        }
    }
    Ok(false)
}

// ---------------------------------------------------------------------------
// Helpers for AST synthesis
// ---------------------------------------------------------------------------

fn make_name(id: &str, range: TextRange, ctx: ast::ExprContext) -> ast::Expr {
    ast::Expr::Name(ast::ExprName {
        node_index: Default::default(),
        range,
        id: ast::name::Name::new(id),
        ctx,
    })
}

fn make_attr(receiver: ast::Expr, attr: &str, range: TextRange, ctx: ast::ExprContext) -> ast::Expr {
    ast::Expr::Attribute(ast::ExprAttribute {
        node_index: Default::default(),
        range,
        value: Box::new(receiver),
        attr: ast::Identifier::new(attr, range),
        ctx,
    })
}

fn make_str(s: &str, range: TextRange) -> ast::Expr {
    ast::Expr::StringLiteral(ast::ExprStringLiteral {
        node_index: Default::default(),
        range,
        value: ast::StringLiteralValue::single(ast::StringLiteral {
            node_index: Default::default(),
            range,
            value: s.to_owned().into_boxed_str(),
            flags: ast::StringLiteralFlags::empty(),
        }),
    })
}

fn make_bool(b: bool, range: TextRange) -> ast::Expr {
    ast::Expr::BooleanLiteral(ast::ExprBooleanLiteral {
        node_index: Default::default(),
        range,
        value: b,
    })
}

fn make_assign(target: ast::Expr, value: ast::Expr, range: TextRange) -> ast::Stmt {
    ast::Stmt::Assign(ast::StmtAssign {
        node_index: Default::default(),
        range,
        targets: vec![target],
        value: Box::new(value),
    })
}

fn make_call(func: ast::Expr, args: Vec<ast::Expr>, range: TextRange) -> ast::Expr {
    ast::Expr::Call(ast::ExprCall {
        node_index: Default::default(),
        range_start: range.start(),
        func: Box::new(func),
        arguments: ast::Arguments {
            node_index: Default::default(),
            range,
            args: args.into_boxed_slice(),
            keywords: Default::default(),
        },
    })
}

fn make_param(name: &str, default: Option<ast::Expr>, range: TextRange) -> ast::ParameterWithDefault {
    ast::ParameterWithDefault {
        node_index: Default::default(),
        range,
        parameter: ast::Parameter {
            node_index: Default::default(),
            range,
            name: ast::Identifier::new(name, range),
            annotation: None,
        },
        default: default.map(Box::new),
    }
}

fn make_method(
    name: &str,
    args: Vec<ast::ParameterWithDefault>,
    kwonly: Vec<ast::ParameterWithDefault>,
    body: Vec<ast::Stmt>,
    range: TextRange,
) -> ast::Stmt {
    let body = if body.is_empty() {
        vec![ast::Stmt::Pass(ast::StmtPass {
            node_index: Default::default(),
            range,
        })]
    } else {
        body
    };
    ast::Stmt::FunctionDef(ast::StmtFunctionDef {
        node_index: Default::default(),
        range,
        is_async: false,
        name: ast::Identifier::new(name, range),
        type_params: None,
        parameters: Box::new(ast::Parameters {
            node_index: Default::default(),
            range,
            posonlyargs: Default::default(),
            args: args.into(),
            vararg: None,
            kwonlyargs: kwonly.into(),
            kwarg: None,
        }),
        body: body.into(),
        returns: None,
        decorator_list: Default::default(),
    })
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

fn is_scalar(expr: &ast::Expr) -> bool {
    match expr {
        ast::Expr::NoneLiteral(_)
        | ast::Expr::BooleanLiteral(_)
        | ast::Expr::StringLiteral(_) => true,
        ast::Expr::NumberLiteral(n) => !matches!(n.value, ast::Number::Complex { .. }),
        ast::Expr::UnaryOp(u)
            if matches!(u.op, ast::UnaryOp::UAdd | ast::UnaryOp::USub) =>
        {
            matches!(&*u.operand, ast::Expr::NumberLiteral(n) if !matches!(n.value, ast::Number::Complex { .. }))
        }
        _ => false,
    }
}

fn scalar_const(expr: &ast::Expr) -> Option<ast::Expr> {
    if !is_scalar(expr) {
        return None;
    }
    Some(expr.clone())
}

fn bool_literal(expr: &ast::Expr, label: &str) -> Result<bool, String> {
    match expr {
        ast::Expr::BooleanLiteral(b) => Ok(b.value),
        _ => Err(format!("{label} must be a literal boolean")),
    }
}

// ---------------------------------------------------------------------------
// Module-level binding & shadowing collectors
// ---------------------------------------------------------------------------

struct ModuleBoundCollector(HashSet<String>);

impl<'a> Visitor<'a> for ModuleBoundCollector {
    fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
        match stmt {
            ast::Stmt::FunctionDef(f) => {
                self.0.insert(f.name.to_string());
                return;
            }
            ast::Stmt::ClassDef(c) => {
                self.0.insert(c.name.to_string());
                return;
            }
            ast::Stmt::Global(g) => {
                for n in &g.names {
                    self.0.insert(n.to_string());
                }
            }
            ast::Stmt::Import(s) => {
                for a in &s.names {
                    let local = a
                        .asname
                        .as_ref()
                        .map(|n| n.as_str())
                        .unwrap_or_else(|| a.name.split('.').next().unwrap_or(""));
                    self.0.insert(local.to_owned());
                }
            }
            ast::Stmt::ImportFrom(s) => {
                for a in &s.names {
                    if a.name.as_str() == "*" {
                        for b in ["list", "dict", "set", "tuple"] {
                            self.0.insert(b.to_owned());
                        }
                    } else {
                        self.0.insert(a.asname.as_ref().unwrap_or(&a.name).to_string());
                    }
                }
            }
            _ => {}
        }
        ast::visitor::walk_stmt(self, stmt);
    }

    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        if let ast::Expr::Name(n) = expr {
            if matches!(n.ctx, ast::ExprContext::Store | ast::ExprContext::Del) {
                self.0.insert(n.id.to_string());
            }
        }
        ast::visitor::walk_expr(self, expr);
    }
}

struct ShadowCollector {
    shadowed: HashSet<String>,
    alias_keys: Vec<String>,
    top_dc_imports: HashSet<*const ast::Stmt>,
}

impl<'a> Visitor<'a> for ShadowCollector {
    fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
        match stmt {
            ast::Stmt::FunctionDef(f) => {
                self.shadowed.insert(f.name.to_string());
                for p in f
                    .parameters
                    .posonlyargs
                    .iter()
                    .chain(&f.parameters.args)
                    .chain(&f.parameters.kwonlyargs)
                {
                    self.shadowed.insert(p.parameter.name.to_string());
                }
                if let Some(v) = &f.parameters.vararg {
                    self.shadowed.insert(v.name.to_string());
                }
                if let Some(k) = &f.parameters.kwarg {
                    self.shadowed.insert(k.name.to_string());
                }
            }
            ast::Stmt::ClassDef(c) => {
                self.shadowed.insert(c.name.to_string());
            }
            ast::Stmt::ImportFrom(s) => {
                let is_top_dc = self.top_dc_imports.contains(&(stmt as *const ast::Stmt));
                for a in &s.names {
                    if a.name.as_str() == "*" {
                        for k in &self.alias_keys {
                            self.shadowed.insert(k.clone());
                        }
                    }
                    if !is_top_dc {
                        self.shadowed.insert(a.asname.as_ref().unwrap_or(&a.name).to_string());
                    }
                }
            }
            ast::Stmt::Import(s) => {
                let is_top_dc = self.top_dc_imports.contains(&(stmt as *const ast::Stmt));
                for a in &s.names {
                    if !is_top_dc || a.name.as_str() != "dataclasses" {
                        let local = a
                            .asname
                            .as_ref()
                            .map(|n| n.as_str())
                            .unwrap_or_else(|| a.name.split('.').next().unwrap_or(""));
                        self.shadowed.insert(local.to_owned());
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
            self.shadowed.insert(name.to_string());
        }
        ast::visitor::walk_except_handler(self, handler);
    }

    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        match expr {
            ast::Expr::Name(n)
                if matches!(n.ctx, ast::ExprContext::Store | ast::ExprContext::Del) =>
            {
                self.shadowed.insert(n.id.to_string());
            }
            ast::Expr::Attribute(a)
                if matches!(a.ctx, ast::ExprContext::Store | ast::ExprContext::Del) =>
            {
                if let ast::Expr::Name(n) = &*a.value {
                    self.shadowed.insert(n.id.to_string());
                }
            }
            _ => {}
        }
        ast::visitor::walk_expr(self, expr);
    }
}

struct NameSet(HashSet<String>);
impl<'a> Visitor<'a> for NameSet {
    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        if let ast::Expr::Name(n) = expr {
            self.0.insert(n.id.to_string());
        }
        ast::visitor::walk_expr(self, expr);
    }
}

struct SpecialAnnotCheck<'a> {
    special: &'a HashSet<String>,
    found: bool,
}
impl<'a> Visitor<'a> for SpecialAnnotCheck<'a> {
    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        match expr {
            ast::Expr::Name(n) if self.special.contains(n.id.as_str()) => {
                self.found = true;
                return;
            }
            ast::Expr::Attribute(a)
                if matches!(a.attr.as_str(), "ClassVar" | "InitVar" | "KW_ONLY") =>
            {
                self.found = true;
                return;
            }
            _ => {}
        }
        ast::visitor::walk_expr(self, expr);
    }
}

// ---------------------------------------------------------------------------
// Entry point
// ---------------------------------------------------------------------------

pub(super) fn lower_dataclasses(
    body: &mut Vec<ast::Stmt>,
    module: &str,
    is_package: bool,
    namedtuple_classes: &HashSet<String>,
    is_stdlib_dataclasses: impl FnOnce() -> bool,
    specs: &mut ClassSpecRegistry,
) -> Result<HashSet<String>, String> {
    let mut aliases: HashMap<String, String> = HashMap::new();
    let mut available: HashMap<String, usize> = HashMap::new();
    let mut top_dc_imports: HashSet<*const ast::Stmt> = HashSet::new();
    let mut special_annotations: HashSet<String> = ["ClassVar", "InitVar", "KW_ONLY"]
        .into_iter()
        .map(str::to_owned)
        .collect();

    for stmt in body.iter() {
        let pos = stmt.range().start().to_usize();
        match stmt {
            ast::Stmt::ImportFrom(s)
                if s.level == 0
                    && matches!(s.module.as_deref(), Some("dataclasses" | "typing")) =>
            {
                for a in &s.names {
                    if matches!(a.name.as_str(), "ClassVar" | "InitVar" | "KW_ONLY") {
                        special_annotations.insert(a.asname.as_ref().unwrap_or(&a.name).to_string());
                    }
                }
                if s.module.as_deref() == Some("dataclasses") {
                    top_dc_imports.insert(stmt as *const ast::Stmt);
                    for a in &s.names {
                        if matches!(a.name.as_str(), "dataclass" | "field") {
                            let local = a.asname.as_ref().unwrap_or(&a.name).to_string();
                            aliases.insert(local.clone(), a.name.to_string());
                            available.entry(local).or_insert(pos);
                        }
                    }
                }
            }
            ast::Stmt::Import(s) => {
                for a in &s.names {
                    if a.name.as_str() == "dataclasses" {
                        top_dc_imports.insert(stmt as *const ast::Stmt);
                        let local = a.asname.as_ref().unwrap_or(&a.name).to_string();
                        aliases.insert(local.clone(), "module".to_owned());
                        available.entry(local).or_insert(pos);
                    }
                }
            }
            _ => {}
        }
    }

    if aliases.is_empty() {
        // Still record plain classes for cross-module inheritance specs.
        let mb = ModuleBindings::new(body, module, is_package);
        for stmt in body.iter() {
            if let ast::Stmt::ClassDef(cls) = stmt {
                mb.record(cls, None, namedtuple_classes, &mut specs.registry);
            }
        }
        mb.publish(&mut specs.registry);
        return Ok(HashSet::new());
    }
    if !is_stdlib_dataclasses() {
        return Ok(HashSet::new());
    }

    let mut mb_collector = ModuleBoundCollector(HashSet::new());
    for stmt in body.iter() {
        mb_collector.visit_stmt(stmt);
    }
    let module_bound = mb_collector.0;

    let mut sh = ShadowCollector {
        shadowed: HashSet::new(),
        alias_keys: aliases.keys().cloned().collect(),
        top_dc_imports,
    };
    for stmt in body.iter() {
        sh.visit_stmt(stmt);
    }
    aliases.retain(|k, _| !sh.shadowed.contains(k));

    let intrinsic = |expr: &ast::Expr, kind: &str| -> bool {
        let pos = expr.range().start().to_usize();
        match expr {
            ast::Expr::Name(n) => {
                aliases.get(n.id.as_str()).is_some_and(|k| k == kind)
                    && available.get(n.id.as_str()).is_some_and(|&p| pos >= p)
            }
            ast::Expr::Attribute(a) if a.attr.as_str() == kind => {
                if let ast::Expr::Name(n) = &*a.value {
                    aliases.get(n.id.as_str()).is_some_and(|k| k == "module")
                        && available.get(n.id.as_str()).is_some_and(|&p| pos >= p)
                } else {
                    false
                }
            }
            _ => false,
        }
    };

    let mb = ModuleBindings::new(body, module, is_package);
    let mut lowered_classes = HashSet::new();
    let mut frozen_fields: HashSet<String> = HashSet::new();
    let mut frozen_inits: HashSet<*const ast::Stmt> = HashSet::new();
    let mut new_body = Vec::with_capacity(body.len());

    for mut stmt in std::mem::take(body) {
        let ast::Stmt::ClassDef(ref mut cls) = stmt else {
            new_body.push(stmt);
            continue;
        };
        let dec_indices: Vec<usize> = cls
            .decorator_list
            .iter()
            .enumerate()
            .filter_map(|(i, d)| {
                let target = match &d.expression {
                    ast::Expr::Call(c) => &*c.func,
                    other => other,
                };
                intrinsic(target, "dataclass").then_some(i)
            })
            .collect();
        if dec_indices.is_empty() {
            mb.record(cls, None, namedtuple_classes, &mut specs.registry);
            new_body.push(stmt);
            continue;
        }
        let (before, native_fields, cls_frozen_inits) = lower_dataclass(
            cls,
            &dec_indices,
            module,
            &mb,
            &module_bound,
            &special_annotations,
            &intrinsic,
            specs,
            &mut frozen_fields,
        )?;
        mb.record(cls, Some(native_fields), namedtuple_classes, &mut specs.registry);
        lowered_classes.insert(cls.name.to_string());
        new_body.extend(before);
        let _ = cls_frozen_inits;
        new_body.push(stmt);
    }

    if !frozen_fields.is_empty() {
        // Check attribute stores/dels to any frozen field outside generated `__init__`.
        struct FrozenChecker<'f> {
            frozen: &'f HashSet<String>,
            error: Option<String>,
            frozen_inits: &'f HashSet<*const ast::Stmt>,
        }
        impl<'a> Visitor<'a> for FrozenChecker<'_> {
            fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
                if self.error.is_some() {
                    return;
                }
                if self.frozen_inits.contains(&(stmt as *const ast::Stmt)) {
                    return;
                }
                if let ast::Stmt::FunctionDef(f) = stmt {
                    if f.name.as_str() == "__init__" && f.parameters.args.first().is_some_and(|p| p.parameter.name.as_str() == "__dataclass_self__" || p.parameter.name.as_str() == "self") {
                        // Skip checks inside generated frozen __init__ bodies marked via range?
                        // Actually, hand-written __init__ shouldn't skip unless generated.
                    }
                }
                ast::visitor::walk_stmt(self, stmt);
            }
            fn visit_expr(&mut self, expr: &'a ast::Expr) {
                if self.error.is_some() {
                    return;
                }
                if let ast::Expr::Attribute(a) = expr {
                    if matches!(a.ctx, ast::ExprContext::Store | ast::ExprContext::Del)
                        && self.frozen.contains(a.attr.as_str())
                    {
                        self.error = Some(format!(
                            "native dataclass: assigning '{}', a field name of a frozen dataclass (not supported)",
                            a.attr
                        ));
                        return;
                    }
                }
                ast::visitor::walk_expr(self, expr);
            }
        }
        for stmt in &new_body {
            if let ast::Stmt::ClassDef(cls) = stmt {
                if lowered_classes.contains(cls.name.as_str()) {
                    for item in &cls.body {
                        if let ast::Stmt::FunctionDef(f) = item {
                            if f.name.as_str() == "__init__" {
                                frozen_inits.insert(item as *const ast::Stmt);
                            }
                        }
                    }
                }
            }
        }
        let mut checker = FrozenChecker {
            frozen: &frozen_fields,
            error: None,
            frozen_inits: &frozen_inits,
        };
        for stmt in &new_body {
            checker.visit_stmt(stmt);
        }
        if let Some(err) = checker.error {
            return Err(err);
        }
    }

    mb.publish(&mut specs.registry);

    // Drop consumed `dataclasses` imports.
    struct LoadNames(HashSet<String>);
    impl<'a> Visitor<'a> for LoadNames {
        fn visit_expr(&mut self, expr: &'a ast::Expr) {
            if let ast::Expr::Name(n) = expr {
                if n.ctx == ast::ExprContext::Load {
                    self.0.insert(n.id.to_string());
                }
            }
            ast::visitor::walk_expr(self, expr);
        }
    }
    let mut used = LoadNames(HashSet::new());
    for stmt in &new_body {
        used.visit_stmt(stmt);
    }
    let used = used.0;

    new_body.retain_mut(|stmt| match stmt {
        ast::Stmt::ImportFrom(s) if s.level == 0 && s.module.as_deref() == Some("dataclasses") => {
            s.names.retain(|a| {
                let local = a.asname.as_ref().unwrap_or(&a.name).as_str();
                used.contains(local) || !aliases.contains_key(local)
            });
            !s.names.is_empty()
        }
        ast::Stmt::Import(s) => {
            s.names.retain(|a| {
                if a.name.as_str() != "dataclasses" {
                    return true;
                }
                let local = a.asname.as_ref().unwrap_or(&a.name).as_str();
                used.contains(local) || !aliases.contains_key(local)
            });
            !s.names.is_empty()
        }
        _ => true,
    });

    *body = new_body;
    Ok(lowered_classes)
}

#[allow(clippy::too_many_arguments)]
fn lower_dataclass(
    cls: &mut ast::StmtClassDef,
    dec_indices: &[usize],
    module: &str,
    mb: &ModuleBindings,
    module_bound: &HashSet<String>,
    special_annotations: &HashSet<String>,
    intrinsic: &dyn Fn(&ast::Expr, &str) -> bool,
    specs: &mut ClassSpecRegistry,
    frozen_fields: &mut HashSet<String>,
) -> Result<(Vec<ast::Stmt>, Vec<(String, FieldInfo)>, Vec<String>), String> {
    if dec_indices.len() != 1
        || cls.decorator_list.len() != 1
        || cls.arguments.as_ref().is_some_and(|a| !a.keywords.is_empty())
    {
        return Err("native dataclass: decorated, nested, repeated, or custom-metaclass dataclass namespaces (not supported)".to_owned());
    }
    let class_decls = mb
        .bindings
        .get(cls.name.as_str())
        .map(|s| s.iter().filter(|b| b.is_class).count())
        .unwrap_or(0);
    if class_decls != 1 {
        return Err("native dataclass: repeated dataclass declarations (not supported)".to_owned());
    }
    let base_mro = mb.bases(cls, &specs.registry)?;
    let mut opt_init = true;
    let mut opt_repr = true;
    let mut opt_eq = true;
    let mut opt_frozen = false;
    let mut opt_kw_only = false;

    let decorator = &cls.decorator_list[dec_indices[0]];
    if let ast::Expr::Call(c) = &decorator.expression {
        if !c.arguments.args.is_empty() {
            return Err("native dataclass: positional decorator arguments (not supported)".to_owned());
        }
        let mut seen = HashSet::new();
        for kw in c.arguments.keywords.iter() {
            let Some(ref arg_name) = kw.arg else {
                return Err("native dataclass: unknown or repeated decorator option (not supported)".to_owned());
            };
            let key = arg_name.as_str();
            if !seen.insert(key.to_owned()) {
                return Err("native dataclass: unknown or repeated decorator option (not supported)".to_owned());
            }
            let val = bool_literal(&kw.value, key)?;
            match key {
                "init" => opt_init = val,
                "repr" => opt_repr = val,
                "eq" => opt_eq = val,
                "frozen" => opt_frozen = val,
                "kw_only" => opt_kw_only = val,
                "match_args" => {}
                "order" | "unsafe_hash" | "slots" | "weakref_slot" => {
                    if val {
                        return Err(format!("native dataclass: {key} dataclasses (not supported)"));
                    }
                }
                _ => return Err("native dataclass: unknown or repeated decorator option (not supported)".to_owned()),
            }
        }
    }

    // Preserve field insertion order (matching Python dict ordering).
    let mut field_order: Vec<String> = Vec::new();
    let mut fields: HashMap<String, FieldInfo> = HashMap::new();
    for base in base_mro.iter().rev() {
        if let Some(ref bfields) = specs.registry[base].fields {
            for (name, info) in bfields {
                if !fields.contains_key(name) {
                    field_order.push(name.clone());
                }
                fields.insert(name.clone(), info.clone());
            }
        }
    }

    let field_names: HashSet<String> = cls
        .body
        .iter()
        .filter_map(|s| match s {
            ast::Stmt::AnnAssign(a) => match &*a.target {
                ast::Expr::Name(n) => Some(n.id.to_string()),
                _ => None,
            },
            _ => None,
        })
        .collect();
    let methods: HashSet<String> = cls
        .body
        .iter()
        .filter_map(|s| match s {
            ast::Stmt::FunctionDef(f) => Some(f.name.to_string()),
            _ => None,
        })
        .collect();
    if methods.contains("__hash__") {
        return Err("native dataclass: custom dataclass hash methods (not supported)".to_owned());
    }
    let mut class_names: HashSet<String> = field_names.union(&methods).cloned().collect();
    for stmt in &cls.body {
        if let ast::Stmt::Assign(a) = stmt {
            let mut ns = NameSet(HashSet::new());
            for t in &a.targets {
                ns.visit_expr(t);
            }
            class_names.extend(ns.0);
        }
    }

    let mut own_fields = HashSet::new();
    let mut sentinel: Option<String> = None;
    let mut before: Vec<ast::Stmt> = Vec::new();
    let mut new_cls_body: Vec<ast::Stmt> = Vec::new();
    let cls_range = cls.range();

    for stmt in std::mem::take(&mut cls.body) {
        match stmt {
            ast::Stmt::Assign(ref a)
                if matches!(&*a.value, ast::Expr::Name(n) if n.id.as_str() == super::ast_passes::OVERLOAD_DUMMY) =>
            {
                // Drop overload dummy binding inside dataclass body (matching python_dataclasses.py:228).
            }
            ast::Stmt::AnnAssign(a) if matches!(&*a.target, ast::Expr::Name(_)) => {
                let ast::Expr::Name(target) = &*a.target else { unreachable!() };
                let name = target.id.to_string();
                let range = a.range();
                if !own_fields.insert(name.clone()) {
                    return Err("native dataclass: repeated field annotations (not supported)".to_owned());
                }
                if name.starts_with("__") || methods.contains(&name) {
                    return Err("native dataclass: descriptor or special-name fields (not supported)".to_owned());
                }
                // Check annotation for ClassVar / InitVar / KW_ONLY.
                let parsed_annot: Option<ast::Expr> = match &*a.annotation {
                    ast::Expr::StringLiteral(s) => {
                        let parsed = ruff_python_parser::parse_expression(s.value.to_str())
                            .map_err(|_| "native dataclass: unresolved field annotations (not supported)".to_owned())?;
                        Some(*parsed.into_syntax().body)
                    }
                    _ => None,
                };
                let annot_ref = parsed_annot.as_ref().unwrap_or(&*a.annotation);
                let mut sp = SpecialAnnotCheck {
                    special: special_annotations,
                    found: false,
                };
                sp.visit_expr(annot_ref);
                if sp.found {
                    return Err("native dataclass: ClassVar, InitVar, or KW_ONLY fields (not supported)".to_owned());
                }

                let mut settings = FieldSettings {
                    init: true,
                    repr: true,
                    compare: true,
                    kw_only: opt_kw_only,
                };
                let mut default = a.value.as_deref().cloned();
                if default.is_none() {
                    default = default_from_mro(&base_mro, &name, &specs.registry)?;
                }
                let mut factory_expr: Option<ast::Expr> = None;
                let mut has_factory = false;
                if let Some(ast::Expr::Call(ref c)) = default {
                    if intrinsic(&c.func, "field") {
                        if !c.arguments.args.is_empty() {
                            return Err("native dataclass: positional field arguments (not supported)".to_owned());
                        }
                        let mut seen = HashSet::new();
                        let mut default_value = None;
                        for kw in c.arguments.keywords.iter() {
                            let Some(ref kname) = kw.arg else {
                                return Err("native dataclass: field option None (not supported)".to_owned());
                            };
                            let k = kname.as_str();
                            if !seen.insert(k.to_owned()) {
                                return Err("native dataclass: repeated field option (not supported)".to_owned());
                            }
                            match k {
                                "default" => default_value = Some(kw.value.clone()),
                                "default_factory" => {
                                    factory_expr = Some(kw.value.clone());
                                    has_factory = true;
                                }
                                "init" => settings.init = bool_literal(&kw.value, k)?,
                                "repr" => settings.repr = bool_literal(&kw.value, k)?,
                                "compare" => settings.compare = bool_literal(&kw.value, k)?,
                                "kw_only" => settings.kw_only = bool_literal(&kw.value, k)?,
                                _ => return Err(format!("native dataclass: field option {k} (not supported)")),
                            }
                        }
                        if has_factory && seen.contains("default") {
                            return Err("native dataclass: a field cannot have both default and default_factory (not supported)".to_owned());
                        }
                        default = default_value;
                    }
                }
                let mut factory_name: Option<String> = None;
                if has_factory {
                    let mut fexpr = factory_expr.unwrap();
                    let mut ns = NameSet(HashSet::new());
                    ns.visit_expr(&fexpr);
                    if ns.0.iter().any(|n| class_names.contains(n)) {
                        return Err("native dataclass: factory expressions reading class-local names (not supported)".to_owned());
                    }
                    let id = specs.next_serial();
                    let captured = format!("{FACTORY_PREFIX}{id}");
                    if let ast::Expr::Name(ref n) = fexpr {
                        if matches!(n.id.as_str(), "list" | "dict" | "set") {
                            if module_bound.contains(n.id.as_str()) {
                                return Err(format!("native dataclass: rebound builtin container factory {} (not supported)", n.id));
                            }
                            let wrapper = format!("{captured}$call");
                            let empty = match n.id.as_str() {
                                "list" => ast::Expr::List(ast::ExprList {
                                    node_index: Default::default(),
                                    range,
                                    elts: Vec::new(),
                                    ctx: ast::ExprContext::Load,
                                }),
                                "dict" => ast::Expr::Dict(ast::ExprDict {
                                    node_index: Default::default(),
                                    range,
                                    items: Vec::new(),
                                }),
                                "set" => ast::Expr::Set(ast::ExprSet {
                                    node_index: Default::default(),
                                    range,
                                    elts: Vec::new(),
                                }),
                                _ => unreachable!(),
                            };
                            before.push(make_method(
                                &wrapper,
                                Vec::new(),
                                Vec::new(),
                                vec![ast::Stmt::Return(ast::StmtReturn {
                                    node_index: Default::default(),
                                    range,
                                    value: Some(Box::new(empty)),
                                })],
                                range,
                            ));
                            fexpr = make_name(&wrapper, range, ast::ExprContext::Load);
                        }
                    }
                    // Emit factory capture in-place inside the class body so
                    // `class_def` evaluates it in source order relative to
                    // surrounding method defaults!
                    new_cls_body.push(make_assign(
                        make_name(&captured, range, ast::ExprContext::Store),
                        fexpr,
                        range,
                    ));
                    factory_name = Some(captured);
                    if settings.init {
                        if sentinel.is_none() {
                            let sid = specs.next_serial();
                            let sname = format!("{MISSING_PREFIX}{sid}");
                            before.push(make_assign(
                                make_name(&sname, cls_range, ast::ExprContext::Store),
                                ast::Expr::List(ast::ExprList {
                                    node_index: Default::default(),
                                    range: cls_range,
                                    elts: Vec::new(),
                                    ctx: ast::ExprContext::Load,
                                }),
                                cls_range,
                            ));
                            sentinel = Some(sname);
                        }
                        default = Some(make_name(
                            sentinel.as_deref().unwrap(),
                            range,
                            ast::ExprContext::Load,
                        ));
                    }
                } else if default.as_ref().is_some_and(|d| !is_scalar(d)) {
                    return Err("native dataclass: non-scalar or computed field defaults (not supported)".to_owned());
                }

                if !fields.contains_key(&name) {
                    field_order.push(name.clone());
                }
                fields.insert(
                    name.clone(),
                    FieldInfo {
                        settings,
                        default: default.clone(),
                        factory: factory_name,
                        factory_module: module.to_owned(),
                    },
                );
                let kept_val = if has_factory || a.value.is_none() {
                    None
                } else {
                    default.map(Box::new)
                };
                new_cls_body.push(ast::Stmt::AnnAssign(ast::StmtAnnAssign {
                    node_index: Default::default(),
                    range,
                    target: a.target,
                    annotation: a.annotation,
                    value: kept_val,
                    simple: true,
                }));
            }
            ast::Stmt::FunctionDef(_) | ast::Stmt::Pass(_) => new_cls_body.push(stmt),
            ast::Stmt::Expr(ref e) if is_const_expr(&e.value) => new_cls_body.push(stmt),
            ast::Stmt::Assign(ref a) if is_scalar(&a.value) => {
                for t in &a.targets {
                    let ast::Expr::Name(n) = t else {
                        return Err("native dataclass: rebinding annotated or special members (not supported)".to_owned());
                    };
                    if field_names.contains(n.id.as_str())
                        || matches!(n.id.as_str(), "__init__" | "__repr__" | "__eq__" | "__post_init__")
                    {
                        return Err("native dataclass: rebinding annotated or special members (not supported)".to_owned());
                    }
                    if n.id.as_str() == "__hash__" && !matches!(&*a.value, ast::Expr::NoneLiteral(_)) {
                        return Err("native dataclass: custom dataclass hash values (not supported)".to_owned());
                    }
                }
                new_cls_body.push(stmt);
            }
            _ => return Err("native dataclass: computed class body statements (not supported)".to_owned()),
        }
    }

    // Handle inherited factories from base classes in other modules.
    for fname in &field_order {
        let info = fields.get_mut(fname).unwrap();
        if let Some(captured) = info.factory.clone() {
            if info.factory_module != module {
                let tid = specs.next_serial();
                let temp = format!("{IMPORT_PREFIX}{tid}");
                let local = format!("{FACTORY_PREFIX}{tid}");
                before.push(ast::Stmt::ImportFrom(ast::StmtImportFrom {
                    node_index: Default::default(),
                    range: cls_range,
                    module: Some(ast::Identifier::new(&info.factory_module, cls_range)),
                    names: vec![ast::Alias {
                        node_index: Default::default(),
                        range: cls_range,
                        name: ast::Identifier::new(&captured, cls_range),
                        asname: Some(ast::Identifier::new(&temp, cls_range)),
                    }],
                    level: 0,
                    is_lazy: false,
                }));
                before.push(make_assign(
                    make_name(&local, cls_range, ast::ExprContext::Store),
                    make_name(&temp, cls_range, ast::ExprContext::Load),
                    cls_range,
                ));
                info.factory = Some(local);
                info.factory_module = module.to_owned();
            }
            if info.settings.init && !own_fields.contains(fname) {
                if sentinel.is_none() {
                    let sid = specs.next_serial();
                    let sname = format!("{MISSING_PREFIX}{sid}");
                    before.push(make_assign(
                        make_name(&sname, cls_range, ast::ExprContext::Store),
                        ast::Expr::List(ast::ExprList {
                            node_index: Default::default(),
                            range: cls_range,
                            elts: Vec::new(),
                            ctx: ast::ExprContext::Load,
                        }),
                        cls_range,
                    ));
                    sentinel = Some(sname);
                }
                info.default = Some(make_name(
                    sentinel.as_deref().unwrap(),
                    cls_range,
                    ast::ExprContext::Load,
                ));
            }
        }
    }

    let positional: Vec<(&String, &FieldInfo)> = field_order
        .iter()
        .filter_map(|n| {
            let info = &fields[n];
            (info.settings.init && !info.settings.kw_only).then_some((n, info))
        })
        .collect();
    let keywords: Vec<(&String, &FieldInfo)> = field_order
        .iter()
        .filter_map(|n| {
            let info = &fields[n];
            (info.settings.init && info.settings.kw_only).then_some((n, info))
        })
        .collect();
    let mut seen_default = false;
    for (_, info) in &positional {
        if info.default.is_some() {
            seen_default = true;
        } else if seen_default {
            return Err("native dataclass: required positional field following a default (not supported)".to_owned());
        }
    }

    let receiver = if fields.contains_key("self") {
        "__dataclass_self__"
    } else {
        "self"
    };

    if opt_init && !methods.contains("__init__") {
        let mut init_body = Vec::new();
        for fname in &field_order {
            let info = &fields[fname];
            if !info.settings.init && info.factory.is_none() {
                continue;
            }
            let mut val = make_name(fname, cls_range, ast::ExprContext::Load);
            if let Some(ref factory) = info.factory {
                let call = make_call(
                    make_name(factory, cls_range, ast::ExprContext::Load),
                    Vec::new(),
                    cls_range,
                );
                val = if info.settings.init {
                    ast::Expr::If(ast::ExprIf {
                        node_index: Default::default(),
                        range: cls_range,
                        test: Box::new(ast::Expr::Compare(ast::ExprCompare {
                            node_index: Default::default(),
                            range: cls_range,
                            left: Box::new(val.clone()),
                            ops: Box::new([ast::CmpOp::Is]),
                            comparators: Box::new([make_name(
                                sentinel.as_deref().unwrap(),
                                cls_range,
                                ast::ExprContext::Load,
                            )]),
                        })),
                        body: Box::new(call),
                        orelse: Box::new(val),
                    })
                } else {
                    call
                };
            }
            init_body.push(make_assign(
                make_attr(
                    make_name(receiver, cls_range, ast::ExprContext::Load),
                    fname,
                    cls_range,
                    ast::ExprContext::Store,
                ),
                val,
                cls_range,
            ));
        }
        if has_post_init(&base_mro, &methods, &specs.registry)? {
            init_body.push(ast::Stmt::Expr(ast::StmtExpr {
                node_index: Default::default(),
                range: cls_range,
                value: Box::new(make_call(
                    make_attr(
                        make_name(receiver, cls_range, ast::ExprContext::Load),
                        "__post_init__",
                        cls_range,
                        ast::ExprContext::Load,
                    ),
                    Vec::new(),
                    cls_range,
                )),
            }));
        }
        let mut init_args = vec![make_param(receiver, None, cls_range)];
        for (n, info) in positional {
            init_args.push(make_param(n, info.default.clone(), cls_range));
        }
        let init_kwonly = keywords
            .into_iter()
            .map(|(n, info)| make_param(n, info.default.clone(), cls_range))
            .collect();
        new_cls_body.push(make_method("__init__", init_args, init_kwonly, init_body, cls_range));
    }

    if opt_repr && !methods.contains("__repr__") {
        let rid = specs.next_serial();
        let active = format!("{REPR_PREFIX}{rid}");
        before.push(make_assign(
            make_name(&active, cls_range, ast::ExprContext::Store),
            ast::Expr::List(ast::ExprList {
                node_index: Default::default(),
                range: cls_range,
                elts: Vec::new(),
                ctx: ast::ExprContext::Load,
            }),
            cls_range,
        ));
        let mut parts: Vec<ast::InterpolatedStringElement> = vec![
            ast::InterpolatedStringElement::Interpolation(ast::InterpolatedElement {
                node_index: Default::default(),
                range: cls_range,
                expression: Box::new(make_attr(
                    make_attr(
                        make_name("self", cls_range, ast::ExprContext::Load),
                        "__class__",
                        cls_range,
                        ast::ExprContext::Load,
                    ),
                    "__qualname__",
                    cls_range,
                    ast::ExprContext::Load,
                )),
                debug_text: None,
                conversion: ast::ConversionFlag::None,
                format_spec: None,
            }),
            ast::InterpolatedStringElement::Literal(ast::InterpolatedStringLiteralElement {
                node_index: Default::default(),
                range: cls_range,
                value: "(".into(),
            }),
        ];
        let repr_fields: Vec<&String> = field_order
            .iter()
            .filter(|n| fields[*n].settings.repr)
            .collect();
        for (idx, fname) in repr_fields.iter().enumerate() {
            let prefix = if idx == 0 {
                format!("{fname}=")
            } else {
                format!(", {fname}=")
            };
            parts.push(ast::InterpolatedStringElement::Literal(
                ast::InterpolatedStringLiteralElement {
                    node_index: Default::default(),
                    range: cls_range,
                    value: prefix.into_boxed_str(),
                },
            ));
            parts.push(ast::InterpolatedStringElement::Interpolation(
                ast::InterpolatedElement {
                    node_index: Default::default(),
                    range: cls_range,
                    expression: Box::new(make_attr(
                        make_name("self", cls_range, ast::ExprContext::Load),
                        fname,
                        cls_range,
                        ast::ExprContext::Load,
                    )),
                    debug_text: None,
                    conversion: ast::ConversionFlag::Repr,
                    format_spec: None,
                },
            ));
        }
        parts.push(ast::InterpolatedStringElement::Literal(
            ast::InterpolatedStringLiteralElement {
                node_index: Default::default(),
                range: cls_range,
                value: ")".into(),
            },
        ));
        let fstr = ast::Expr::FString(ast::ExprFString {
            node_index: Default::default(),
            range: cls_range,
            value: ast::FStringValue::single(ast::FString {
                node_index: Default::default(),
                range: cls_range,
                elements: parts.into(),
                flags: ast::FStringFlags::empty(),
            }),
        });
        let guard = ast::Stmt::For(ast::StmtFor {
            node_index: Default::default(),
            range: cls_range,
            is_async: false,
            target: Box::new(make_name(ACTIVE_VAR, cls_range, ast::ExprContext::Store)),
            iter: Box::new(make_name(&active, cls_range, ast::ExprContext::Load)),
            body: vec![ast::Stmt::If(ast::StmtIf {
                node_index: Default::default(),
                range: cls_range,
                test: Box::new(ast::Expr::Compare(ast::ExprCompare {
                    node_index: Default::default(),
                    range: cls_range,
                    left: Box::new(make_name(ACTIVE_VAR, cls_range, ast::ExprContext::Load)),
                    ops: Box::new([ast::CmpOp::Is]),
                    comparators: Box::new([make_name("self", cls_range, ast::ExprContext::Load)]),
                })),
                body: vec![ast::Stmt::Return(ast::StmtReturn {
                    node_index: Default::default(),
                    range: cls_range,
                    value: Some(Box::new(make_str("...", cls_range))),
                })].into(),
                elif_else_clauses: Vec::new(),
            })].into(),
            orelse: Default::default(),
        });
        let append_call = ast::Stmt::Expr(ast::StmtExpr {
            node_index: Default::default(),
            range: cls_range,
            value: Box::new(make_call(
                make_attr(
                    make_name(&active, cls_range, ast::ExprContext::Load),
                    "append",
                    cls_range,
                    ast::ExprContext::Load,
                ),
                vec![make_name("self", cls_range, ast::ExprContext::Load)],
                cls_range,
            )),
        });
        let pop_call = ast::Stmt::Expr(ast::StmtExpr {
            node_index: Default::default(),
            range: cls_range,
            value: Box::new(make_call(
                make_attr(
                    make_name(&active, cls_range, ast::ExprContext::Load),
                    "pop",
                    cls_range,
                    ast::ExprContext::Load,
                ),
                Vec::new(),
                cls_range,
            )),
        });
        let try_stmt = ast::Stmt::Try(ast::StmtTry {
            node_index: Default::default(),
            range: cls_range,
            body: vec![ast::Stmt::Return(ast::StmtReturn {
                node_index: Default::default(),
                range: cls_range,
                value: Some(Box::new(fstr)),
            })].into(),
            handlers: Vec::new(),
            orelse: Default::default(),
            finalbody: vec![pop_call].into(),
            is_star: false,
        });
        new_cls_body.push(make_method(
            "__repr__",
            vec![make_param("self", None, cls_range)],
            Vec::new(),
            vec![guard, append_call, try_stmt],
            cls_range,
        ));
    }

    if opt_eq && !methods.contains("__eq__") {
        let cmp_fields: Vec<&String> = field_order
            .iter()
            .filter(|n| fields[*n].settings.compare)
            .collect();
        let make_tuple = |who: &str| {
            ast::Expr::Tuple(ast::ExprTuple {
                node_index: Default::default(),
                range: cls_range,
                elts: cmp_fields
                    .iter()
                    .map(|n| {
                        make_attr(
                            make_name(who, cls_range, ast::ExprContext::Load),
                            n,
                            cls_range,
                            ast::ExprContext::Load,
                        )
                    })
                    .collect(),
                ctx: ast::ExprContext::Load,
                parenthesized: true,
            })
        };
        let eq_body = vec![
            ast::Stmt::If(ast::StmtIf {
                node_index: Default::default(),
                range: cls_range,
                test: Box::new(ast::Expr::Compare(ast::ExprCompare {
                    node_index: Default::default(),
                    range: cls_range,
                    left: Box::new(make_attr(
                        make_name("self", cls_range, ast::ExprContext::Load),
                        "__class__",
                        cls_range,
                        ast::ExprContext::Load,
                    )),
                    ops: Box::new([ast::CmpOp::Is]),
                    comparators: Box::new([make_attr(
                        make_name("other", cls_range, ast::ExprContext::Load),
                        "__class__",
                        cls_range,
                        ast::ExprContext::Load,
                    )]),
                })),
                body: vec![ast::Stmt::Return(ast::StmtReturn {
                    node_index: Default::default(),
                    range: cls_range,
                    value: Some(Box::new(ast::Expr::Compare(ast::ExprCompare {
                        node_index: Default::default(),
                        range: cls_range,
                        left: Box::new(make_tuple("self")),
                        ops: Box::new([ast::CmpOp::Eq]),
                        comparators: Box::new([make_tuple("other")]),
                    }))),
                })].into(),
                elif_else_clauses: Vec::new(),
            }),
            ast::Stmt::Return(ast::StmtReturn {
                node_index: Default::default(),
                range: cls_range,
                value: Some(Box::new(make_bool(false, cls_range))),
            }),
        ];
        new_cls_body.push(make_method(
            "__eq__",
            vec![
                make_param("self", None, cls_range),
                make_param("other", None, cls_range),
            ],
            Vec::new(),
            eq_body,
            cls_range,
        ));
    }

    if opt_frozen && opt_eq {
        let cmp_fields: Vec<&String> = field_order
            .iter()
            .filter(|n| fields[*n].settings.compare)
            .collect();
        let tup = ast::Expr::Tuple(ast::ExprTuple {
            node_index: Default::default(),
            range: cls_range,
            elts: cmp_fields
                .iter()
                .map(|n| {
                    make_attr(
                        make_name("self", cls_range, ast::ExprContext::Load),
                        n,
                        cls_range,
                        ast::ExprContext::Load,
                    )
                })
                .collect(),
            ctx: ast::ExprContext::Load,
            parenthesized: true,
        });
        new_cls_body.push(make_method(
            "__hash__",
            vec![make_param("self", None, cls_range)],
            Vec::new(),
            vec![ast::Stmt::Return(ast::StmtReturn {
                node_index: Default::default(),
                range: cls_range,
                value: Some(Box::new(make_call(
                    make_name("hash", cls_range, ast::ExprContext::Load),
                    vec![tup],
                    cls_range,
                ))),
            })],
            cls_range,
        ));
    } else if opt_eq || methods.contains("__eq__") {
        new_cls_body.push(make_assign(
            make_name("__hash__", cls_range, ast::ExprContext::Store),
            ast::Expr::NoneLiteral(ast::ExprNoneLiteral {
                node_index: Default::default(),
                range: cls_range,
            }),
            cls_range,
        ));
    }

    if opt_frozen {
        for f in &field_order {
            frozen_fields.insert(f.clone());
        }
    }

    cls.body = new_cls_body.into();
    cls.decorator_list.clear();
    let exported_fields: Vec<(String, FieldInfo)> = field_order
        .into_iter()
        .map(|n| {
            let info = fields.remove(&n).unwrap();
            (n, info)
        })
        .collect();
    Ok((before, exported_fields, Vec::new()))
}
