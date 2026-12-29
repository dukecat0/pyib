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
use ast::visitor::Visitor;
use ruff_python_ast as ast;
use ruff_text_size::Ranged;
use serde_json::{json, Value};
use std::collections::{HashMap, HashSet};
use std::path::Path;
use std::rc::Rc;

type Result<T> = std::result::Result<T, Diagnostic>;

/// `BEFORE_WITH`'s argument in this frontend's own `with` lowering, which
/// keeps the manager in a temporary instead of on the stack: one instruction
/// for entering and one for each exit. CPython's `BEFORE_WITH` takes no
/// argument, so neither value can be mistaken for it (`ir::lower`).
pub const WITH_EXIT_ONLY: usize = 1;
pub const WITH_ENTER_ONLY: usize = 2;

pub fn load(path: &Path) -> Result<Loaded> {
    let mut units = Vec::new();
    let mut visited = HashSet::new();
    let mut failed_stdlib = HashSet::new();
    let mut class_specs = super::dataclasses::ClassSpecRegistry::new();
    let strict_mode = std::env::var_os("PYIB_STRICT").is_some_and(|v| v == "1");
    let root = path.parent().unwrap_or(Path::new("."));
    let mut resolver = super::modules::ModuleResolver::new(root);
    visit(
        Some(path),
        "__main__",
        false,
        false,
        strict_mode,
        &mut resolver,
        &mut visited,
        &mut failed_stdlib,
        &mut class_specs,
        &mut units,
    )?;
    // CPython's LOAD_FAST_CHECK, which the bytecode frontend gets for free.
    for unit in &mut units {
        crate::ir::lower::mark_unbound_checks(unit);
    }
    Ok(Loaded {
        units,
        source: Some(super::SourceProgram::default()),
        fallback: None,
    })
}

fn visit(
    path: Option<&Path>,
    module: &str,
    package: bool,
    in_stdlib: bool,
    strict_mode: bool,
    resolver: &mut super::modules::ModuleResolver,
    visited: &mut HashSet<String>,
    failed_stdlib: &mut HashSet<String>,
    class_specs: &mut super::dataclasses::ClassSpecRegistry,
    units: &mut Vec<CodeUnit>,
) -> Result<()> {
    if !visited.insert(module.to_owned()) {
        return Ok(());
    }
    let (file_path_buf, source, is_virtual) = match path {
        Some(file_path) => {
            let source = Source::read(file_path).map_err(|e| Diagnostic {
                path: file_path.to_owned(),
                line: 1,
                column: 1,
                message: e.to_string(),
            })?;
            (file_path.to_owned(), source, false)
        }
        None if super::virtual_stdlib::lookup(module).is_some() => {
            let text = super::virtual_stdlib::lookup(module).unwrap();
            let virtual_path = std::path::PathBuf::from(format!("<builtin {module}>"));
            let source = Source::new(virtual_path.clone(), text.to_owned());
            (virtual_path, source, true)
        }
        None => {
            // PEP 420 namespace package: emit an empty module initializer.
            let virtual_path = std::path::PathBuf::from(format!("<namespace {module}>"));
            let source = Source::new(virtual_path, String::new());
            let mut emitter = Emitter::new(&source, module, "<module>", true, false, Vec::new(), Rc::default(), Rc::default(), Rc::default());
            emitter.emit("RETURN_CONST", None, Value::Null, "");
            units.push(emitter.unit);
            return Ok(());
        }
    };
    let file_path = file_path_buf.as_path();
    let cache_key = if !is_virtual && module != "__main__" && !file_path.starts_with(resolver.root()) {
        stdlib_cache_key(file_path, module, package, &source.text)
    } else {
        None
    };
    let (imports, module_unit, children) = if let Some(cached) = cache_key.as_deref().and_then(read_stdlib_cache) {
        (cached.imports, cached.unit, cached.children)
    } else {
        let mut tree = super::parse::parse(&source)?;
        let mut top_body: Vec<ast::Stmt> = std::mem::take(&mut tree.body).into_iter().collect();
        super::ast_passes::lower_functools_lite(&mut top_body);
        tree.body = top_body.into();
        let folded = super::modules::fold_import_errors(&mut tree.body, module, package, resolver).map_err(
            |message| Diagnostic {
                path: file_path.to_owned(),
                line: 1,
                column: 1,
                message,
            },
        )?;
        super::modules::erase_type_checking(&mut tree.body, module);
        let is_stdlib_typing = |r: &mut super::modules::ModuleResolver| {
            match r.find("typing") {
                Ok(Some(found)) => r.is_stdlib_source(found.path.as_deref()),
                Ok(None) => true,
                Err(_) => false,
            }
        };
        let mut top_body: Vec<ast::Stmt> = std::mem::take(&mut tree.body).into_iter().collect();
        let has_overloads = super::ast_passes::lower_overloads(&mut top_body, || is_stdlib_typing(resolver))
            .map_err(|message| Diagnostic {
                path: file_path.to_owned(),
                line: 1,
                column: 1,
                message,
            })?;
        let namedtuple_classes = super::ast_passes::lower_namedtuples(&mut top_body, || is_stdlib_typing(resolver))
            .map_err(|message| Diagnostic {
                path: file_path.to_owned(),
                line: 1,
                column: 1,
                message,
            })?;
        super::ast_passes::lower_zip_star(&mut top_body);
        tree.body = top_body.into();
        if has_overloads && visited.insert(super::ast_passes::OVERLOAD_MODULE.to_owned()) {
            let dummy_src = Source::new(
                std::path::PathBuf::from("<native typing.overload>"),
                String::new(),
            );
            let mut rt = Emitter::new(
                &dummy_src,
                super::ast_passes::OVERLOAD_MODULE,
                "<module>",
                false,
                false,
                Vec::new(),
                Rc::default(),
                Rc::default(),
                Rc::default(),
            );
            let dummy_stmt = super::ast_passes::overload_dummy_stmt();
            rt.stmt(&dummy_stmt)?;
            rt.emit("RETURN_CONST", None, Value::Null, "");
            let rt_children = std::mem::take(&mut rt.children);
            units.push(rt.unit);
            units.extend(rt_children);
        }
        let mut pre_imports = Vec::new();
        collect_imports_filtered(&tree.body, module, package, in_stdlib, &mut pre_imports);
        let is_stdlib_dataclasses = |r: &mut super::modules::ModuleResolver| {
            match r.find("dataclasses") {
                Ok(Some(found)) => r.is_stdlib_source(found.path.as_deref()),
                Ok(None) => true,
                Err(_) => false,
            }
        };
        // Pre-load non-dataclass imports so base class specs are registered
        // before lowering `@dataclass` subclasses (matching python_bridge).
        for target in &pre_imports {
            if target.name.is_empty() {
                continue;
            }
            if target.speculative && resolver.is_known_builtin_member(&target.name) {
                continue;
            }
            if target.speculative {
                if let Some((parent, _)) = target.name.rsplit_once('.') {
                    if resolver.is_native_single_file_module(parent) {
                        continue;
                    }
                }
            }
            let components: Vec<_> = target.name.split('.').collect();
            for count in 1..=components.len() {
                let name = components[..count].join(".");
                if failed_stdlib.contains(&name) {
                    if in_stdlib && !strict_mode {
                        return Err(Diagnostic {
                            path: file_path.to_owned(),
                            line: 1,
                            column: 1,
                            message: format!("failed stdlib dependency '{name}'"),
                        });
                    }
                    break;
                }
                if count == components.len()
                    && target.speculative
                    && resolver.is_known_builtin_member(&name)
                {
                    continue;
                }
                let found = resolver.find(&name).map_err(|message| Diagnostic {
                    path: file_path.to_owned(),
                    line: 1,
                    column: 1,
                    message,
                })?;
                if let Some(found) = found {
                    let is_stdlib = resolver.is_stdlib_source(found.path.as_deref());
                    if name == "dataclasses" && is_stdlib {
                        continue;
                    }
                    if is_stdlib && !in_stdlib && !strict_mode {
                        let saved_units = units.len();
                        let saved_visited = visited.clone();
                        let saved_specs = class_specs.clone_snapshot();
                        if visit(
                            found.path.as_deref(),
                            &name,
                            found.is_package,
                            true,
                            strict_mode,
                            resolver,
                            visited,
                            failed_stdlib,
                            class_specs,
                            units,
                        )
                        .is_err()
                        {
                            units.truncate(saved_units);
                            *visited = saved_visited;
                            *class_specs = saved_specs;
                            failed_stdlib.insert(name);
                            break;
                        }
                    } else {
                        visit(
                            found.path.as_deref(),
                            &name,
                            found.is_package,
                            in_stdlib || is_stdlib,
                            strict_mode,
                            resolver,
                            visited,
                            failed_stdlib,
                            class_specs,
                            units,
                        )?;
                    }
                } else if super::virtual_stdlib::lookup(&name).is_some() {
                    visit(
                        None,
                        &name,
                        false,
                        true,
                        strict_mode,
                        resolver,
                        visited,
                        failed_stdlib,
                        class_specs,
                        units,
                    )?;
                }
            }
        }
        let mut top_body: Vec<ast::Stmt> = std::mem::take(&mut tree.body).into_iter().collect();
        let dataclass_classes = super::dataclasses::lower_dataclasses(
            &mut top_body,
            module,
            package,
            &namedtuple_classes,
            || is_stdlib_dataclasses(resolver),
            class_specs,
        )
        .map_err(|message| Diagnostic {
            path: file_path.to_owned(),
            line: 1,
            column: 1,
            message,
        })?;
        super::ast_passes::lower_abstract_instantiation(&mut top_body);
        tree.body = top_body.into();
        let mut imports = Vec::new();
        collect_imports_filtered(&tree.body, module, package, in_stdlib, &mut imports);
        let star_exports = Rc::new(resolve_star_exports(&tree.body, module, package, resolver, file_path)?);
        let mut bound = collect_module_bound(&tree.body);
        if has_overloads {
            bound.insert(super::ast_passes::OVERLOAD_DUMMY.to_owned());
        }
        for names in star_exports.values() {
            bound.extend(names.iter().cloned());
        }
        let imported_modules = Rc::new(collect_imported_modules(&tree.body));
        let module_bound = Rc::new(bound);
        let mut emitter = Emitter::new(
            &source,
            module,
            "<module>",
            package,
            false,
            Vec::new(),
            module_bound,
            star_exports.clone(),
            imported_modules,
        );
        emitter.namedtuple_classes = namedtuple_classes;
        emitter.dataclass_classes = dataclass_classes;
        if has_overloads {
            emitter.number("LOAD_CONST", 0);
            emitter.constant(json!([super::ast_passes::OVERLOAD_DUMMY]));
            emitter.emit("IMPORT_NAME", Some(0), json!(super::ast_passes::OVERLOAD_MODULE), "");
            emitter.emit("IMPORT_FROM", Some(0), json!(super::ast_passes::OVERLOAD_DUMMY), "");
            emitter.store_name(super::ast_passes::OVERLOAD_DUMMY);
            emitter.op("POP_TOP");
        }
        emitter.body(&tree.body)?;
        emitter.emit("RETURN_CONST", None, Value::Null, "");
        let children = std::mem::take(&mut emitter.children);
        let _ = folded;
        if star_exports.is_empty() {
            if let Some(key) = cache_key.as_deref() {
                write_stdlib_cache(
                    key,
                    &CachedModule {
                        imports: imports.clone(),
                        unit: emitter.unit.clone(),
                        children: children.clone(),
                    },
                );
            }
        }
        (imports, emitter.unit, children)
    };
    for target in imports {
        if target.name.is_empty() {
            continue;
        }
        if target.speculative {
            if resolver.is_known_builtin_member(&target.name) {
                continue;
            }
            if let Some((parent, _)) = target.name.rsplit_once('.') {
                if resolver.is_native_single_file_module(parent) {
                    continue;
                }
            }
        }
        // Parent packages initialize before their imported submodules.
        let components: Vec<_> = target.name.split('.').collect();
        for count in 1..=components.len() {
            let name = components[..count].join(".");
            if failed_stdlib.contains(&name) {
                if in_stdlib && !strict_mode {
                    return Err(Diagnostic {
                        path: file_path.to_owned(),
                        line: 1,
                        column: 1,
                        message: format!("failed stdlib dependency '{name}'"),
                    });
                }
                break;
            }
            if count == components.len()
                && target.speculative
                && resolver.is_known_builtin_member(&name)
            {
                continue;
            }
            let found = match resolver.find(&name) {
                Ok(found) => found,
                Err(message) => {
                    return Err(Diagnostic {
                        path: file_path.to_owned(),
                        line: 1,
                        column: 1,
                        message,
                    });
                }
            };
            if let Some(found) = found {
                let is_stdlib = resolver.is_stdlib_source(found.path.as_deref());
                if is_stdlib && !in_stdlib && !strict_mode {
                    let saved_units = units.len();
                    let saved_visited = visited.clone();
                    let saved_specs = class_specs.clone_snapshot();
                    if visit(
                        found.path.as_deref(),
                        &name,
                        found.is_package,
                        true,
                        strict_mode,
                        resolver,
                        visited,
                        failed_stdlib,
                        class_specs,
                        units,
                    )
                    .is_err()
                    {
                        units.truncate(saved_units);
                        *visited = saved_visited;
                        *class_specs = saved_specs;
                        failed_stdlib.insert(name);
                        break;
                    }
                } else {
                    visit(
                        found.path.as_deref(),
                        &name,
                        found.is_package,
                        in_stdlib || is_stdlib,
                        strict_mode,
                        resolver,
                        visited,
                        failed_stdlib,
                        class_specs,
                        units,
                    )?;
                }
            } else if super::virtual_stdlib::lookup(&name).is_some() {
                visit(
                    None,
                    &name,
                    false,
                    true,
                    strict_mode,
                    resolver,
                    visited,
                    failed_stdlib,
                    class_specs,
                    units,
                )?;
            }
            // Otherwise this is a builtin (or unavailable) module, resolved by
            // the same registry the bytecode frontend uses. Never import it here.
        }
    }
    // Runtime module initializers run in unit order, so a module's dependencies
    // must precede its own body (definitions alone would hide an ordering bug).
    units.push(module_unit);
    units.extend(children);
    Ok(())
}

#[derive(Clone, serde::Serialize, serde::Deserialize)]
pub(super) struct ImportTarget {
    pub(super) name: String,
    pub(super) speculative: bool,
}

#[derive(serde::Serialize, serde::Deserialize)]
struct CachedModule {
    imports: Vec<ImportTarget>,
    unit: CodeUnit,
    children: Vec<CodeUnit>,
}

fn stdlib_cache_dir() -> Option<std::path::PathBuf> {
    if std::env::var_os("PYIB_NO_CACHE").is_some_and(|v| v == "1") {
        return None;
    }
    if let Some(dir) = std::env::var_os("PYIB_CACHE_DIR").filter(|v| !v.is_empty()) {
        return Some(std::path::PathBuf::from(dir).join("stdlib_v1"));
    }
    if let Some(xdg) = std::env::var_os("XDG_CACHE_HOME").filter(|v| !v.is_empty()) {
        return Some(std::path::PathBuf::from(xdg).join("pyib/stdlib_v1"));
    }
    std::env::var_os("HOME")
        .filter(|v| !v.is_empty())
        .map(|home| std::path::PathBuf::from(home).join(".cache/pyib/stdlib_v1"))
}

fn fnv1a_128(parts: &[&[u8]]) -> (u64, u64) {
    let mut h1: u64 = 0xcbf29ce484222325;
    let mut h2: u64 = 0x84222325cbf29ce4;
    for part in parts {
        for &b in *part {
            h1 ^= u64::from(b);
            h1 = h1.wrapping_mul(0x100000001b3);
            h2 = h2.wrapping_mul(0x100000001b3);
            h2 ^= u64::from(b);
        }
        h1 ^= 0xff;
        h1 = h1.wrapping_mul(0x100000001b3);
        h2 ^= 0x55;
        h2 = h2.wrapping_mul(0x100000001b3);
    }
    (h1, h2)
}

fn compiler_fingerprint() -> String {
    let Ok(exe) = std::env::current_exe() else {
        return env!("CARGO_PKG_VERSION").to_owned();
    };
    let Ok(meta) = std::fs::metadata(&exe) else {
        return env!("CARGO_PKG_VERSION").to_owned();
    };
    let mtime = meta
        .modified()
        .ok()
        .and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok())
        .map_or(0, |d| d.as_nanos());
    format!("{}:{}:{mtime}", env!("CARGO_PKG_VERSION"), meta.len())
}

fn stdlib_cache_key(path: &Path, module: &str, package: bool, text: &str) -> Option<String> {
    stdlib_cache_dir()?;
    let fp = compiler_fingerprint();
    let path_str = path.to_string_lossy();
    let pkg_byte = [u8::from(package)];
    let (h1, h2) = fnv1a_128(&[
        b"source_stdlib_v1",
        fp.as_bytes(),
        module.as_bytes(),
        &pkg_byte,
        path_str.as_bytes(),
        text.as_bytes(),
    ]);
    Some(format!("{h1:016x}{h2:016x}.json"))
}

fn read_stdlib_cache(key: &str) -> Option<CachedModule> {
    let path = stdlib_cache_dir()?.join(key);
    let bytes = std::fs::read(&path).ok()?;
    serde_json::from_slice(&bytes).ok()
}

fn write_stdlib_cache(key: &str, entry: &CachedModule) {
    let Some(dir) = stdlib_cache_dir() else { return };
    if std::fs::create_dir_all(&dir).is_err() {
        return;
    }
    let Ok(bytes) = serde_json::to_vec(entry) else { return };
    let target = dir.join(key);
    let tmp = dir.join(format!("{key}.tmp.{}", std::process::id()));
    if std::fs::write(&tmp, bytes).is_ok() {
        let _ = std::fs::rename(&tmp, &target);
    }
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

#[cfg(test)]
pub(super) fn collect_imports(
    body: &[ast::Stmt],
    module: &str,
    package: bool,
    out: &mut Vec<ImportTarget>,
) {
    collect_imports_filtered(body, module, package, false, out);
}

fn collect_imports_filtered(
    body: &[ast::Stmt],
    module: &str,
    package: bool,
    skip_functions: bool,
    out: &mut Vec<ImportTarget>,
) {
    for stmt in body {
        match stmt {
            ast::Stmt::Import(s) => {
                for alias in &s.names {
                    out.push(ImportTarget {
                        name: alias.name.to_string(),
                        speculative: false,
                    });
                }
            }
            ast::Stmt::ImportFrom(s) => {
                let name = import_name(
                    module,
                    package,
                    s.level,
                    s.module.as_ref().map(|s| s.as_str()).unwrap_or(""),
                );
                if !name.is_empty() {
                    out.push(ImportTarget {
                        name: name.clone(),
                        speculative: false,
                    });
                    for alias in &s.names {
                        if alias.name.as_str() != "*" {
                            out.push(ImportTarget {
                                name: format!("{name}.{}", alias.name),
                                speculative: true,
                            });
                        }
                    }
                }
            }
            ast::Stmt::FunctionDef(s) => {
                if !skip_functions {
                    collect_imports_filtered(&s.body, module, package, skip_functions, out);
                }
            }
            ast::Stmt::ClassDef(s) => {
                collect_imports_filtered(&s.body, module, package, skip_functions, out);
            }
            ast::Stmt::With(s) => {
                collect_imports_filtered(&s.body, module, package, skip_functions, out);
            }
            ast::Stmt::If(s) => {
                collect_imports_filtered(&s.body, module, package, skip_functions, out);
                for c in &s.elif_else_clauses {
                    collect_imports_filtered(&c.body, module, package, skip_functions, out);
                }
            }
            ast::Stmt::While(s) => {
                collect_imports_filtered(&s.body, module, package, skip_functions, out);
                collect_imports_filtered(&s.orelse, module, package, skip_functions, out);
            }
            ast::Stmt::For(s) => {
                collect_imports_filtered(&s.body, module, package, skip_functions, out);
                collect_imports_filtered(&s.orelse, module, package, skip_functions, out);
            }
            ast::Stmt::Try(s) => {
                collect_imports_filtered(&s.body, module, package, skip_functions, out);
                collect_imports_filtered(&s.orelse, module, package, skip_functions, out);
                collect_imports_filtered(&s.finalbody, module, package, skip_functions, out);
                for h in &s.handlers {
                    let ast::ExceptHandler::ExceptHandler(h) = h;
                    collect_imports_filtered(&h.body, module, package, skip_functions, out);
                }
            }
            _ => {}
        }
    }
}

#[derive(Clone)]
struct Loop {
    head: usize,
    cleanups: usize,
}

#[derive(Clone)]
enum Cleanup {
    Region(usize),
    Loop { iterator: bool },
    Handler,
    With { manager: String, is_async: bool },
    Finally(Vec<ast::Stmt>),
}

struct ProtectedRegion {
    start: Option<usize>,
    ranges: Vec<(usize, usize)>,
}
struct Emitter<'a> {
    source: &'a Source,
    unit: CodeUnit,
    children: Vec<CodeUnit>,
    function: bool,
    loops: Vec<Loop>,
    handlers: usize,
    temp: usize,
    /// Comprehension targets get private slots rather than borrowing bindings.
    /// This also preserves outer values if evaluating the body raises.
    scopes: Vec<HashMap<String, String>>,
    globals: HashSet<String>,
    cells: HashSet<String>,
    /// Generator expression frames own references to their enclosing cells.
    /// They arrive as hidden parameters, so resuming never reads call globals.
    capture_params: HashMap<String, String>,
    comprehension_scope: bool,
    with_loops: Vec<usize>,
    cleanups: Vec<Cleanup>,
    regions: Vec<ProtectedRegion>,
    breaks: HashMap<usize, Vec<usize>>,
    /// In a class body: the module globals holding each method's hoisted
    /// defaults, by method name and then parameter (see `class_def`).
    method_defaults: HashMap<String, HashMap<String, String>>,
    /// In a class body: the module global holding each decorated method's
    /// definition-time wrapper (matching `python_defaults.py`).
    method_decorators: HashMap<String, String>,
    /// Active only while evaluating hoisted class-prelude expressions in the
    /// enclosing module body: maps earlier class attributes to their literal
    /// value or hoisted module global.
    class_subst: HashMap<String, ClassAttrBinding>,
    /// Names bound at module scope (assignments, defs, imports, `global`s)
    /// so shadowed builtins are loaded normally instead of wrapped.
    module_bound: Rc<HashSet<String>>,
    /// Resolved export lists for `from mod import *` statements in this module.
    star_exports: Rc<HashMap<String, Vec<String>>>,
    /// Top-level module alias names introduced by `import ...` (for `key=obj.method`).
    imported_modules: Rc<HashSet<String>>,
    /// Classes lowered from `typing.NamedTuple` in this module.
    namedtuple_classes: HashSet<String>,
    /// Classes lowered from `@dataclass` in this module.
    dataclass_classes: HashSet<String>,
    /// Enclosing class name for PEP 8 private name mangling (`__x` -> `_Cls__x`).
    mangle_class: Option<String>,
}

#[derive(Clone)]
enum ClassAttrBinding {
    Literal(Value),
    Global(String),
}

impl<'a> Emitter<'a> {
    fn new(
        source: &'a Source,
        module: &str,
        scope: &str,
        package: bool,
        function: bool,
        params: Vec<String>,
        module_bound: Rc<HashSet<String>>,
        star_exports: Rc<HashMap<String, Vec<String>>>,
        imported_modules: Rc<HashSet<String>>,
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
                runtime_class_bindings: Vec::new(),
                vararg_name: None,
                kwarg_name: None,
                is_generator: false,
                stack_size: 256,
                varnames: params,
                freevars: Vec::new(),
                doc: None,
                instructions: Vec::new(),
                exception_table: Vec::new(),
            },
            children: Vec::new(),
            function,
            loops: Vec::new(),
            handlers: 0,
            temp: 0,
            scopes: Vec::new(),
            globals: HashSet::new(),
            cells: HashSet::new(),
            capture_params: HashMap::new(),
            comprehension_scope: false,
            with_loops: Vec::new(),
            method_defaults: HashMap::new(),
            method_decorators: HashMap::new(),
            class_subst: HashMap::new(),
            module_bound,
            star_exports,
            imported_modules,
            namedtuple_classes: HashSet::new(),
            dataclass_classes: HashSet::new(),
            mangle_class: None,
            cleanups: Vec::new(),
            regions: Vec::new(),
            breaks: HashMap::new(),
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
        if self.function
            && !self.globals.contains(name)
            && !self.unit.freevars.iter().any(|n| n == name)
            && !self.capture_params.contains_key(name)
            && !self.unit.varnames.iter().any(|n| n == name)
        {
            self.unit.varnames.push(name.to_owned());
        }
    }
    fn scoped_name(&self, name: &str) -> String {
        self.scopes
            .iter()
            .rev()
            .find_map(|scope| scope.get(name))
            .cloned()
            .unwrap_or_else(|| name.to_owned())
    }
    fn load_cell(&mut self, name: &str) {
        if let Some(param) = self.capture_params.get(name).cloned() {
            self.emit("LOAD_FAST", None, json!(param), &param);
        } else {
            self.emit("LOAD_CLOSURE", None, json!(name), name);
        }
    }
    fn mangle(&self, name: &str) -> String {
        mangle_ident(self.mangle_class.as_deref(), name)
    }
    fn load_name(&mut self, name: &str) {
        if let Some(binding) = self.class_subst.get(name).cloned() {
            match binding {
                ClassAttrBinding::Literal(value) => {
                    self.constant(value);
                    return;
                }
                ClassAttrBinding::Global(global) => {
                    self.emit("LOAD_NAME", Some(0), json!(global.as_str()), &global);
                    return;
                }
            }
        }
        let mangled = self.mangle(name);
        let name = self.scoped_name(&mangled);
        if self.capture_params.contains_key(&name) {
            self.load_cell(&name);
            self.constant(json!(0));
            self.op("BINARY_SUBSCR");
            return;
        }
        let name = name.as_str();
        let op = if self.cells.contains(name) || self.unit.freevars.iter().any(|n| n == name) {
            "LOAD_DEREF"
        } else if self.function && self.unit.varnames.iter().any(|n| n == name) {
            "LOAD_FAST"
        } else if self.function {
            "LOAD_GLOBAL"
        } else {
            "LOAD_NAME"
        };
        self.emit(op, Some(0), json!(name), name);
    }
    fn store_name(&mut self, name: &str) {
        let mangled = self.mangle(name);
        let name = self.scoped_name(&mangled);
        if self.capture_params.contains_key(&name) {
            self.load_cell(&name);
            self.constant(json!(0));
            self.op("STORE_SUBSCR");
            return;
        }
        let name = name.as_str();
        self.local(name);
        self.emit(
            if self.globals.contains(name) {
                "STORE_GLOBAL"
            } else if self.cells.contains(name) || self.unit.freevars.iter().any(|n| n == name) {
                "STORE_DEREF"
            } else if self.function {
                "STORE_FAST"
            } else {
                "STORE_NAME"
            },
            None,
            json!(name),
            name,
        );
    }
    /// `del name`, as CPython's DELETE_FAST/NAME/GLOBAL. False, emitting
    /// nothing, for a cell or a class-body name, which are not modeled.
    fn delete_name(&mut self, name: &str) -> bool {
        let Some(opname) = self.delete_op(name) else { return false };
        let name = self.scoped_name(name);
        self.local(&name);
        self.emit(opname, None, json!(name), &name);
        true
    }
    fn can_delete_name(&self, name: &str) -> bool {
        self.delete_op(name).is_some()
    }
    fn delete_op(&self, name: &str) -> Option<&'static str> {
        let name = self.scoped_name(name);
        if self.capture_params.contains_key(&name)
            || self.cells.contains(&name)
            || self.unit.freevars.iter().any(|free| *free == name)
        {
            None
        } else if self.globals.contains(&name) {
            Some("DELETE_GLOBAL")
        } else if self.function {
            Some("DELETE_FAST")
        } else if self.unit.is_module_body {
            Some("DELETE_NAME")
        } else {
            None
        }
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

    fn region_start(&mut self) -> usize {
        let id = self.regions.len();
        self.regions.push(ProtectedRegion {
            start: Some(self.unit.instructions.len()),
            ranges: Vec::new(),
        });
        self.cleanups.push(Cleanup::Region(id));
        id
    }

    fn region_close(&mut self, id: usize) {
        if let Some(start) = self.regions[id].start.take() {
            let end = self.unit.instructions.len();
            if start < end {
                self.regions[id].ranges.push((start, end));
            }
        }
    }

    fn region_leave(&mut self, id: usize) {
        assert!(matches!(self.cleanups.pop(), Some(Cleanup::Region(found)) if found == id));
        self.region_close(id);
    }

    fn region_finish(&mut self, id: usize, target: usize, depth: usize, lasti: bool) {
        for &(start, end) in &self.regions[id].ranges {
            self.unit.exception_table.push(ExceptionEntry {
                start,
                end,
                target,
                depth,
                lasti,
            });
        }
    }

    /// Emit a nonlocal exit, then restore the lexical state for other paths.
    /// Closing a region before its finally/with action prevents a cleanup
    /// failure from entering that same cleanup a second time.
    fn unwind(&mut self, depth: usize, finish: impl FnOnce(&mut Self)) -> Result<()> {
        let cleanups = self.cleanups.clone();
        let loops = self.loops.clone();
        let handlers = self.handlers;
        let with_loops = self.with_loops.clone();
        let active: Vec<_> = self.regions.iter().map(|r| r.start.is_some()).collect();
        while self.cleanups.len() > depth {
            match self.cleanups.pop().unwrap() {
                Cleanup::Region(id) => self.region_close(id),
                Cleanup::Loop { iterator } => {
                    self.loops.pop().unwrap();
                    if iterator {
                        self.op("POP_TOP");
                    }
                }
                Cleanup::Handler => {
                    self.op("POP_EXCEPT");
                    self.handlers -= 1;
                }
                Cleanup::With { manager, is_async } => {
                    self.with_loops.pop().unwrap();
                    if is_async {
                        self.async_context_exit(&manager);
                    } else {
                        self.context_exit(&manager);
                    }
                }
                Cleanup::Finally(body) => self.body(&body)?,
            }
        }
        finish(self);
        self.cleanups = cleanups;
        self.loops = loops;
        self.handlers = handlers;
        self.with_loops = with_loops;
        for (id, was_active) in active.into_iter().enumerate() {
            if was_active && self.regions[id].start.is_none() {
                self.regions[id].start = Some(self.unit.instructions.len());
            }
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
            ast::Expr::Starred(s) => self.bind_target(&s.value),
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
                ast::Stmt::With(s) => {
                    for item in &s.items {
                        if let Some(target) = &item.optional_vars {
                            self.bind_target(target);
                        }
                    }
                    self.bindings(&s.body);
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
            ast::Stmt::Global(_) | ast::Stmt::Nonlocal(_) => {}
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
                if let Some(value) = &s.value {
                    self.expr(value)?;
                } else {
                    self.constant(Value::Null);
                }
                if self.cleanups.is_empty() {
                    self.op("RETURN_VALUE");
                } else {
                    let saved = self.temporary();
                    self.store_name(&saved);
                    self.unwind(0, |this| {
                        this.load_name(&saved);
                        this.op("RETURN_VALUE");
                    })?;
                }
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
                    cleanups: self.cleanups.len(),
                });
                self.cleanups.push(Cleanup::Loop { iterator: false });
                self.body(&s.body)?;
                self.back(head);
                self.patch(done);
                self.cleanups.pop();
                let loop_ = self.loops.pop().unwrap();
                self.body(&s.orelse)?;
                for j in self.breaks.remove(&loop_.head).unwrap_or_default() {
                    self.patch(j);
                }
            }
            ast::Stmt::For(s) => {
                if s.is_async {
                    if !self.unit.is_generator {
                        return self.error(s, "async for outside an async function");
                    }
                    let depth = self.operand_depth();
                    self.expr(&s.iter)?;
                    self.op("GET_AITER");
                    let head = self.unit.instructions.len();
                    let protected = self.region_start();
                    self.op("GET_ANEXT");
                    self.constant(Value::Null);
                    let send_head = self.unit.instructions.len();
                    let done = self.jump("SEND");
                    self.number("YIELD_VALUE", 3);
                    self.number("RESUME", 3);
                    self.back(send_head);
                    self.patch(done);
                    self.op("END_SEND");
                    self.region_leave(protected);
                    self.store(&s.target)?;
                    self.loops.push(Loop {
                        head,
                        cleanups: self.cleanups.len(),
                    });
                    self.cleanups.push(Cleanup::Loop { iterator: true });
                    self.body(&s.body)?;
                    self.back(head);
                    let end_async = self.unit.instructions.len();
                    self.region_finish(protected, end_async, depth + 1, false);
                    self.op("END_ASYNC_FOR");
                    self.cleanups.pop();
                    let loop_ = self.loops.pop().unwrap();
                    self.body(&s.orelse)?;
                    for j in self.breaks.remove(&loop_.head).unwrap_or_default() {
                        self.patch(j);
                    }
                    return Ok(());
                }
                self.expr(&s.iter)?;
                self.op("GET_ITER");
                let head = self.unit.instructions.len();
                let done = self.jump("FOR_ITER");
                self.store(&s.target)?;
                self.loops.push(Loop {
                    head,
                    cleanups: self.cleanups.len(),
                });
                self.cleanups.push(Cleanup::Loop { iterator: true });
                self.body(&s.body)?;
                self.back(head);
                self.patch(done);
                self.op("END_FOR");
                self.cleanups.pop();
                let loop_ = self.loops.pop().unwrap();
                self.body(&s.orelse)?;
                for j in self.breaks.remove(&loop_.head).unwrap_or_default() {
                    self.patch(j);
                }
            }
            ast::Stmt::Break(s) => {
                let Some(loop_) = self.loops.last().cloned() else {
                    return self.error(s, "break outside loop");
                };
                self.unwind(loop_.cleanups, |this| {
                    let jump = this.jump("JUMP_FORWARD");
                    this.breaks.entry(loop_.head).or_default().push(jump);
                })?;
            }
            ast::Stmt::Continue(s) => {
                let Some(loop_) = self.loops.last().cloned() else {
                    return self.error(s, "continue outside loop");
                };
                self.unwind(loop_.cleanups + 1, |this| this.back(loop_.head))?;
            }
            ast::Stmt::Raise(s) => {
                if let Some(e) = &s.exc {
                    self.expr(e)?;
                    if let Some(cause) = &s.cause {
                        self.expr(cause)?;
                    }
                    self.number("RAISE_VARARGS", if s.cause.is_some() { 2 } else { 1 });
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
                let is_star = s.names.iter().any(|a| a.name.as_str() == "*");
                if is_star {
                    let target = import_name(
                        &self.unit.module,
                        self.unit.is_package,
                        s.level,
                        s.module.as_ref().map(|m| m.as_str()).unwrap_or(""),
                    );
                    let Some(exported) = self.star_exports.get(&target).cloned() else {
                        return self.error(s, "source star imports are unsupported");
                    };
                    self.constant(json!(s.level));
                    self.constant(json!(exported));
                    self.emit(
                        "IMPORT_NAME",
                        None,
                        json!(s.module.as_ref().map(|m| m.as_str()).unwrap_or("")),
                        "",
                    );
                    for name in &exported {
                        self.emit("IMPORT_FROM", None, json!(name.as_str()), "");
                        self.store_name(name);
                    }
                    self.op("POP_TOP");
                } else {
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
            }
            ast::Stmt::Try(s) => self.try_stmt(s)?,
            ast::Stmt::With(s) => {
                if s.is_async && !self.unit.is_generator {
                    return self.error(s, "async with outside an async function");
                }
                self.with_items(&s.items, 0, &s.body, s.is_async)?;
            }
            // `del c[k]` and `del c[a:b]`, as CPython compiles them: the
            // container, the key (a slice builds one), DELETE_SUBSCR.
            ast::Stmt::Delete(s) => {
                for target in &s.targets {
                    match target {
                        ast::Expr::Name(n) => {
                            if !self.delete_name(n.id.as_str()) {
                                return self.error(target, "source `del` of a captured or class-body name is unsupported");
                            }
                        }
                        ast::Expr::Subscript(subscript) => {
                            self.expr(&subscript.value)?;
                            self.expr(&subscript.slice)?;
                            self.op("DELETE_SUBSCR");
                        }
                        ast::Expr::Attribute(attr) => {
                            self.expr(&attr.value)?;
                            let attr_name = self.mangle(attr.attr.as_str());
                            self.emit("DELETE_ATTR", None, json!(attr_name), "");
                        }
                        _ => {
                            return self.error(target, "source `del` of this target is unsupported");
                        }
                    }
                }
            }
            _ => return self.error(stmt, "this statement is outside the native source subset"),
        }
        Ok(())
    }
    fn store(&mut self, target: &ast::Expr) -> Result<()> {
        match target {
            ast::Expr::Name(n) => self.store_name(n.id.as_str()),
            ast::Expr::Attribute(a) => {
                self.expr(&a.value)?;
                let attr_name = self.mangle(a.attr.as_str());
                self.emit("STORE_ATTR", None, json!(attr_name), "");
            }
            ast::Expr::Subscript(s) => {
                self.expr(&s.value)?;
                if let ast::Expr::Slice(slice) = &*s.slice {
                    if slice.step.is_none() {
                        for bound in [&slice.lower, &slice.upper] {
                            if let Some(value) = bound {
                                self.expr(value)?;
                            } else {
                                self.constant(Value::Null);
                            }
                        }
                        self.op("STORE_SLICE");
                        return Ok(());
                    }
                }
                self.expr(&s.slice)?;
                self.op("STORE_SUBSCR");
            }
            ast::Expr::Tuple(t) => {
                self.unpack(&t.elts)?;
            }
            ast::Expr::List(t) => {
                self.unpack(&t.elts)?;
            }
            _ => return self.error(target, "unsupported assignment target"),
        }
        Ok(())
    }
    fn unpack(&mut self, targets: &[ast::Expr]) -> Result<()> {
        let starred: Vec<_> = targets
            .iter()
            .enumerate()
            .filter(|(_, target)| matches!(target, ast::Expr::Starred(_)))
            .collect();
        if let Some(&(before, target)) = starred.first() {
            if starred.len() != 1 || before > 255 {
                return self.error(target, "unsupported starred assignment shape");
            }
            // UNPACK_EX's shared lowering indexes sequence storage. A source
            // assignment may instead receive a range, string or generator.
            self.number("BUILD_LIST", 0);
            self.number("SWAP", 2);
            self.append_iterated("LIST_APPEND");
            self.number("UNPACK_EX", before | ((targets.len() - before - 1) << 8));
        } else {
            self.number("UNPACK_SEQUENCE", targets.len());
        }
        for target in targets {
            match target {
                ast::Expr::Starred(s) => self.store(&s.value)?,
                _ => self.store(target)?,
            }
        }
        Ok(())
    }
    fn function_def(&mut self, s: &ast::StmtFunctionDef) -> Result<()> {
        self.emit_function(s, true)
    }

    fn emit_function(&mut self, s: &ast::StmtFunctionDef, bind: bool) -> Result<()> {
        let mut params = Vec::new();
        let mut defaults = Vec::new();
        for p in s
            .parameters
            .posonlyargs
            .iter()
            .chain(s.parameters.args.iter())
        {
            params.push(self.mangle(p.parameter.name.as_str()));
            if let Some(d) = &p.default {
                defaults.push(d.as_ref());
            }
        }
        // Keyword-only parameters follow the positional ones in `varnames`,
        // before `*args` and `**kwargs`, and count in `arg_count` but not in
        // `positional_count` -- CPython's code-object layout, which is what
        // the call binder reads. Their defaults travel as MAKE_FUNCTION's
        // 0x02 operand, a name -> value map.
        let positional = params.len();
        let mut keyword_defaults = Vec::new();
        for p in &s.parameters.kwonlyargs {
            let pname = self.mangle(p.parameter.name.as_str());
            params.push(pname.clone());
            if let Some(d) = &p.default {
                keyword_defaults.push((pname, d.as_ref()));
            }
        }
        if self.function && !keyword_defaults.is_empty() {
            return self.error(s, "keyword-only defaults on nested source functions are unsupported");
        }
        let in_class_body = !self.function && !self.unit.is_module_body;
        let mut emitted_decorators = 0usize;
        for decorator in &s.decorator_list {
            let structural = is_structural_method_decorator(&decorator.expression);
            if in_class_body && !structural {
                if self.method_decorators.contains_key(s.name.as_str()) {
                    // Custom method decorator was hoisted into the module
                    // prelude (`method_decorator_global`); skip emitting it
                    // inside the class body.
                    continue;
                }
                return self.error(decorator, "this source function decorator is unsupported");
            }
            self.expr(&decorator.expression)?;
            emitted_decorators += 1;
        }
        let scope = self.unit.name.split_once(':').unwrap().1;
        let mut qual = if scope == "<module>" {
            s.name.to_string()
        } else if self.function {
            format!("{scope}.<locals>.{}", s.name)
        } else {
            format!("{scope}.{}", s.name)
        };
        let mut code_name = s.name.to_string();
        if self.function
            && self
                .children
                .iter()
                .any(|unit| unit.name == format!("{}:{qual}", self.unit.module))
        {
            // Both function values can remain live after rebinding the name.
            // Give repeated nested definitions distinct code units.
            code_name = format!("<def{}_{}>", self.temp, s.name);
            self.temp += 1;
            qual = format!("{scope}.<locals>.{code_name}");
        }
        let mut child = Self::new(
            self.source,
            &self.unit.module,
            &qual,
            self.unit.is_package,
            true,
            params,
            self.module_bound.clone(),
            self.star_exports.clone(),
            self.imported_modules.clone(),
        );
        child.mangle_class = self.mangle_class.clone();
        if let Some(mapping) = self.method_defaults.get(s.name.as_str()) {
            child.unit.method_default_globals = mapping.clone();
            defaults.clear();
            keyword_defaults.clear();
        }
        if let Some(dec_global) = self.method_decorators.get(s.name.as_str()) {
            child.unit.method_decorator_global = Some(dec_global.clone());
        }
        child.unit.positional_count = positional;
        child.unit.posonly_count = s.parameters.posonlyargs.len();
        child.unit.vararg_name = s.parameters.vararg.as_ref().map(|p| p.name.to_string());
        child.unit.kwarg_name = s.parameters.kwarg.as_ref().map(|p| p.name.to_string());
        for name in [
            child.unit.vararg_name.clone(),
            child.unit.kwarg_name.clone(),
        ]
        .into_iter()
        .flatten()
        {
            child.local(&name);
        }
        let mut facts = FunctionFacts::default();
        facts.visit_body(&s.body);
        facts.generator |= s.is_async;
        let lexical = LexicalFacts::function(s);
        child.globals = lexical.globals.clone();
        for name in lexical.free() {
            if self.scoped_name(&name) != name {
                return self.error(
                    s,
                    "source closures over comprehension targets are unsupported",
                );
            }
            if self.function
                && (self.unit.varnames.contains(&name)
                    || self.unit.freevars.contains(&name)
                    || self.capture_params.contains_key(&name))
            {
                child.unit.freevars.push(name);
            } else if lexical.nonlocals.contains(&name) {
                return self.error(s, format!("nonlocal '{name}' has no enclosing binding"));
            }
        }
        child.unit.freevars.sort();
        let mut bound: Vec<_> = lexical.bound.iter().collect();
        bound.sort();
        for name in bound {
            if !child.globals.contains(name) && !lexical.nonlocals.contains(name) {
                child.local(name);
            }
        }
        child.cells = lexical
            .captured
            .intersection(&lexical.bound)
            .filter(|name| !lexical.globals.contains(*name) && !lexical.nonlocals.contains(*name))
            .cloned()
            .collect();
        if !child.unit.freevars.is_empty() {
            child.number("COPY_FREE_VARS", child.unit.freevars.len());
        }
        let mut cells: Vec<_> = child.cells.iter().cloned().collect();
        cells.sort();
        for name in cells {
            child.emit("MAKE_CELL", None, json!(name), &name);
        }
        child.unit.is_generator = facts.generator;
        if facts.generator {
            child.op("RETURN_GENERATOR");
            child.op("POP_TOP");
            child.number("RESUME", 0);
        }
        let start = child.unit.instructions.len();
        child.unit.doc = body_docstring(&s.body);
        child.bindings(&s.body);
        child.body(&s.body)?;
        child.emit("RETURN_CONST", None, Value::Null, "");
        if facts.generator {
            let end = child.unit.instructions.len();
            child.emit(
                "CALL_INTRINSIC_1",
                None,
                Value::Null,
                "INTRINSIC_STOPITERATION_ERROR",
            );
            child.number("RERAISE", 1);
            child.unit.exception_table.push(ExceptionEntry {
                start,
                end,
                target: end,
                depth: 0,
                lasti: true,
            });
        }
        let captures = child.unit.freevars.clone();
        self.children.push(child.unit);
        self.children.extend(child.children);
        let mut flags = if defaults.is_empty() {
            0
        } else {
            if let Some(values) = defaults
                .iter()
                .map(|d| default_literal(d))
                .collect::<Option<Vec<_>>>()
            {
                self.constant(Value::Array(values));
            } else {
                for value in &defaults {
                    self.expr(value)?;
                }
                self.number("BUILD_TUPLE", defaults.len());
            }
            1
        };
        if !keyword_defaults.is_empty() {
            for (_, value) in &keyword_defaults {
                match literal(value) {
                    Some(constant) => self.constant(constant),
                    None => self.expr(value)?,
                }
            }
            let names = keyword_defaults.iter().map(|(name, _)| json!(name)).collect();
            self.constant(Value::Array(names));
            self.number("BUILD_CONST_KEY_MAP", keyword_defaults.len());
            flags |= 2;
        }
        if !captures.is_empty() {
            for name in &captures {
                self.load_cell(name);
            }
            self.number("BUILD_TUPLE", captures.len());
            flags |= 8;
        }
        self.constant(json!(format!("<code object {code_name} at source>")));
        self.number("MAKE_FUNCTION", flags);
        for _ in 0..emitted_decorators {
            self.number("CALL", 0);
        }
        if bind {
            self.store_name(s.name.as_str());
        }
        Ok(())
    }
    fn class_def(&mut self, s: &ast::StmtClassDef) -> Result<()> {
        if self.function || !self.unit.is_module_body {
            return self.error(s, "nested or decorated source classes are unsupported");
        }
        if let Some(args) = &s.arguments {
            for kw in &args.keywords {
                if kw.arg.is_none() {
                    return self.error(s, "source class **kwargs are unsupported");
                }
                if kw.arg.as_deref() == Some("metaclass") {
                    let is_static_meta = matches!(
                        &kw.value,
                        ast::Expr::Name(_) | ast::Expr::Attribute(_)
                    );
                    if !is_static_meta {
                        return self.error(s, "source metaclass keywords are unsupported");
                    }
                }
            }
        }
        // Validate every statement in the class body before emitting prelude
        // work. Methods, `pass`, docstrings/`...`, and name-target `Assign` /
        // `AnnAssign` statements are supported; anything requiring a live
        // runtime class frame (loops, conditionals, nested classes) refuses.
        for stmt in &s.body {
            match stmt {
                ast::Stmt::FunctionDef(_) | ast::Stmt::Pass(_) => {}
                ast::Stmt::Expr(e)
                    if literal(&e.value).is_some()
                        || matches!(&*e.value, ast::Expr::EllipsisLiteral(_)) => {}
                ast::Stmt::Assign(a)
                    if a.targets.iter().all(|t| matches!(t, ast::Expr::Name(_))) => {}
                ast::Stmt::AnnAssign(a) if matches!(&*a.target, ast::Expr::Name(_)) => {}
                ast::Stmt::Delete(d)
                    if d.targets.iter().all(|t| matches!(t, ast::Expr::Name(_))) => {}
                _ => {
                    return self.error(
                        stmt,
                        "source class bodies support methods and constant attributes",
                    )
                }
            }
        }
        // Evaluate class decorators before the class body and its prelude,
        // matching CPython's evaluation order and `python_defaults.py`.
        let mut class_decorator_globals = Vec::new();
        if !s.decorator_list.is_empty() {
            for decorator in &s.decorator_list {
                let global = format!("$pyib$class_decorator${}", self.temp);
                self.temp += 1;
                self.expr(&decorator.expression)?;
                self.store_name(&global);
                class_decorator_globals.push(global);
            }
            if !self.unit.runtime_class_bindings.iter().any(|n| n == s.name.as_str()) {
                self.unit.runtime_class_bindings.push(s.name.to_string());
            }
        }
        let mut child = Self::new(
            self.source,
            &self.unit.module,
            s.name.as_str(),
            self.unit.is_package,
            false,
            Vec::new(),
            self.module_bound.clone(),
            self.star_exports.clone(),
            self.imported_modules.clone(),
        );
        child.mangle_class = Some(s.name.to_string());
        // Walk the class body in source order, hoisting computed class
        // attributes, custom method decorators, and method defaults into the
        // enclosing module body (matching `python_defaults.py`).
        let mut child_body: Vec<ClassBodyItem<'_>> = Vec::new();
        if let Some(args) = &s.arguments {
            for kw in &args.keywords {
                if kw.arg.as_deref() == Some("metaclass") {
                    let meta_name = match &kw.value {
                        ast::Expr::Name(n) => Some(n.id.as_str()),
                        ast::Expr::Attribute(a) => Some(a.attr.as_str()),
                        _ => None,
                    };
                    if let Some(m) = meta_name.filter(|m| *m != "ABCMeta") {
                        child_body.push(ClassBodyItem::LiteralAttr {
                            target: "$pyib$metaclass$".to_owned(),
                            value: Value::String(m.to_owned()),
                        });
                    }
                }
            }
        }
        let mut bound_methods: HashSet<String> = HashSet::new();
        let mut properties: HashSet<String> = HashSet::new();
        let class_names: HashSet<String> = s.body.iter().flat_map(|stmt| match stmt {
            ast::Stmt::FunctionDef(f) => vec![f.name.to_string()],
            ast::Stmt::Assign(a) => a.targets.iter().filter_map(|t| match t {
                ast::Expr::Name(n) => Some(n.id.to_string()),
                _ => None,
            }).collect(),
            ast::Stmt::AnnAssign(a) => match &*a.target {
                ast::Expr::Name(n) => vec![n.id.to_string()],
                _ => Vec::new(),
            },
            _ => Vec::new(),
        }).collect();
        let class_participates = !s.decorator_list.is_empty()
            || self.namedtuple_classes.contains(s.name.as_str())
            || self.dataclass_classes.contains(s.name.as_str())
            || s.body.iter().any(|stmt| match stmt {
                ast::Stmt::FunctionDef(f) => {
                    f.name.as_str().starts_with("$pyib$overload_stub$")
                        || f.parameters.kwonlyargs.iter().any(|p| p.default.is_some())
                        || f.decorator_list
                            .iter()
                            .any(|d| !is_structural_method_decorator(&d.expression))
                }
                _ => false,
            });
        let prev_subst = std::mem::take(&mut self.class_subst);
        for stmt in &s.body {
            match stmt {
                ast::Stmt::Pass(_) => {}
                ast::Stmt::Expr(_) => {}
                ast::Stmt::Delete(d) => {
                    for t in &d.targets {
                        if let ast::Expr::Name(n) = t {
                            self.class_subst.remove(n.id.as_str());
                            bound_methods.remove(n.id.as_str());
                            properties.remove(n.id.as_str());
                            child_body.retain(|item| match item {
                                ClassBodyItem::HoistedAttr { target, .. }
                                | ClassBodyItem::LiteralAttr { target, .. } => {
                                    target != n.id.as_str()
                                }
                                _ => true,
                            });
                        }
                    }
                }
                ast::Stmt::Assign(a) => {
                    let targets: Vec<&str> = a.targets.iter().filter_map(|t| match t {
                        ast::Expr::Name(n) => Some(n.id.as_str()),
                        _ => None,
                    }).collect();
                    let is_tuple_default = targets
                        .iter()
                        .any(|t| t.starts_with(super::ast_passes::NAMEDTUPLE_PREFIX));
                    let is_dc_factory = targets
                        .iter()
                        .any(|t| t.starts_with(super::dataclasses::FACTORY_PREFIX));
                    let is_hoisted_only = is_tuple_default || is_dc_factory;
                    let is_overload_binding = matches!(
                        &*a.value,
                        ast::Expr::Name(n) if n.id.as_str() == super::ast_passes::OVERLOAD_DUMMY
                    );
                    let simple_literal = (!is_hoisted_only)
                        .then(|| literal(&a.value))
                        .flatten()
                        .filter(|v| !v.is_array() && (!v.is_object() || crate::numeric::bigint_decimal(v).is_some()));
                    let is_auto = matches!(&*a.value, ast::Expr::Call(c)
                        if c.arguments.args.is_empty() && c.arguments.keywords.is_empty()
                        && (matches!(&*c.func, ast::Expr::Name(n) if n.id.as_str() == "auto")
                            || matches!(&*c.func, ast::Expr::Attribute(attr) if attr.attr.as_str() == "auto")));
                    let is_plain_name = !is_hoisted_only
                        && !is_overload_binding
                        && matches!(&*a.value, ast::Expr::Name(n) if !self.class_subst.contains_key(n.id.as_str()));
                    if targets.contains(&"__slots__") {
                        let parsed = match &*a.value {
                            ast::Expr::StringLiteral(s) => Some(vec![s.value.to_str().to_owned()]),
                            ast::Expr::Tuple(t) => t.elts.iter().map(|e| match e {
                                ast::Expr::StringLiteral(s) => Some(s.value.to_str().to_owned()),
                                _ => None,
                            }).collect(),
                            ast::Expr::List(l) => l.elts.iter().map(|e| match e {
                                ast::Expr::StringLiteral(s) => Some(s.value.to_str().to_owned()),
                                _ => None,
                            }).collect(),
                            _ => None,
                        };
                        if let Some(slot_list) = parsed {
                            child_body.push(ClassBodyItem::LiteralAttr {
                                target: "$pyib$slots$".to_owned(),
                                value: Value::String(slot_list.join("\n")),
                            });
                        }
                    }
                    if let Some(lit) = simple_literal {
                        for t in &targets {
                            bound_methods.remove(*t);
                            properties.remove(*t);
                            self.class_subst.insert((*t).to_owned(), ClassAttrBinding::Literal(lit.clone()));
                        }
                        child_body.push(ClassBodyItem::Stmt(stmt));
                    } else if is_auto || is_plain_name {
                        for t in &targets {
                            bound_methods.remove(*t);
                            properties.remove(*t);
                        }
                        child_body.push(ClassBodyItem::Stmt(stmt));
                    } else {
                        let global = if is_dc_factory && targets.len() == 1 {
                            targets[0].to_owned()
                        } else {
                            let prefix = if is_overload_binding {
                                "$pyib$overload_binding$"
                            } else {
                                "$pyib$class_value$"
                            };
                            let g = format!("{prefix}{}", self.temp);
                            self.temp += 1;
                            g
                        };
                        self.expr(&a.value)?;
                        self.store_name(&global);
                        for t in targets {
                            bound_methods.remove(t);
                            properties.remove(t);
                            self.class_subst.insert(t.to_owned(), ClassAttrBinding::Global(global.clone()));
                            if !is_hoisted_only {
                                child_body.push(ClassBodyItem::HoistedAttr {
                                    target: t.to_owned(),
                                    global: global.clone(),
                                });
                            }
                        }
                    }
                }
                ast::Stmt::AnnAssign(a) => {
                    let ast::Expr::Name(target) = &*a.target else { continue };
                    let Some(val) = &a.value else { continue };
                    let simple_literal = literal(val)
                        .filter(|v| !v.is_array() && (!v.is_object() || crate::numeric::bigint_decimal(v).is_some()));
                    if let Some(lit) = simple_literal {
                        bound_methods.remove(target.id.as_str());
                        self.class_subst.insert(target.id.to_string(), ClassAttrBinding::Literal(lit.clone()));
                        child_body.push(ClassBodyItem::LiteralAttr {
                            target: target.id.to_string(),
                            value: lit,
                        });
                    } else {
                        let global = format!("$pyib$class_value${}", self.temp);
                        self.temp += 1;
                        self.expr(val)?;
                        self.store_name(&global);
                        bound_methods.remove(target.id.as_str());
                        self.class_subst.insert(target.id.to_string(), ClassAttrBinding::Global(global.clone()));
                        child_body.push(ClassBodyItem::HoistedAttr {
                            target: target.id.to_string(),
                            global,
                        });
                    }
                }
                ast::Stmt::FunctionDef(method) => {
                    // Match `python_descriptors.py`: `@name.setter` / `@name.deleter`
                    // on a previously declared `@property` renames to `$pyib$set$name`
                    // / `$pyib$del$name` with no decorator so `collect_classes` binds it.
                    let is_prop = method
                        .decorator_list
                        .iter()
                        .any(|d| matches!(&d.expression, ast::Expr::Name(n) if n.id.as_str() == "property"));
                    if is_prop {
                        properties.insert(method.name.to_string());
                    }
                    let prop_accessor = if method.decorator_list.len() == 1 {
                        match &method.decorator_list[0].expression {
                            ast::Expr::Attribute(a)
                                if matches!(a.attr.as_str(), "setter" | "deleter")
                                    && matches!(&*a.value, ast::Expr::Name(n) if n.id.as_str() == method.name.as_str())
                                    && properties.contains(method.name.as_str()) =>
                            {
                                let op = if a.attr.as_str() == "setter" { "set" } else { "del" };
                                Some(format!("$pyib${op}${}", method.name))
                            }
                            _ => None,
                        }
                    } else {
                        None
                    };
                    if let Some(renamed) = prop_accessor {
                        child_body.push(ClassBodyItem::PropertyAccessor {
                            method,
                            renamed,
                        });
                        continue;
                    }
                    if !is_prop {
                        properties.remove(method.name.as_str());
                    }
                    let custom_decs: Vec<&ast::Decorator> = method
                        .decorator_list
                        .iter()
                        .filter(|d| !is_structural_method_decorator(&d.expression))
                        .collect();
                    let mut dec_globals = Vec::new();
                    if !custom_decs.is_empty() {
                        let outer_structural: Vec<_> = method
                            .decorator_list
                            .iter()
                            .filter(|d| is_structural_method_decorator(&d.expression))
                            .collect();
                        let allowed_structural = outer_structural.is_empty()
                            || (outer_structural.len() == 1
                                && std::ptr::eq(outer_structural[0], &method.decorator_list[0])
                                && matches!(&outer_structural[0].expression,
                                    ast::Expr::Name(n) if matches!(n.id.as_str(), "staticmethod" | "classmethod")));
                        if method.name.as_str().starts_with("__") || !allowed_structural {
                            self.class_subst = prev_subst;
                            return self.error(custom_decs[0], "this source function decorator is unsupported");
                        }
                        for dec in &custom_decs {
                            let global = format!("$pyib$decorator${}", self.temp);
                            self.temp += 1;
                            self.expr(&dec.expression)?;
                            self.store_name(&global);
                            dec_globals.push(global);
                        }
                    }
                    let hoist_defaults = class_participates;
                    if hoist_defaults
                        && method
                            .parameters
                            .iter_non_variadic_params()
                            .any(|p| p.default.is_some())
                    {
                        let mut mapping = HashMap::new();
                        for p in method
                            .parameters
                            .posonlyargs
                            .iter()
                            .chain(&method.parameters.args)
                            .chain(&method.parameters.kwonlyargs)
                        {
                            let Some(default) = &p.default else { continue };
                            let mut reads = NameReads::default();
                            reads.visit_expr(default);
                            if reads
                                .names
                                .iter()
                                .any(|name| class_names.contains(name) && !self.class_subst.contains_key(name))
                            {
                                self.class_subst = prev_subst;
                                return self.error(
                                    &**default,
                                    "a method default reading the class namespace is unsupported",
                                );
                            }
                            let global = format!("$pyib$method_default${}", self.temp);
                            self.temp += 1;
                            self.expr(default)?;
                            self.store_name(&global);
                            mapping.insert(mangle_ident(Some(s.name.as_str()), p.parameter.name.as_str()), global);
                        }
                        child.method_defaults.insert(method.name.to_string(), mapping);
                    }
                    if !dec_globals.is_empty() {
                        for g in &dec_globals {
                            self.load_name(g);
                        }
                        let raw_name = format!("$pyib$raw_method${}.{}", s.name, method.name);
                        self.emit("LOAD_NAME", Some(0), json!(raw_name.as_str()), &raw_name);
                        for _ in &dec_globals {
                            self.number("CALL", 0);
                        }
                        let method_global = format!("$pyib$method${}", self.temp);
                        self.temp += 1;
                        self.store_name(&method_global);
                        child.method_decorators.insert(method.name.to_string(), method_global);
                    }
                    bound_methods.insert(method.name.to_string());
                    self.class_subst.remove(method.name.as_str());
                    child_body.push(ClassBodyItem::Stmt(stmt));
                }
                _ => unreachable!("checked above"),
            }
        }
        self.class_subst = prev_subst;
        child.unit.doc = body_docstring(&s.body);
        child.constant(json!(s.name.as_str()));
        child.store_name("__qualname__");
        for item in child_body {
            match item {
                ClassBodyItem::Stmt(stmt) => child.stmt(stmt)?,
                ClassBodyItem::HoistedAttr { target, global } => {
                    child.load_name(&global);
                    child.store_name(&target);
                }
                ClassBodyItem::LiteralAttr { target, value } => {
                    child.constant(value);
                    child.store_name(&target);
                }
                ClassBodyItem::PropertyAccessor { method, renamed } => {
                    let mut cloned = method.clone();
                    cloned.name = ast::Identifier::new(renamed, method.name.range());
                    cloned.decorator_list.clear();
                    child.emit_function(&cloned, true)?;
                }
            }
        }
        child.emit("RETURN_CONST", None, Value::Null, "");
        self.children.push(child.unit);
        self.children.extend(child.children);
        for dec_global in &class_decorator_globals {
            self.load_name(dec_global);
        }
        self.op("PUSH_NULL");
        self.op("LOAD_BUILD_CLASS");
        self.constant(json!(format!("<code object {} at source>", s.name)));
        self.number("MAKE_FUNCTION", 0);
        self.constant(json!(s.name.as_str()));
        let mut count = 2;
        if let Some(args) = &s.arguments {
            for base in &args.args {
                self.expr(base)?;
                count += 1;
            }
            if !args.keywords.is_empty() {
                let mut kw_names = Vec::with_capacity(args.keywords.len());
                for kw in &args.keywords {
                    self.expr(&kw.value)?;
                    count += 1;
                    kw_names.push(json!(kw.arg.as_ref().unwrap().as_str()));
                }
                self.emit("KW_NAMES", None, Value::Array(kw_names), "");
            }
        }
        self.number("CALL", count);
        for _ in &class_decorator_globals {
            self.number("CALL", 0);
        }
        self.store_name(s.name.as_str());
        Ok(())
    }
    fn compare(&mut self, op: &ast::CmpOp) {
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
        if items.len() <= 64 && !items.iter().any(|e| matches!(e, ast::Expr::Starred(_))) {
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
                if let ast::Expr::Starred(s) = item {
                    self.extend_starred(&s.value, "LIST_APPEND")?;
                } else {
                    self.expr(item)?;
                    self.number("LIST_APPEND", 1);
                }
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

    fn extend_starred(&mut self, iterable: &ast::Expr, append: &str) -> Result<()> {
        // The shared bulk-extension instructions assume sequence storage.
        // A starred display/call accepts any supported iterable instead.
        self.expr(iterable)?;
        self.append_iterated(append);
        Ok(())
    }

    fn append_iterated(&mut self, append: &str) {
        self.op("GET_ITER");
        let head = self.unit.instructions.len();
        let done = self.jump("FOR_ITER");
        self.number(append, 2);
        self.back(head);
        self.patch(done);
        self.op("END_FOR");
    }

    fn comprehension(
        &mut self,
        generators: &[ast::Comprehension],
        element: &ast::Expr,
        key: Option<&ast::Expr>,
        kind: &str,
    ) -> Result<()> {
        if generators.iter().any(|g| g.is_async) {
            return self.error(
                element,
                "source asynchronous comprehensions are unsupported",
            );
        }
        self.number(
            match kind {
                "dict" => "BUILD_MAP",
                "set" => "BUILD_SET",
                _ => "BUILD_LIST",
            },
            0,
        );
        // Python evaluates the outermost iterable in the enclosing scope.
        self.expr(&generators[0].iter)?;
        self.op("GET_ITER");
        let mut names = Vec::new();
        for generator in generators {
            comprehension_names(&generator.target, &mut names);
        }
        let mut scope = HashMap::new();
        for name in names {
            if !scope.contains_key(&name) {
                scope.insert(name, self.temporary());
            }
        }
        self.scopes.push(scope);
        self.comprehension_loop(generators, 0, element, key, kind)?;
        self.scopes.pop();
        Ok(())
    }

    fn comprehension_loop(
        &mut self,
        generators: &[ast::Comprehension],
        index: usize,
        element: &ast::Expr,
        key: Option<&ast::Expr>,
        kind: &str,
    ) -> Result<()> {
        let generator = &generators[index];
        if index > 0 {
            self.expr(&generator.iter)?;
            self.op("GET_ITER");
        }
        let head = self.unit.instructions.len();
        let done = self.jump("FOR_ITER");
        self.store(&generator.target)?;
        for condition in &generator.ifs {
            self.expr(condition)?;
            self.emit("POP_JUMP_IF_FALSE", None, json!(head), "");
        }
        if index + 1 < generators.len() {
            self.comprehension_loop(generators, index + 1, element, key, kind)?;
        } else {
            if let Some(key) = key {
                self.expr(key)?;
            }
            self.expr(element)?;
            if kind == "generator" {
                self.number("YIELD_VALUE", 1);
                self.number("RESUME", 1);
                self.op("POP_TOP");
            } else {
                self.number(
                    match kind {
                        "dict" => "MAP_ADD",
                        "set" => "SET_ADD",
                        _ => "LIST_APPEND",
                    },
                    generators.len() + 1,
                );
            }
        }
        self.back(head);
        self.patch(done);
        self.op("END_FOR");
        Ok(())
    }

    fn generator_expression(&mut self, s: &ast::ExprGenerator) -> Result<()> {
        if s.generators.iter().any(|g| g.is_async) {
            return self.error(
                s,
                "source asynchronous generator expressions are unsupported",
            );
        }
        let name = format!("<genexpr{}>", self.temp);
        self.temp += 1;
        let scope = self.unit.name.split_once(':').unwrap().1;
        let qual = if scope == "<module>" {
            name.clone()
        } else if self.function {
            format!("{scope}.<locals>.{name}")
        } else {
            format!("{scope}.{name}")
        };
        let mut child = Self::new(
            self.source,
            &self.unit.module,
            &qual,
            self.unit.is_package,
            true,
            vec![".0".to_owned()],
            self.module_bound.clone(),
            self.star_exports.clone(),
            self.imported_modules.clone(),
        );
        for generator in &s.generators {
            child.bind_target(&generator.target);
        }
        let mut lexical = LexicalFacts::default();
        for (index, generator) in s.generators.iter().enumerate() {
            lexical.visit_expr(&generator.target);
            if index > 0 {
                lexical.visit_expr(&generator.iter);
            }
            for condition in &generator.ifs {
                lexical.visit_expr(condition);
            }
        }
        lexical.visit_expr(&s.elt);
        let mut captures = Vec::new();
        for name in lexical.free() {
            if self.scoped_name(&name) != name {
                return self.error(
                    s,
                    "source generator expressions capturing comprehension targets are unsupported",
                );
            }
            if self.function
                && (self.unit.varnames.contains(&name)
                    || self.unit.freevars.contains(&name)
                    || self.capture_params.contains_key(&name))
            {
                captures.push(name);
            }
        }
        captures.sort();
        // Pass the cells, not their present contents: later writes and writes
        // made after suspension must be visible to this generator.
        for (index, name) in captures.iter().enumerate() {
            let param = format!(".capture{index}");
            child.unit.varnames.insert(index + 1, param.clone());
            child.capture_params.insert(name.clone(), param);
        }
        child.unit.arg_count = 1 + captures.len();
        child.unit.positional_count = child.unit.arg_count;
        child.comprehension_scope = true;
        child.cells = lexical
            .captured
            .intersection(&lexical.bound)
            .cloned()
            .collect();
        child.unit.is_generator = true;
        child.op("RETURN_GENERATOR");
        child.op("POP_TOP");
        child.number("RESUME", 0);
        let mut cells: Vec<_> = child.cells.iter().cloned().collect();
        cells.sort();
        for name in cells {
            child.emit("MAKE_CELL", None, json!(name), &name);
        }
        let start = child.unit.instructions.len();
        child.load_name(".0");
        child.op("GET_ITER");
        child.comprehension_loop(&s.generators, 0, &s.elt, None, "generator")?;
        child.emit("RETURN_CONST", None, Value::Null, "");
        let end = child.unit.instructions.len();
        child.emit(
            "CALL_INTRINSIC_1",
            None,
            Value::Null,
            "INTRINSIC_STOPITERATION_ERROR",
        );
        child.number("RERAISE", 1);
        child.unit.exception_table.push(ExceptionEntry {
            start,
            end,
            target: end,
            depth: 0,
            lasti: true,
        });
        let qualified = child.unit.name.clone();
        self.children.push(child.unit);
        self.children.extend(child.children);
        self.expr(&s.generators[0].iter)?;
        self.op("GET_ITER");
        for name in &captures {
            self.load_cell(name);
        }
        // This normalized source operation builds the existing MakeGenerator
        // IR directly. Hidden cell arguments become ordinary heap-frame slots;
        // no ambient current-closure state can change them before first resume.
        self.emit(
            "SOURCE_MAKE_GENERATOR",
            Some((captures.len() + 1) as i64),
            json!(qualified),
            "",
        );
        Ok(())
    }

    fn fstring_elements(&mut self, elements: &ast::InterpolatedStringElements) -> Result<usize> {
        let mut count = 0;
        for element in elements {
            match element {
                ast::InterpolatedStringElement::Literal(literal) => {
                    if !literal.value.is_empty() {
                        self.constant(json!(literal.value.as_ref()));
                        count += 1;
                    }
                }
                ast::InterpolatedStringElement::Interpolation(value) => {
                    if let Some(text) = &value.debug_text {
                        self.constant(json!(text.as_str()));
                        count += 1;
                    }
                    self.expr(&value.expression)?;
                    let mut flags = match value.conversion {
                        ast::ConversionFlag::None
                            if value.debug_text.is_some() && value.format_spec.is_none() =>
                        {
                            2
                        }
                        ast::ConversionFlag::None => 0,
                        ast::ConversionFlag::Str => 1,
                        ast::ConversionFlag::Repr => 2,
                        ast::ConversionFlag::Ascii => {
                            return self.error(value, "f-string !a conversion is not supported")
                        }
                    };
                    if let Some(spec) = &value.format_spec {
                        // Keep literal specs constant for the shared formatter's
                        // validation; computed specs still receive a named refusal.
                        if spec
                            .elements
                            .iter()
                            .all(|e| matches!(e, ast::InterpolatedStringElement::Literal(_)))
                        {
                            let mut text = String::new();
                            for element in &spec.elements {
                                if let ast::InterpolatedStringElement::Literal(value) = element {
                                    text.push_str(&value.value);
                                }
                            }
                            self.constant(json!(text));
                        } else {
                            return self
                                .error(value, "computed f-string format spec is not supported");
                        }
                        flags |= 4;
                    }
                    self.number("FORMAT_VALUE", flags);
                    count += 1;
                }
            }
        }
        Ok(count)
    }

    fn lambda_expression(&mut self, s: &ast::ExprLambda) -> Result<()> {
        let parameters = s.parameters.clone().unwrap_or_default();
        // Function values currently identify a unit rather than owning an
        // independent defaults table. Dynamic defaults would make two lambdas
        // from the same expression overwrite each other's captured values.
        if parameters.iter_non_variadic_params().any(|p| {
            p.default.as_ref().is_some_and(|d| {
                literal(d).is_none_or(|value| value.is_array()
                    || (value.is_object() && crate::numeric::bigint_decimal(&value).is_none()))
            })
        }) {
            return self.error(s, "source lambdas require scalar constant defaults");
        }
        let mut facts = FunctionFacts::default();
        facts.visit_expr(&s.body);
        if facts.generator {
            return self.error(s, "source generator lambdas are unsupported");
        }
        let name = format!("<lambda{}>", self.temp);
        self.temp += 1;
        let function = ast::StmtFunctionDef {
            node_index: ast::AtomicNodeIndex::NONE,
            range: s.range,
            is_async: false,
            decorator_list: Default::default(),
            name: ast::Identifier::new(name, s.range),
            type_params: None,
            parameters,
            returns: None,
            body: vec![ast::Stmt::Return(ast::StmtReturn {
                node_index: ast::AtomicNodeIndex::NONE,
                range: s.range,
                value: Some(s.body.clone()),
            })]
            .into_iter()
            .collect(),
        };
        self.emit_function(&function, false)
    }

    /// Wrap an unbound builtin used as a value (`sorted(xs, key=len)`,
    /// `_iter = iter`) in a 1-arg lambda, matching `WrapBuiltinValues` in
    /// `src/python_bridge/mod.rs`.
    fn emit_builtin_wrapper(&mut self, name: &str, range: ruff_text_size::TextRange) -> Result<()> {
        let code_name = format!("<lambda{}>", self.temp);
        self.temp += 1;
        let scope = self.unit.name.split_once(':').map_or("<module>", |(_, s)| s);
        let qual = if scope == "<module>" {
            code_name.clone()
        } else if self.function {
            format!("{scope}.<locals>.{code_name}")
        } else {
            format!("{scope}.{code_name}")
        };
        let mut child = Self::new(
            self.source,
            &self.unit.module,
            &qual,
            self.unit.is_package,
            true,
            vec!["_pyib_value".to_owned()],
            self.module_bound.clone(),
            self.star_exports.clone(),
            self.imported_modules.clone(),
        );
        if name == "iter" {
            let param = ast::Expr::Name(ast::ExprName {
                node_index: Default::default(),
                range,
                id: ast::name::Name::new("_pyib_value"),
                ctx: ast::ExprContext::Load,
            });
            let item = ast::Expr::Name(ast::ExprName {
                node_index: Default::default(),
                range,
                id: ast::name::Name::new("__pyib_iter_item"),
                ctx: ast::ExprContext::Load,
            });
            let target = ast::Expr::Name(ast::ExprName {
                node_index: Default::default(),
                range,
                id: ast::name::Name::new("__pyib_iter_item"),
                ctx: ast::ExprContext::Store,
            });
            let generator = ast::ExprGenerator {
                node_index: Default::default(),
                range,
                elt: Box::new(item),
                generators: vec![ast::Comprehension {
                    range,
                    node_index: Default::default(),
                    target,
                    iter: param,
                    ifs: Vec::new(),
                    is_async: false,
                }],
                parenthesized: true,
            };
            child.generator_expression(&generator)?;
        } else {
            child.op("PUSH_NULL");
            child.load_name(name);
            child.load_name("_pyib_value");
            child.number("CALL", 1);
        }
        child.op("RETURN_VALUE");
        self.children.push(child.unit);
        self.children.extend(child.children);
        self.constant(json!(format!("<code object {code_name} at source>")));
        self.number("MAKE_FUNCTION", 0);
        Ok(())
    }

    /// Lower `key=obj.method` (where `obj` is a local or global name, not a
    /// module or builtin type) to a 1-arg lambda `lambda _pyib_key: obj.method(_pyib_key)`,
    /// matching `BoundMethodKeys` in `src/python_bridge/mod.rs`.
    fn emit_bound_method_key(&mut self, receiver: &str, attr: &str) -> Result<()> {
        let code_name = format!("<lambda{}>", self.temp);
        self.temp += 1;
        let scope = self.unit.name.split_once(':').map_or("<module>", |(_, s)| s);
        let qual = if scope == "<module>" {
            code_name.clone()
        } else if self.function {
            format!("{scope}.<locals>.{code_name}")
        } else {
            format!("{scope}.{code_name}")
        };
        let mut child = Self::new(
            self.source,
            &self.unit.module,
            &qual,
            self.unit.is_package,
            true,
            vec!["_pyib_key".to_owned()],
            self.module_bound.clone(),
            self.star_exports.clone(),
            self.imported_modules.clone(),
        );
        let capture = self.cells.contains(receiver)
            || self.unit.freevars.iter().any(|v| v == receiver);
        if capture {
            child.unit.freevars.push(receiver.to_owned());
            child.number("COPY_FREE_VARS", 1);
            child.emit("LOAD_DEREF", None, json!(receiver), "");
        } else {
            child.load_name(receiver);
        }
        child.emit("LOAD_METHOD", Some(1), json!(attr), "");
        child.load_name("_pyib_key");
        child.number("CALL", 1);
        child.op("RETURN_VALUE");
        self.children.push(child.unit);
        self.children.extend(child.children);
        let flags = if capture {
            self.load_cell(receiver);
            self.number("BUILD_TUPLE", 1);
            8
        } else {
            0
        };
        self.constant(json!(format!("<code object {code_name} at source>")));
        self.number("MAKE_FUNCTION", flags);
        Ok(())
    }

    fn expr(&mut self, expr: &ast::Expr) -> Result<()> {
        if let Some(v) = literal(expr) {
            self.constant(v);
            return Ok(());
        }
        match expr {
            ast::Expr::Lambda(s) => self.lambda_expression(s)?,
            ast::Expr::Generator(s) => self.generator_expression(s)?,
            ast::Expr::Await(s) => {
                if !self.unit.is_generator {
                    return self.error(s, "await outside an async function");
                }
                self.expr(&s.value)?;
                self.number("GET_AWAITABLE", 0);
                self.constant(Value::Null);
                let head = self.unit.instructions.len();
                let done = self.jump("SEND");
                self.number("YIELD_VALUE", 2);
                self.number("RESUME", 2);
                self.back(head);
                self.patch(done);
                self.op("END_SEND");
            }
            ast::Expr::YieldFrom(s) => {
                if !self.unit.is_generator {
                    return self.error(s, "yield from outside a generator function");
                }
                self.expr(&s.value)?;
                self.op("GET_YIELD_FROM_ITER");
                self.constant(Value::Null);
                let head = self.unit.instructions.len();
                let done = self.jump("SEND");
                self.number("YIELD_VALUE", 2);
                self.number("RESUME", 2);
                self.back(head);
                self.patch(done);
                self.op("END_SEND");
            }
            ast::Expr::Yield(s) => {
                if !self.unit.is_generator {
                    return self.error(s, "yield outside a generator function");
                }
                if let Some(value) = &s.value {
                    self.expr(value)?;
                } else {
                    self.constant(Value::Null);
                }
                self.number("YIELD_VALUE", 1);
                self.number("RESUME", 1);
            }
            ast::Expr::ListComp(s) => self.comprehension(&s.generators, &s.elt, None, "list")?,
            ast::Expr::SetComp(s) => self.comprehension(&s.generators, &s.elt, None, "set")?,
            ast::Expr::DictComp(s) => {
                let Some(key) = &s.key else {
                    return self.error(s, "source dictionary unpacking is unsupported");
                };
                self.comprehension(&s.generators, &s.value, Some(key), "dict")?;
            }
            ast::Expr::FString(s) => {
                let mut count = 0;
                for part in s.value.iter() {
                    match part {
                        ast::FStringPart::Literal(value) => {
                            if !value.value.is_empty() {
                                self.constant(json!(value.value.as_ref()));
                                count += 1;
                            }
                        }
                        ast::FStringPart::FString(value) => {
                            count += self.fstring_elements(&value.elements)?;
                        }
                    }
                }
                // A single interpolation is already the f-string's result.
                // Concatenating it would convert __format__'s result again,
                // stripping the identity of a str subclass. Empty adjacent
                // literals do not introduce a concatenation in CPython either.
                if count != 1 {
                    self.number("BUILD_STRING", count);
                }
            }
            ast::Expr::Named(s) => {
                if self.comprehension_scope || !self.scopes.is_empty() {
                    return self.error(
                        s,
                        "source assignment expressions inside comprehensions are unsupported",
                    );
                }
                self.expr(&s.value)?;
                self.number("COPY", 1);
                self.store(&s.target)?;
            }
            ast::Expr::Name(n) => {
                // A builtin used as a value (`sorted(xs, key=len)`, `_iter = iter`):
                // synthesize a 1-arg wrapper lambda, matching `WrapBuiltinValues`.
                let name = n.id.as_str();
                let bound = self.module_bound.contains(name)
                    || self.cells.contains(name)
                    || self.unit.freevars.iter().any(|v| v == name)
                    || (self.function && self.unit.varnames.iter().any(|v| v == name));
                if !bound && BUILTIN_VALUES.contains(&name) {
                    return self.emit_builtin_wrapper(name, n.range());
                }
                self.load_name(name)
            }
            ast::Expr::Attribute(a) => {
                self.expr(&a.value)?;
                let attr_name = self.mangle(a.attr.as_str());
                self.emit("LOAD_ATTR", Some(0), json!(attr_name), "");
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
                if !s.elts.iter().any(|e| matches!(e, ast::Expr::Starred(_))) {
                    for item in &s.elts {
                        self.expr(item)?;
                    }
                    self.number("BUILD_SET", s.elts.len());
                    return Ok(());
                }
                self.number("BUILD_SET", 0);
                for item in &s.elts {
                    if let ast::Expr::Starred(s) = item {
                        self.extend_starred(&s.value, "SET_ADD")?;
                    } else {
                        self.expr(item)?;
                        self.number("SET_ADD", 1);
                    }
                }
            }
            ast::Expr::Dict(s) => {
                if !s.items.iter().any(|item| item.key.is_none()) {
                    for pair in &s.items {
                        let Some(k) = &pair.key else { unreachable!() };
                        self.expr(k)?;
                        self.expr(&pair.value)?;
                    }
                    self.number("BUILD_MAP", s.items.len());
                } else {
                    self.number("BUILD_MAP", 0);
                    for pair in &s.items {
                        if let Some(k) = &pair.key {
                            self.expr(k)?;
                            self.expr(&pair.value)?;
                            self.number("MAP_ADD", 1);
                        } else {
                            self.expr(&pair.value)?;
                            self.number("DICT_UPDATE", 1);
                        }
                    }
                }
            }
            ast::Expr::Call(s) => {
                // `iter(x)` as `(v for v in x)`, the bytecode bridge's
                // rewrite too: a generator is pyib's iterator.
                if let ast::Expr::Name(callee) = &*s.func {
                    let name = callee.id.as_str();
                    let local = self.cells.contains(name)
                        || self.unit.freevars.iter().any(|v| v == name)
                        || (self.function && self.unit.varnames.iter().any(|v| v == name));
                    if name == "enumerate"
                        && !local
                        && !self.module_bound.contains(name)
                        && !s.arguments.args.is_empty()
                        && !matches!(s.arguments.args[0], ast::Expr::Starred(_))
                    {
                        let start = if s.arguments.args.len() == 2 && s.arguments.keywords.is_empty() {
                            Some(&s.arguments.args[1])
                        } else if s.arguments.args.len() == 1
                            && s.arguments.keywords.len() == 1
                            && s.arguments.keywords[0]
                                .arg
                                .as_ref()
                                .is_some_and(|a| a.as_str() == "start")
                        {
                            Some(&s.arguments.keywords[0].value)
                        } else {
                            None
                        };
                        let simple = start.is_some_and(|expr| {
                            matches!(expr, ast::Expr::Name(_))
                                || literal(expr).is_some()
                                || matches!(expr, ast::Expr::UnaryOp(u) if literal(&u.operand).is_some())
                        });
                        if let Some(start_expr) = start.filter(|_| simple) {
                            let range = s.range();
                            let make_name = |id: &str, ctx: ast::ExprContext| {
                                ast::Expr::Name(ast::ExprName {
                                    node_index: Default::default(),
                                    range,
                                    id: ast::name::Name::new(id),
                                    ctx,
                                })
                            };
                            let inner = ast::Expr::Call(ast::ExprCall {
                                node_index: Default::default(),
                                range_start: range.start(),
                                func: Box::new(make_name("enumerate", ast::ExprContext::Load)),
                                arguments: ast::Arguments {
                                    node_index: Default::default(),
                                    range,
                                    args: Box::new([s.arguments.args[0].clone()]),
                                    keywords: Default::default(),
                                },
                            });
                            let elt = ast::Expr::Tuple(ast::ExprTuple {
                                node_index: Default::default(),
                                range,
                                elts: vec![
                                    ast::Expr::BinOp(ast::ExprBinOp {
                                        node_index: Default::default(),
                                        range,
                                        left: Box::new(make_name("_pyib_index", ast::ExprContext::Load)),
                                        op: ast::Operator::Add,
                                        right: Box::new(start_expr.clone()),
                                    }),
                                    make_name("_pyib_item", ast::ExprContext::Load),
                                ],
                                ctx: ast::ExprContext::Load,
                                parenthesized: true,
                            });
                            let target = ast::Expr::Tuple(ast::ExprTuple {
                                node_index: Default::default(),
                                range,
                                elts: vec![
                                    make_name("_pyib_index", ast::ExprContext::Store),
                                    make_name("_pyib_item", ast::ExprContext::Store),
                                ],
                                ctx: ast::ExprContext::Store,
                                parenthesized: true,
                            });
                            let generator = ast::ExprGenerator {
                                node_index: Default::default(),
                                range,
                                elt: Box::new(elt),
                                generators: vec![ast::Comprehension {
                                    range,
                                    node_index: Default::default(),
                                    target,
                                    iter: inner,
                                    ifs: Vec::new(),
                                    is_async: false,
                                }],
                                parenthesized: true,
                            };
                            return self.generator_expression(&generator);
                        }
                    }
                    if name == "print"
                        && !local
                        && !self.module_bound.contains("print")
                        && !self.module_bound.contains("str")
                        && !self.module_bound.contains("map")
                        && s.arguments.args.len() == 1
                        && s.arguments.keywords.iter().all(|k| {
                            k.arg.as_ref().is_some_and(|a| matches!(a.as_str(), "sep" | "end"))
                        })
                    {
                        if let ast::Expr::Starred(starred_arg) = &s.arguments.args[0] {
                            let sep_kw = s.arguments.keywords.iter().find(|k| {
                                k.arg.as_ref().is_some_and(|a| a.as_str() == "sep")
                            });
                            let sep_value = match sep_kw {
                                None => Some(" ".to_owned()),
                                Some(k) => literal(&k.value).and_then(|v| v.as_str().map(str::to_owned)),
                            };
                            if let Some(sep_str) = sep_value {
                                let range = s.range();
                                let sep_expr = ast::Expr::StringLiteral(ast::ExprStringLiteral {
                                    node_index: Default::default(),
                                    range,
                                    value: ast::StringLiteralValue::single(ast::StringLiteral {
                                        node_index: Default::default(),
                                        range,
                                        value: sep_str.into_boxed_str(),
                                        flags: ast::StringLiteralFlags::empty(),
                                    }),
                                });
                                let make_name = |id: &str| {
                                    ast::Expr::Name(ast::ExprName {
                                        node_index: Default::default(),
                                        range,
                                        id: ast::name::Name::new(id),
                                        ctx: ast::ExprContext::Load,
                                    })
                                };
                                let mapped = ast::Expr::Call(ast::ExprCall {
                                    node_index: Default::default(),
                                    range_start: range.start(),
                                    func: Box::new(make_name("map")),
                                    arguments: ast::Arguments {
                                        node_index: Default::default(),
                                        range,
                                        args: Box::new([
                                            make_name("str"),
                                            (*starred_arg.value).clone(),
                                        ]),
                                        keywords: Default::default(),
                                    },
                                });
                                let joined = ast::Expr::Call(ast::ExprCall {
                                    node_index: Default::default(),
                                    range_start: range.start(),
                                    func: Box::new(ast::Expr::Attribute(ast::ExprAttribute {
                                        node_index: Default::default(),
                                        range,
                                        value: Box::new(sep_expr),
                                        attr: ast::Identifier::new("join", range),
                                        ctx: ast::ExprContext::Load,
                                    })),
                                    arguments: ast::Arguments {
                                        node_index: Default::default(),
                                        range,
                                        args: Box::new([mapped]),
                                        keywords: Default::default(),
                                    },
                                });
                                let end_kws: Vec<_> = s
                                    .arguments
                                    .keywords
                                    .iter()
                                    .filter(|k| k.arg.as_ref().is_some_and(|a| a.as_str() == "end"))
                                    .cloned()
                                    .collect();
                                let rewritten = ast::Expr::Call(ast::ExprCall {
                                    node_index: Default::default(),
                                    range_start: range.start(),
                                    func: Box::new(make_name("print")),
                                    arguments: ast::Arguments {
                                        node_index: Default::default(),
                                        range,
                                        args: Box::new([joined]),
                                        keywords: end_kws.into(),
                                    },
                                });
                                return self.expr(&rewritten);
                            }
                        }
                    }
                    if name == "iter"
                        && !local
                        && s.arguments.args.len() == 1
                        && s.arguments.keywords.is_empty()
                        && !matches!(s.arguments.args[0], ast::Expr::Starred(_))
                    {
                        let item = ast::Expr::Name(ast::ExprName {
                            node_index: Default::default(),
                            range: s.range(),
                            id: ast::name::Name::new("__pyib_iter_item"),
                            ctx: ast::ExprContext::Load,
                        });
                        let target = ast::Expr::Name(ast::ExprName {
                            node_index: Default::default(),
                            range: s.range(),
                            id: ast::name::Name::new("__pyib_iter_item"),
                            ctx: ast::ExprContext::Store,
                        });
                        let generator = ast::ExprGenerator {
                            node_index: Default::default(),
                            range: s.range(),
                            elt: Box::new(item),
                            generators: vec![ast::Comprehension {
                                range: s.range(),
                                node_index: Default::default(),
                                target,
                                iter: s.arguments.args[0].clone(),
                                ifs: Vec::new(),
                                is_async: false,
                            }],
                            parenthesized: true,
                        };
                        return self.generator_expression(&generator);
                    }
                }
                match &*s.func {
                    ast::Expr::Attribute(a) => {
                        let super_call = matches!(&*a.value, ast::Expr::Call(call)
                            if matches!(&*call.func, ast::Expr::Name(n) if n.id.as_str() == "super")
                            && call.arguments.args.is_empty() && call.arguments.keywords.is_empty());
                        if super_call
                            && self.function
                            && !self.unit.varnames.iter().any(|n| n == "super")
                        {
                            // Use the same explicit receiver shape as CPython's
                            // zero-argument super(), resolved by the shared MRO.
                            self.load_name("super");
                            self.emit("LOAD_DEREF", None, json!("__class__"), "");
                            let receiver =
                                self.unit.varnames.first().cloned().ok_or_else(|| {
                                    self.source.diagnose(
                                        Span::new(
                                            s.range().start().to_usize(),
                                            s.range().end().to_usize(),
                                        ),
                                        "super() requires a receiver",
                                    )
                                })?;
                            self.load_name(&receiver);
                            self.emit("LOAD_SUPER_ATTR", Some(1), json!(a.attr.as_str()), "");
                        } else {
                            self.expr(&a.value)?;
                            let attr_name = self.mangle(a.attr.as_str());
                            self.emit("LOAD_METHOD", Some(1), json!(attr_name), "");
                        }
                    }
                    // A name as the callee is a call, never a builtin value.
                    ast::Expr::Name(n) => {
                        self.op("PUSH_NULL");
                        self.load_name(n.id.as_str());
                    }
                    _ => {
                        self.op("PUSH_NULL");
                        self.expr(&s.func)?;
                    }
                }
                let starred = s.arguments.args.iter().any(|a| matches!(a, ast::Expr::Starred(_)));
                let mapping = s.arguments.keywords.iter().any(|k| k.arg.is_none());
                if starred || mapping {
                    // CPython's shape: the positionals as one tuple, then the
                    // keywords as one dict -- a map of the named ones, merged
                    // with each `**` mapping in source order -- and
                    // CALL_FUNCTION_EX 1. The lowerer binds both against the
                    // callee's signature at run time.
                    self.sequence(&s.arguments.args, true)?;
                    if s.arguments.keywords.is_empty() {
                        self.number("CALL_FUNCTION_EX", 0);
                        return Ok(());
                    }
                    let mut keywords = s.arguments.keywords.iter().peekable();
                    let mut leading = 0;
                    while let Some(k) = keywords.next_if(|k| k.arg.is_some()) {
                        self.constant(json!(k.arg.as_ref().map(|name| name.to_string())));
                        self.expr(&k.value)?;
                        leading += 1;
                    }
                    self.number("BUILD_MAP", leading);
                    for k in keywords {
                        match &k.arg {
                            Some(name) => {
                                self.constant(json!(name.to_string()));
                                self.expr(&k.value)?;
                                self.number("BUILD_MAP", 1);
                            }
                            None => self.expr(&k.value)?,
                        }
                        self.number("DICT_MERGE", 1);
                    }
                    self.number("CALL_FUNCTION_EX", 1);
                    return Ok(());
                }
                for a in &s.arguments.args {
                    self.expr(a)?;
                }
                let mut names = Vec::new();
                for k in &s.arguments.keywords {
                    let Some(n) = &k.arg else {
                        unreachable!("a `**` mapping takes the CALL_FUNCTION_EX path above");
                    };
                    names.push(n.to_string());
                    if n.as_str() == "key" {
                        if let ast::Expr::Attribute(a) = &k.value {
                            if let ast::Expr::Name(obj_name) = &*a.value {
                                let id = obj_name.id.as_str();
                                if !self.imported_modules.contains(id)
                                    && !BOUND_METHOD_KEY_TYPES.contains(&id)
                                {
                                    self.emit_bound_method_key(id, a.attr.as_str())?;
                                    continue;
                                }
                            }
                        }
                    }
                    self.expr(&k.value)?;
                }
                if !names.is_empty() {
                    self.emit("KW_NAMES", None, json!(names), "");
                }
                self.number("CALL", s.arguments.args.len() + s.arguments.keywords.len());
            }
            ast::Expr::Compare(s) => {
                if s.ops.len() == 1 {
                    self.expr(&s.left)?;
                    self.expr(&s.comparators[0])?;
                    self.compare(&s.ops[0]);
                    return Ok(());
                }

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
                    self.compare(op);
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
            _ => {
                let feature = match expr {
                    ast::Expr::Generator(_) => "generator expressions",
                    ast::Expr::YieldFrom(_) => "yield from",
                    ast::Expr::Lambda(_) => "lambda expressions",
                    ast::Expr::Starred(_) => "starred expressions",
                    ast::Expr::Named(_) => "assignment expressions",
                    ast::Expr::NumberLiteral(_) => "complex or out-of-domain numeric literals",
                    ast::Expr::BytesLiteral(_) => "bytes literals",
                    _ => "this expression",
                };
                return self.error(
                    expr,
                    format!("source {feature} are outside the native source subset"),
                );
            }
        }
        Ok(())
    }
    /// `manager.__exit__(None, None, None)` on the way out of a `with` block,
    /// normally or through `return`/`break`. `BEFORE_WITH 1` is this
    /// frontend's exit-only form: the manager stands in for the bound
    /// `__exit__`, and the lowering never calls `__enter__` for it.
    fn await_top(&mut self) {
        self.number("GET_AWAITABLE", 0);
        self.constant(Value::Null);
        let head = self.unit.instructions.len();
        let done = self.jump("SEND");
        self.number("YIELD_VALUE", 2);
        self.number("RESUME", 2);
        self.back(head);
        self.patch(done);
        self.op("END_SEND");
    }

    fn async_context_exit(&mut self, manager: &str) {
        self.load_name(manager);
        self.emit("LOAD_METHOD", Some(1), json!("__aexit__"), "");
        for _ in 0..3 {
            self.constant(Value::Null);
        }
        self.number("CALL", 3);
        self.await_top();
        self.op("POP_TOP");
    }

    fn context_exit(&mut self, manager: &str) {
        self.load_name(manager);
        self.number("BEFORE_WITH", WITH_EXIT_ONLY);
        self.op("POP_TOP");
        for _ in 0..3 {
            self.constant(Value::Null);
        }
        self.number("CALL", 2);
        self.op("POP_TOP");
    }

    fn operand_depth(&self) -> usize {
        self.cleanups
            .iter()
            .filter(|c| matches!(c, Cleanup::Loop { iterator: true } | Cleanup::Handler))
            .count()
    }

    fn with_items(
        &mut self,
        items: &[ast::WithItem],
        index: usize,
        body: &[ast::Stmt],
        is_async: bool,
    ) -> Result<()> {
        if index == items.len() {
            return self.body(body);
        }
        let item = &items[index];
        self.expr(&item.context_expr)?;
        let manager = self.temporary();
        self.store_name(&manager);
        let depth = self.operand_depth();
        // `__enter__` runs whether or not anything is bound (`BEFORE_WITH 2`,
        // the enter-only form; a file is its own).
        self.load_name(&manager);
        if is_async {
            self.emit("LOAD_METHOD", Some(1), json!("__aenter__"), "");
            self.number("CALL", 0);
            self.await_top();
        } else {
            self.number("BEFORE_WITH", WITH_ENTER_ONLY);
        }
        match &item.optional_vars {
            Some(target) => self.store(target)?,
            None => self.op("POP_TOP"),
        }
        self.cleanups.push(Cleanup::With {
            manager: manager.clone(),
            is_async,
        });
        let protected = self.region_start();
        self.op("NOP");
        self.with_loops.push(self.loops.len());
        self.with_items(items, index + 1, body, is_async)?;
        self.with_loops.pop();
        self.region_leave(protected);
        self.cleanups.pop();
        if is_async {
            self.async_context_exit(&manager);
        } else {
            self.context_exit(&manager);
        }
        let mut exits = vec![self.jump("JUMP_FORWARD")];
        // The exception path is an `except` clause whose test is
        // `manager.__exit__(type(e), e, None)`: a true answer swallows the
        // exception (`POP_EXCEPT` and on past the block), a false one
        // re-raises it -- the shape `try_stmt` builds, so the handler state
        // is restored the same way.
        let target = self.unit.instructions.len();
        self.region_finish(protected, target, depth, false);
        self.op("PUSH_EXC_INFO");
        self.handlers += 1;
        self.cleanups.push(Cleanup::Handler);
        let handler_region = self.region_start();
        self.load_name(&manager);
        if is_async {
            self.number("WITH_EXCEPT_EXIT", 1);
            self.await_top();
        } else {
            self.op("WITH_EXCEPT_EXIT");
        }
        let reraise = self.jump("POP_JUMP_IF_FALSE");
        self.op("POP_TOP");
        self.region_close(handler_region);
        self.op("POP_EXCEPT");
        exits.push(self.jump("JUMP_FORWARD"));
        self.patch(reraise);
        self.regions[handler_region].start = Some(self.unit.instructions.len());
        self.number("RERAISE", 0);
        self.region_leave(handler_region);
        self.cleanups.pop();
        self.handlers -= 1;
        let cleanup = self.unit.instructions.len();
        self.number("COPY", 3);
        self.op("POP_EXCEPT");
        self.number("RERAISE", 1);
        self.region_finish(handler_region, cleanup, depth + 1, true);
        for exit in exits {
            self.patch(exit);
        }
        Ok(())
    }

    fn finally_stmt(&mut self, s: &ast::StmtTry) -> Result<()> {
        let depth = self.operand_depth();
        self.cleanups.push(Cleanup::Finally(s.finalbody.to_vec()));
        let protected = self.region_start();
        self.op("NOP");
        if s.handlers.is_empty() {
            self.body(&s.body)?;
        } else {
            let mut inner = s.clone();
            inner.finalbody.clear();
            self.try_stmt(&inner)?;
        }
        self.region_leave(protected);
        self.cleanups.pop();
        self.body(&s.finalbody)?;
        let done = self.jump("JUMP_FORWARD");

        // Keep the original exception in a private slot while user cleanup
        // runs with it as the active exception (including bare re-raises).
        let target = self.unit.instructions.len();
        self.op("PUSH_EXC_INFO");
        self.handlers += 1;
        self.cleanups.push(Cleanup::Handler);
        let saved = self.temporary();
        self.store_name(&saved);
        let handler = self.region_start();
        self.op("NOP");
        self.body(&s.finalbody)?;
        self.region_leave(handler);
        self.cleanups.pop();
        self.handlers -= 1;
        self.op("POP_EXCEPT");
        self.load_name(&saved);
        self.number("RAISE_VARARGS", 1);
        let cleanup = self.unit.instructions.len();
        self.number("COPY", 3);
        self.op("POP_EXCEPT");
        self.number("RERAISE", 1);
        self.region_finish(handler, cleanup, depth + 1, true);
        self.region_finish(protected, target, depth, false);
        self.patch(done);
        Ok(())
    }

    fn try_stmt(&mut self, s: &ast::StmtTry) -> Result<()> {
        if s.is_star {
            return self.error(s, "source except* is unsupported");
        }
        if !s.finalbody.is_empty() {
            return self.finally_stmt(s);
        }
        let depth = self.operand_depth();
        let protected = self.region_start();
        self.op("NOP");
        self.body(&s.body)?;
        self.region_leave(protected);
        self.body(&s.orelse)?;
        let mut exits = vec![self.jump("JUMP_FORWARD")];
        let target = self.unit.instructions.len();
        self.region_finish(protected, target, depth, false);
        self.op("PUSH_EXC_INFO");
        self.handlers += 1;
        self.cleanups.push(Cleanup::Handler);
        let handler_region = self.region_start();
        for handler in &s.handlers {
            let ast::ExceptHandler::ExceptHandler(h) = handler;
            let next = if let Some(t) = &h.type_ {
                self.expr(t)?;
                self.op("CHECK_EXC_MATCH");
                Some(self.jump("POP_JUMP_IF_FALSE"))
            } else {
                None
            };
            if let Some(n) = &h.name {
                self.store_name(n.as_str());
            } else {
                self.op("POP_TOP");
            }
            self.body(&h.body)?;
            // CPython unbinds the handler's name when the handler ends
            // (`name = None; del name`). Only on the fall-through path here.
            if let Some(n) = &h.name {
                if self.can_delete_name(n.as_str()) {
                    self.constant(json!(null));
                    self.store_name(n.as_str());
                    self.delete_name(n.as_str());
                }
            }
            self.region_close(handler_region);
            self.op("POP_EXCEPT");
            exits.push(self.jump("JUMP_FORWARD"));
            if let Some(j) = next {
                self.patch(j);
            }
            self.regions[handler_region].start = Some(self.unit.instructions.len());
        }
        self.number("RERAISE", 0);
        self.region_leave(handler_region);
        self.cleanups.pop();
        self.handlers -= 1;
        let cleanup = self.unit.instructions.len();
        self.number("COPY", 3);
        self.op("POP_EXCEPT");
        self.number("RERAISE", 1);
        self.region_finish(handler_region, cleanup, depth + 1, true);
        for j in exits {
            self.patch(j);
        }
        Ok(())
    }
}

/// Lexical names for one function, including references forwarded to children.
/// Comprehension targets belong to a separate scope; defaults and decorators
/// execute in the defining scope rather than in the new function.
#[derive(Default)]
struct LexicalFacts {
    bound: HashSet<String>,
    loaded: HashSet<String>,
    captured: HashSet<String>,
    globals: HashSet<String>,
    nonlocals: HashSet<String>,
}
impl LexicalFacts {
    fn parameters(&mut self, params: &ast::Parameters) {
        self.bound.extend(
            params
                .iter_non_variadic_params()
                .map(|p| p.parameter.name.to_string()),
        );
        self.bound
            .extend(params.vararg.iter().map(|p| p.name.to_string()));
        self.bound
            .extend(params.kwarg.iter().map(|p| p.name.to_string()));
    }
    fn function(s: &ast::StmtFunctionDef) -> Self {
        let mut facts = Self::default();
        facts.parameters(&s.parameters);
        facts.visit_body(&s.body);
        facts
    }
    fn free(&self) -> HashSet<String> {
        self.loaded
            .union(&self.captured)
            .chain(self.nonlocals.iter())
            .filter(|n| {
                (!self.bound.contains(*n) || self.nonlocals.contains(*n))
                    && !self.globals.contains(*n)
            })
            .cloned()
            .collect()
    }
    fn defaults(&mut self, params: &ast::Parameters) {
        for p in params.iter_non_variadic_params() {
            if let Some(default) = &p.default {
                self.visit_expr(default);
            }
        }
    }
    fn comprehension(
        &mut self,
        generators: &[ast::Comprehension],
        element: &ast::Expr,
        key: Option<&ast::Expr>,
        lazy: bool,
    ) {
        self.visit_expr(&generators[0].iter);
        let mut child = Self::default();
        for (index, generator) in generators.iter().enumerate() {
            child.visit_expr(&generator.target);
            if index > 0 {
                child.visit_expr(&generator.iter);
            }
            for condition in &generator.ifs {
                child.visit_expr(condition);
            }
        }
        if let Some(key) = key {
            child.visit_expr(key);
        }
        child.visit_expr(element);
        if lazy {
            self.captured.extend(child.free());
        } else {
            self.loaded.extend(child.free());
            self.captured
                .extend(child.captured.difference(&child.bound).cloned());
        }
    }
}
impl<'a> Visitor<'a> for LexicalFacts {
    fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
        match stmt {
            ast::Stmt::Global(s) => self.globals.extend(s.names.iter().map(ToString::to_string)),
            ast::Stmt::Nonlocal(s) => self
                .nonlocals
                .extend(s.names.iter().map(ToString::to_string)),
            ast::Stmt::FunctionDef(s) => {
                self.bound.insert(s.name.to_string());
                self.defaults(&s.parameters);
                for decorator in &s.decorator_list {
                    self.visit_expr(&decorator.expression);
                }
                self.captured.extend(Self::function(s).free());
            }
            ast::Stmt::ClassDef(s) => {
                self.bound.insert(s.name.to_string());
            }
            ast::Stmt::Import(s) => {
                for a in &s.names {
                    self.bound.insert(
                        a.asname.as_ref().map(|n| n.to_string()).unwrap_or_else(|| {
                            a.name.as_str().split('.').next().unwrap().to_owned()
                        }),
                    );
                }
            }
            ast::Stmt::ImportFrom(s) => {
                for a in &s.names {
                    self.bound.insert(
                        a.asname
                            .as_ref()
                            .map(|n| n.to_string())
                            .unwrap_or_else(|| a.name.to_string()),
                    );
                }
            }
            ast::Stmt::Try(s) => {
                for h in &s.handlers {
                    let ast::ExceptHandler::ExceptHandler(h) = h;
                    if let Some(name) = &h.name {
                        self.bound.insert(name.to_string());
                    }
                }
                ast::visitor::walk_stmt(self, stmt);
            }
            _ => ast::visitor::walk_stmt(self, stmt),
        }
    }
    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        match expr {
            ast::Expr::Name(n) => {
                if n.ctx == ast::ExprContext::Load {
                    self.loaded.insert(n.id.to_string());
                } else {
                    self.bound.insert(n.id.to_string());
                }
            }
            ast::Expr::Call(call) => {
                for k in &call.arguments.keywords {
                    if k.arg.as_deref() == Some("key") {
                        if let ast::Expr::Attribute(a) = &k.value {
                            if let ast::Expr::Name(obj_name) = &*a.value {
                                let id = obj_name.id.as_str();
                                if !BOUND_METHOD_KEY_TYPES.contains(&id) {
                                    self.captured.insert(id.to_owned());
                                }
                            }
                        }
                    }
                }
                ast::visitor::walk_expr(self, expr);
            }
            ast::Expr::Lambda(s) => {
                let mut child = Self::default();
                if let Some(params) = &s.parameters {
                    self.defaults(params);
                    child.parameters(params);
                }
                child.visit_expr(&s.body);
                self.captured.extend(child.free());
            }
            ast::Expr::Generator(s) => self.comprehension(&s.generators, &s.elt, None, true),
            ast::Expr::ListComp(s) => self.comprehension(&s.generators, &s.elt, None, false),
            ast::Expr::SetComp(s) => self.comprehension(&s.generators, &s.elt, None, false),
            ast::Expr::DictComp(s) => {
                self.comprehension(&s.generators, &s.value, s.key.as_deref(), false)
            }
            _ => ast::visitor::walk_expr(self, expr),
        }
    }
}

#[derive(Default)]
struct FunctionFacts {
    globals: HashSet<String>,
    generator: bool,
}

impl<'a> Visitor<'a> for FunctionFacts {
    fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
        match stmt {
            ast::Stmt::Global(s) => self.globals.extend(s.names.iter().map(ToString::to_string)),
            ast::Stmt::FunctionDef(_) | ast::Stmt::ClassDef(_) => {}
            _ => ast::visitor::walk_stmt(self, stmt),
        }
    }
    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        match expr {
            ast::Expr::Yield(_) | ast::Expr::YieldFrom(_) => self.generator = true,
            ast::Expr::Generator(_) | ast::Expr::Lambda(_) => {}
            _ => ast::visitor::walk_expr(self, expr),
        }
    }
}

fn comprehension_names(target: &ast::Expr, names: &mut Vec<String>) {
    match target {
        ast::Expr::Name(name) => names.push(name.id.to_string()),
        ast::Expr::Starred(s) => comprehension_names(&s.value, names),
        ast::Expr::Tuple(value) => {
            for item in &value.elts {
                comprehension_names(item, names);
            }
        }
        ast::Expr::List(value) => {
            for item in &value.elts {
                comprehension_names(item, names);
            }
        }
        _ => {}
    }
}

/// A default's constant value. Beyond `literal`, a tuple of constants
/// (`children=()`) folds to one constant, as CPython folds it into the
/// defaults tuple. The call binder then knows the value even where the `def`
/// stores no defaults table, as for a method in a class body.
fn default_literal(expr: &ast::Expr) -> Option<Value> {
    match expr {
        ast::Expr::Tuple(tuple) => tuple.elts.iter().map(default_literal).collect::<Option<Vec<_>>>().map(Value::Array),
        _ => literal(expr),
    }
}

fn literal(expr: &ast::Expr) -> Option<Value> {
    match expr {
        ast::Expr::NumberLiteral(n) => match &n.value {
            ast::Number::Int(n) => Some(crate::numeric::integer_json(
                &crate::numeric::source_integer_decimal(&n.to_string()),
            )),
            ast::Number::Float(n) if n.is_finite() => Some(json!(n)),
            ast::Number::Complex { real, imag } if real.is_finite() && imag.is_finite() => {
                Some(json!({"__pyib_complex__": [real, imag]}))
            }
            _ => None,
        },
        ast::Expr::StringLiteral(s) => Some(json!(s.value.to_str())),
        // Tagged the way the bridge tags it (`normalize` in python_bridge.rs).
        ast::Expr::BytesLiteral(s) => {
            Some(json!({"__pyib_bytes__": s.value.bytes().collect::<Vec<u8>>()}))
        }
        ast::Expr::BooleanLiteral(s) => Some(json!(s.value)),
        ast::Expr::NoneLiteral(_) => Some(Value::Null),
        // Tagged the way the bridge tags it (`normalize` in python_bridge.rs).
        ast::Expr::EllipsisLiteral(_) => Some(json!({"__pyib_ellipsis__": true})),
        ast::Expr::BinOp(s) if s.op == ast::Operator::Mult => {
            let (tuple, count) = match (&*s.left, &*s.right) {
                (ast::Expr::Tuple(tuple), count) | (count, ast::Expr::Tuple(tuple)) => {
                    (tuple, count)
                }
                _ => return None,
            };
            let count = literal(count)?.as_i64()?.max(0) as usize;
            // Bound constant expansion and leave runtime repetition to the
            // shared backend. Only scalar constants are duplicated, preserving
            // evaluation count and avoiding copies of nested object identities.
            if tuple.elts.len().checked_mul(count)? > 1024 {
                return None;
            }
            let items: Vec<_> = tuple.elts.iter().map(literal).collect::<Option<_>>()?;
            if items.is_empty() {
                return Some(Value::Array(Vec::new()));
            }
            if items.iter().any(|v| v.is_array() || v.is_object()) {
                return None;
            }
            Some(Value::Array(
                (0..count).flat_map(|_| items.clone()).collect(),
            ))
        }
        ast::Expr::BinOp(s) if s.op == ast::Operator::Pow => {
            let lhs = literal(&s.left)?;
            let rhs = literal(&s.right)?;
            fold_int_pow(&lhs, &rhs)
        }
        ast::Expr::UnaryOp(s) if s.op == ast::UnaryOp::USub => {
            let value = literal(&s.operand)?;
            if let Some(decimal) = crate::numeric::bigint_decimal(&value) {
                let negative = decimal.strip_prefix('-').map(str::to_owned)
                    .unwrap_or_else(|| format!("-{decimal}"));
                return Some(crate::numeric::integer_json(&negative));
            }
            value.as_i64().and_then(|n| n.checked_neg()).map(|n| json!(n))
        }
        _ => None,
    }
}

fn literal_i128(value: &Value) -> Option<i128> {
    if let Some(n) = value.as_i64() {
        return Some(i128::from(n));
    }
    crate::numeric::bigint_decimal(value).and_then(|d| d.parse::<i128>().ok())
}

/// Constant-fold integer exponentiation `a ** b` (matching CPython's bytecode
/// peephole folder) so expressions like `10**17` and `10**20` lower to exact
/// integer/BigInt constants in `source-only` mode as well as bytecode mode.
fn fold_int_pow(lhs: &Value, rhs: &Value) -> Option<Value> {
    let base = literal_i128(lhs)?;
    let exp = literal_i128(rhs)?;
    if exp < 0 {
        return None;
    }
    if exp == 0 {
        return Some(crate::numeric::integer_json("1"));
    }
    if base == 0 {
        return Some(crate::numeric::integer_json("0"));
    }
    if base == 1 {
        return Some(crate::numeric::integer_json("1"));
    }
    if base == -1 {
        return Some(crate::numeric::integer_json(if exp % 2 == 0 { "1" } else { "-1" }));
    }
    let exp_u32 = u32::try_from(exp).ok()?;
    let abs_base = base.unsigned_abs();
    let bits = 128 - abs_base.leading_zeros();
    if u64::from(exp_u32).saturating_mul(u64::from(bits)) > 4096 {
        return None;
    }
    let negative = base < 0 && (exp_u32 % 2 == 1);
    if let Some(mag) = abs_base.checked_pow(exp_u32) {
        let decimal = if negative { format!("-{mag}") } else { mag.to_string() };
        return Some(crate::numeric::integer_json(&decimal));
    }
    // Arbitrary-precision fallback in base 10^9 for exponents past u128 (up to 4096 bits).
    const RADIX: u64 = 1_000_000_000;
    let mul = |a: &[u32], b: &[u32]| -> Vec<u32> {
        let mut out = vec![0u32; a.len() + b.len()];
        for (i, &da) in a.iter().enumerate() {
            let mut carry = 0u64;
            for (j, &db) in b.iter().enumerate() {
                let prod = u64::from(da) * u64::from(db) + u64::from(out[i + j]) + carry;
                out[i + j] = (prod % RADIX) as u32;
                carry = prod / RADIX;
            }
            out[i + b.len()] = (u64::from(out[i + b.len()]) + carry) as u32;
        }
        while out.len() > 1 && out.last() == Some(&0) {
            out.pop();
        }
        out
    };
    let mut b_limbs = Vec::new();
    let mut rem = abs_base;
    while rem > 0 {
        b_limbs.push((rem % u128::from(RADIX)) as u32);
        rem /= u128::from(RADIX);
    }
    let mut acc = vec![1u32];
    let mut e = exp_u32;
    while e > 0 {
        if e & 1 == 1 {
            acc = mul(&acc, &b_limbs);
        }
        e >>= 1;
        if e > 0 {
            b_limbs = mul(&b_limbs, &b_limbs);
        }
    }
    let mut decimal = String::new();
    if negative {
        decimal.push('-');
    }
    let mut iter = acc.iter().rev();
    if let Some(&first) = iter.next() {
        decimal.push_str(&first.to_string());
        for &limb in iter {
            decimal.push_str(&format!("{limb:09}"));
        }
    }
    Some(crate::numeric::integer_json(&decimal))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn module(text: &str) -> Vec<CodeUnit> {
        let source = Source::new("native.py".into(), text.to_owned());
        let tree = super::super::parse::parse(&source).unwrap();
        let module_bound = Rc::new(collect_module_bound(&tree.body));
        let imported_modules = Rc::new(collect_imported_modules(&tree.body));
        let mut emitter = Emitter::new(&source, "__main__", "<module>", false, false, Vec::new(), module_bound, Rc::default(), imported_modules);
        emitter.body(&tree.body).unwrap();
        emitter.emit("RETURN_CONST", None, Value::Null, "");
        let mut units = vec![emitter.unit];
        units.extend(emitter.children);
        units
    }

    #[test]
    fn bigint_literals_use_exact_markers_in_nested_source_containers() {
        let digits = "12345678901234567890123456789012345678901234567890";
        let units = module(&format!("x = [{digits}, (-{digits}, 9007199254740992, 9007199254740991, True, 9007199254740992.0)]\n"));
        let constants: Vec<_> = units[0].instructions.iter()
            .filter(|i| i.opname == "LOAD_CONST").map(|i| i.argval.clone()).collect();
        for expected in [json!({"__pyib_bigint__": digits}),
            json!({"__pyib_bigint__": format!("-{digits}")}),
            json!(9007199254740992i64),
            json!(9007199254740991i64), json!(true), json!(9007199254740992.0)] {
            assert!(constants.contains(&expected), "missing {expected} in {constants:?}");
        }
    }

    #[test]
    fn bigint_markers_remain_scalar_defaults_for_nested_functions_and_lambdas() {
        let units = module("def outer():\n    def inner(x=9007199254740993):\n        return x\n    return inner()\nf = lambda x=-123456789012345678901234567890: x\n");
        fn contains(value: &Value, decimal: &str) -> bool {
            crate::numeric::bigint_decimal(value) == Some(decimal)
                || value.as_array().is_some_and(|items| items.iter().any(|item| contains(item, decimal)))
        }
        for decimal in ["9007199254740993", "-123456789012345678901234567890"] {
            assert!(units.iter().flat_map(|unit| &unit.instructions)
                .any(|instruction| contains(&instruction.argval, decimal)));
        }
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
    fn a_single_f_string_part_is_not_converted_again_by_build_string() {
        for expression in [
            "f'{value:>1}'",
            "f'{value:>1}' ''",
            "'' f'{value:>1}'",
            "f'{value:>1}' f''",
            "f'' f'{value:>1}'",
        ] {
            let units = module(&format!("result = {expression}\n"));
            let instructions = &units[0].instructions;
            assert_eq!(
                instructions
                    .iter()
                    .filter(|i| i.opname == "FORMAT_VALUE")
                    .count(),
                1
            );
            assert!(
                !instructions.iter().any(|i| i.opname == "BUILD_STRING"),
                "a lone __format__ result must retain its identity: {expression}"
            );
        }
        for expression in ["f'prefix{value:>1}'", "f'{value:>1}{other}'"] {
            let units = module(&format!("result = {expression}\n"));
            assert!(
                units[0]
                    .instructions
                    .iter()
                    .any(|i| i.opname == "BUILD_STRING" && i.arg == Some(2)),
                "multiple parts must still concatenate to plain str: {expression}"
            );
        }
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

    #[test]
    fn constant_integer_powers_fold_to_exact_constants() {
        let units = module("a = 10**17\nb = 2**100\nc = (-2)**63\nd = 2**-1\n");
        let consts: Vec<_> = units[0]
            .instructions
            .iter()
            .filter(|i| i.opname == "LOAD_CONST")
            .map(|i| &i.argval)
            .collect();
        assert!(consts.contains(&&crate::numeric::integer_json("100000000000000000")));
        assert!(consts.contains(&&crate::numeric::integer_json(
            "1267650600228229401496703205376"
        )));
        assert!(consts.contains(&&crate::numeric::integer_json("-9223372036854775808")));
        // Negative exponent must remain a runtime BINARY_OP ** (yields float).
        assert!(units[0]
            .instructions
            .iter()
            .any(|i| i.opname == "BINARY_OP" && i.argrepr == "**"));
    }
}

/// Builtins wrapped into 1-arg lambdas when used as values; kept in step with
/// `WrapBuiltinValues` in `src/python_bridge/mod.rs`.
const BUILTIN_VALUES: &[&str] = &[
    "len", "abs", "repr", "ord", "chr", "hex", "sorted", "reversed", "sum", "any", "all", "min",
    "max", "round", "iter", "hash", "id", "next",
];

const BOUND_METHOD_KEY_TYPES: &[&str] = &[
    "str", "int", "float", "bool", "list", "dict", "set", "tuple", "bytes", "object",
];

fn collect_imported_modules(body: &[ast::Stmt]) -> HashSet<String> {
    struct Collector(HashSet<String>);
    impl<'a> Visitor<'a> for Collector {
        fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
            if let ast::Stmt::Import(s) = stmt {
                for alias in &s.names {
                    let bound = alias
                        .asname
                        .as_ref()
                        .map(|a| a.as_str())
                        .unwrap_or_else(|| alias.name.as_str());
                    if let Some(root) = bound.split('.').next() {
                        self.0.insert(root.to_owned());
                    }
                }
            }
            ast::visitor::walk_stmt(self, stmt);
        }
    }
    let mut c = Collector(HashSet::new());
    for stmt in body {
        c.visit_stmt(stmt);
    }
    c.0
}

fn collect_module_bound(body: &[ast::Stmt]) -> HashSet<String> {
    struct Collector {
        names: HashSet<String>,
        in_scope: bool,
    }
    impl<'a> Visitor<'a> for Collector {
        fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
            match stmt {
                ast::Stmt::Global(s) => {
                    self.names.extend(s.names.iter().map(ToString::to_string));
                }
                ast::Stmt::FunctionDef(s) => {
                    if !self.in_scope {
                        self.names.insert(s.name.to_string());
                    }
                    let prev = self.in_scope;
                    self.in_scope = true;
                    ast::visitor::walk_stmt(self, stmt);
                    self.in_scope = prev;
                }
                ast::Stmt::ClassDef(s) => {
                    if !self.in_scope {
                        self.names.insert(s.name.to_string());
                    }
                    let prev = self.in_scope;
                    self.in_scope = true;
                    ast::visitor::walk_stmt(self, stmt);
                    self.in_scope = prev;
                }
                ast::Stmt::Import(s) if !self.in_scope => {
                    for alias in &s.names {
                        let bound = alias
                            .asname
                            .as_ref()
                            .map(|a| a.as_str())
                            .unwrap_or_else(|| alias.name.as_str().split('.').next().unwrap_or(""));
                        if !bound.is_empty() {
                            self.names.insert(bound.to_owned());
                        }
                    }
                }
                ast::Stmt::ImportFrom(s) if !self.in_scope => {
                    for alias in &s.names {
                        if alias.name.as_str() == "*" {
                            continue;
                        }
                        let bound = alias
                            .asname
                            .as_ref()
                            .map(|a| a.as_str())
                            .unwrap_or_else(|| alias.name.as_str());
                        self.names.insert(bound.to_owned());
                    }
                }
                _ => ast::visitor::walk_stmt(self, stmt),
            }
        }
        fn visit_expr(&mut self, expr: &'a ast::Expr) {
            if !self.in_scope {
                if let ast::Expr::Name(n) = expr {
                    if matches!(n.ctx, ast::ExprContext::Store | ast::ExprContext::Del) {
                        self.names.insert(n.id.to_string());
                    }
                }
            }
            if !matches!(expr, ast::Expr::Lambda(_)) {
                ast::visitor::walk_expr(self, expr);
            }
        }
    }
    let mut collector = Collector {
        names: HashSet::new(),
        in_scope: false,
    };
    collector.visit_body(body);
    collector.names
}

/// The names an expression reads.
#[derive(Default)]
struct NameReads {
    names: HashSet<String>,
}

impl<'a> Visitor<'a> for NameReads {
    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        if let ast::Expr::Name(name) = expr {
            self.names.insert(name.id.to_string());
        }
        ast::visitor::walk_expr(self, expr);
    }
}

enum ClassBodyItem<'a> {
    Stmt(&'a ast::Stmt),
    HoistedAttr { target: String, global: String },
    LiteralAttr { target: String, value: Value },
    PropertyAccessor { method: &'a ast::StmtFunctionDef, renamed: String },
}

fn mangle_ident(class_name: Option<&str>, name: &str) -> String {
    if let Some(cls) = class_name {
        if name.starts_with("__") && !name.ends_with("__") {
            let stripped = cls.trim_start_matches('_');
            if !stripped.is_empty() {
                return format!("_{stripped}{name}");
            }
        }
    }
    name.to_owned()
}

fn is_structural_method_decorator(expr: &ast::Expr) -> bool {
    match expr {
        ast::Expr::Name(n) => matches!(
            n.id.as_str(),
            "property" | "staticmethod" | "classmethod" | "abstractmethod"
        ),
        ast::Expr::Attribute(a) => matches!(
            a.attr.as_str(),
            "property" | "abstractmethod" | "setter" | "deleter"
        ),
        _ => false,
    }
}

fn collect_star_targets(body: &[ast::Stmt], module: &str, package: bool, out: &mut Vec<String>) {
    for stmt in body {
        match stmt {
            ast::Stmt::ImportFrom(s) if s.names.iter().any(|a| a.name.as_str() == "*") => {
                let target = import_name(
                    module,
                    package,
                    s.level,
                    s.module.as_ref().map(|m| m.as_str()).unwrap_or(""),
                );
                if !target.is_empty() && !out.contains(&target) {
                    out.push(target);
                }
            }
            ast::Stmt::If(s) => {
                collect_star_targets(&s.body, module, package, out);
                for c in &s.elif_else_clauses {
                    collect_star_targets(&c.body, module, package, out);
                }
            }
            ast::Stmt::Try(s) => {
                collect_star_targets(&s.body, module, package, out);
                collect_star_targets(&s.orelse, module, package, out);
                collect_star_targets(&s.finalbody, module, package, out);
                for h in &s.handlers {
                    let ast::ExceptHandler::ExceptHandler(h) = h;
                    collect_star_targets(&h.body, module, package, out);
                }
            }
            ast::Stmt::With(s) => collect_star_targets(&s.body, module, package, out),
            _ => {}
        }
    }
}

fn extract_module_exports(body: &[ast::Stmt]) -> Vec<String> {
    // Prefer an explicit literal `__all__ = [...]` / `(...)` if present.
    for stmt in body {
        let value = match stmt {
            ast::Stmt::Assign(a)
                if a.targets.len() == 1
                    && matches!(&a.targets[0], ast::Expr::Name(n) if n.id.as_str() == "__all__") =>
            {
                Some(&*a.value)
            }
            ast::Stmt::AnnAssign(a)
                if matches!(&*a.target, ast::Expr::Name(n) if n.id.as_str() == "__all__") =>
            {
                a.value.as_deref()
            }
            _ => None,
        };
        if let Some(expr) = value {
            let elts = match expr {
                ast::Expr::List(l) => Some(l.elts.as_slice()),
                ast::Expr::Tuple(t) => Some(t.elts.as_slice()),
                _ => None,
            };
            if let Some(elts) = elts {
                let mut names = Vec::new();
                let mut all_str = true;
                for item in elts {
                    if let ast::Expr::StringLiteral(s) = item {
                        let name = s.value.to_str().to_owned();
                        if !names.contains(&name) {
                            names.push(name);
                        }
                    } else {
                        all_str = false;
                        break;
                    }
                }
                if all_str {
                    return names;
                }
            }
        }
    }
    // Otherwise collect top-level non-underscore bindings in source order.
    fn push_public(out: &mut Vec<String>, name: &str) {
        if !name.is_empty() && !name.starts_with('_') && !out.iter().any(|n| n == name) {
            out.push(name.to_owned());
        }
    }
    fn collect_public(stmts: &[ast::Stmt], out: &mut Vec<String>) {
        for stmt in stmts {
            match stmt {
                ast::Stmt::FunctionDef(s) => push_public(out, s.name.as_str()),
                ast::Stmt::ClassDef(s) => push_public(out, s.name.as_str()),
                ast::Stmt::Assign(a) => {
                    for target in &a.targets {
                        if let ast::Expr::Name(n) = target {
                            push_public(out, n.id.as_str());
                        }
                    }
                }
                ast::Stmt::AnnAssign(a) => {
                    if let ast::Expr::Name(n) = &*a.target {
                        if a.value.is_some() {
                            push_public(out, n.id.as_str());
                        }
                    }
                }
                ast::Stmt::Import(s) => {
                    for alias in &s.names {
                        let bound = alias
                            .asname
                            .as_ref()
                            .map(|a| a.as_str())
                            .unwrap_or_else(|| alias.name.as_str().split('.').next().unwrap_or(""));
                        push_public(out, bound);
                    }
                }
                ast::Stmt::ImportFrom(s) => {
                    for alias in &s.names {
                        if alias.name.as_str() == "*" {
                            continue;
                        }
                        let bound = alias
                            .asname
                            .as_ref()
                            .map(|a| a.as_str())
                            .unwrap_or_else(|| alias.name.as_str());
                        push_public(out, bound);
                    }
                }
                ast::Stmt::If(s) => {
                    collect_public(&s.body, out);
                    for c in &s.elif_else_clauses {
                        collect_public(&c.body, out);
                    }
                }
                ast::Stmt::Try(s) => {
                    collect_public(&s.body, out);
                    collect_public(&s.orelse, out);
                    collect_public(&s.finalbody, out);
                    for h in &s.handlers {
                        let ast::ExceptHandler::ExceptHandler(h) = h;
                        collect_public(&h.body, out);
                    }
                }
                _ => {}
            }
        }
    }
    let mut out = Vec::new();
    collect_public(body, &mut out);
    out
}

fn resolve_star_exports(
    body: &[ast::Stmt],
    module: &str,
    package: bool,
    resolver: &mut super::modules::ModuleResolver,
    file_path: &Path,
) -> Result<HashMap<String, Vec<String>>> {
    let mut targets = Vec::new();
    collect_star_targets(body, module, package, &mut targets);
    let mut resolved = HashMap::new();
    for target in targets {
        let found = resolver.find(&target).map_err(|message| Diagnostic {
            path: file_path.to_owned(),
            line: 1,
            column: 1,
            message,
        })?;
        if let Some(found) = found {
            if let Some(path) = found.path {
                let source = Source::read(&path).map_err(|e| Diagnostic {
                    path: path.clone(),
                    line: 1,
                    column: 1,
                    message: e.to_string(),
                })?;
                let mut tree = super::parse::parse(&source)?;
                super::modules::fold_import_errors(&mut tree.body, &target, found.is_package, resolver)
                    .map_err(|message| Diagnostic {
                        path: path.clone(),
                        line: 1,
                        column: 1,
                        message,
                    })?;
                super::modules::erase_type_checking(&mut tree.body, &target);
                resolved.insert(target, extract_module_exports(&tree.body));
            }
        } else if let Some(src) = super::virtual_stdlib::lookup(&target) {
            let virtual_path = std::path::PathBuf::from(format!("<builtin {target}>"));
            let source = Source::new(virtual_path, src.to_owned());
            let tree = super::parse::parse(&source)?;
            resolved.insert(target, extract_module_exports(&tree.body));
        } else if let Some(members) = crate::compiler::builtin_module_exports(&target) {
            resolved.insert(
                target,
                members.into_iter().map(str::to_owned).collect(),
            );
        }
    }
    Ok(resolved)
}

fn body_docstring(body: &[ast::Stmt]) -> Option<String> {
    let Some(ast::Stmt::Expr(expr)) = body.first() else {
        return None;
    };
    match &*expr.value {
        ast::Expr::StringLiteral(s) => Some(s.value.to_string()),
        _ => None,
    }
}
