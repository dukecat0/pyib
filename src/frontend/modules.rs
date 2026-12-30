//! Module discovery and static import folding for the Rust `source-only` frontend.
//!
//! Mirrors `src/python_bridge/python_packages.py` so `PYIB_FRONTEND=source-only`
//! participates in the same 5-tier search-path precedence:
//!   1. Local script directory
//!   2. Exact-name native builtin modules (while allowing unregistered
//!      submodules of partially native packages to resolve from source)
//!   3. Explicit override directories (`PYIB_PACKAGE_PATH`, `PYTHONPATH`)
//!   4. Pure-Python stdlib fallback (`PYIB_STDLIB_PATH` or host `PYIB_PYTHON`)
//!   5. Installed `site-packages` directories (from host `PYIB_PYTHON`)
//!
//! When `PYIB_STDLIB_PATH` is explicitly set, no host Python process is spawned.
//! Whenever `PYIB_PYTHON` is consulted, the same CPython 3.12–3.15 version fence
//! as `src/python_bridge/mod.rs` is enforced.

use std::collections::{HashMap, HashSet};
use std::ffi::OsString;
use std::path::{Path, PathBuf};
use std::process::Command;

use ruff_python_ast as ast;
use ruff_python_ast::visitor::Visitor;
use ruff_text_size::Ranged;

/// Outcome of locating a module on disk.
#[derive(Clone, Debug)]
enum Located {
    /// Pure-Python `.py` module or regular package (`__init__.py`).
    Source {
        path: PathBuf,
        is_package: bool,
        search_dirs: Vec<PathBuf>,
    },
    /// PEP 420 namespace package spanning one or more directories.
    Namespace { search_dirs: Vec<PathBuf> },
    /// Compiled extension module (`.so` / `.pyd`).
    Binary(PathBuf),
    /// Sourceless `.pyc` file.
    Sourceless(PathBuf),
    /// Not present on the search path.
    Missing,
}

/// Classification used by static `try/except ImportError` folding.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum ModuleKind {
    Native,
    Source,
    Binary,
    Missing,
}

/// Resolved pure-Python source (or namespace package) ready to visit.
#[derive(Clone, Debug, PartialEq, Eq)]
pub(super) struct FoundSource {
    /// `None` for a PEP 420 namespace package (empty initializer).
    pub(super) path: Option<PathBuf>,
    pub(super) is_package: bool,
}

const HOST_PATHS_SCRIPT: &str = r#"
import json, os, site, sys, sysconfig
if sys.version_info[:2] not in {(3, 12), (3, 13), (3, 14), (3, 15)}:
    sys.stderr.write("PYIB_VERSION_MISMATCH %d.%d.%d\n" % sys.version_info[:3])
    raise SystemExit(1)

def package_install_paths():
    executable_dir = os.path.dirname(os.path.abspath(sys.executable))
    for prefix in (executable_dir, os.path.dirname(executable_dir)):
        config_path = os.path.join(prefix, "pyvenv.cfg")
        if not os.path.isfile(config_path):
            continue
        with open(config_path, encoding="utf-8") as stream:
            config = dict((key.strip().lower(), value.strip())
                          for line in stream if "=" in line
                          for key, value in [line.split("=", 1)])
        paths = site.getsitepackages([prefix])
        variables = {"base": prefix, "platbase": prefix}
        scheme = sysconfig.get_paths(scheme="venv", vars=variables)
        paths.extend(scheme[key] for key in ("purelib", "platlib"))
        include_system = config.get("include-system-site-packages", "false").lower() == "true"
        if include_system:
            paths.extend(site.getsitepackages([sys.base_prefix, sys.base_exec_prefix]))
        return paths, include_system
    paths = site.getsitepackages()
    config = sysconfig.get_paths()
    paths.extend(config[key] for key in ("purelib", "platlib") if key in config)
    return paths, True

stdlib = sysconfig.get_paths().get("stdlib")
stdlib_paths = [os.path.abspath(stdlib)] if stdlib else []
installed, allow_user = package_install_paths()
site_paths = []
if allow_user and not sys.flags.no_user_site and not os.environ.get("PYTHONNOUSERSITE"):
    user = site.getusersitepackages()
    site_paths.extend([user] if isinstance(user, str) else user)
site_paths.extend(installed)
print(json.dumps({"stdlib": stdlib_paths, "site": [os.path.abspath(p) for p in site_paths]}))
"#;

#[derive(serde::Deserialize)]
struct HostPathsJson {
    stdlib: Vec<String>,
    site: Vec<String>,
}

/// Query `PYIB_PYTHON` (or default CPython 3.12–3.15 candidates) for its stdlib
/// and site-packages directories, enforcing the 3.12–3.15 version fence.
fn probe_host_python_paths() -> Result<(Vec<PathBuf>, Vec<PathBuf>), String> {
    let mut wrong_version: Vec<String> = Vec::new();
    let explicit = std::env::var_os("PYIB_PYTHON").filter(|v| !v.is_empty());
    let candidates: Vec<OsString> = if let Some(ref candidate) = explicit {
        vec![candidate.clone()]
    } else {
        [
            "python3",
            "python",
            "py",
            "python3.15",
            "python3.14",
            "python3.13",
            "python3.12",
        ]
        .into_iter()
        .map(Into::into)
        .collect()
    };

    for candidate in candidates {
        let mut command = Command::new(&candidate);
        if candidate == "py" {
            command.arg("-3");
        }
        let output = match command.arg("-S").arg("-c").arg(HOST_PATHS_SCRIPT).output() {
            Ok(output) => output,
            Err(err) if err.kind() == std::io::ErrorKind::NotFound && explicit.is_none() => {
                continue;
            }
            Err(err) => {
                return Err(format!(
                    "failed to run {}: {err}",
                    candidate.to_string_lossy()
                ));
            }
        };
        let stderr = String::from_utf8_lossy(&output.stderr);
        if let Some(found) = stderr
            .lines()
            .find_map(|line| line.strip_prefix("PYIB_VERSION_MISMATCH "))
        {
            wrong_version.push(format!(
                "{} is {}",
                candidate.to_string_lossy(),
                found.trim()
            ));
            continue;
        }
        if !output.status.success() {
            return Err(format!(
                "{} failed to locate Python stdlib paths: {}",
                candidate.to_string_lossy(),
                stderr.trim()
            ));
        }
        let parsed: HostPathsJson = serde_json::from_slice(&output.stdout).map_err(|err| {
            format!(
                "invalid stdlib path metadata from {}: {err}",
                candidate.to_string_lossy()
            )
        })?;
        return Ok((
            parsed.stdlib.into_iter().map(PathBuf::from).collect(),
            parsed.site.into_iter().map(PathBuf::from).collect(),
        ));
    }

    if !wrong_version.is_empty() {
        return Err(format!(
            "pyib needs CPython 3.12–3.15 to locate the Python standard library, but found {}. \
             Set PYIB_PYTHON to a supported interpreter or set PYIB_STDLIB_PATH.",
            wrong_version.join(", ")
        ));
    }
    Err(
        "No CPython 3.12–3.15 interpreter found to locate the Python standard library; \
         set PYIB_PYTHON to its executable or set PYIB_STDLIB_PATH"
            .to_owned(),
    )
}

fn env_path_list(var: &str) -> Vec<PathBuf> {
    let Some(raw) = std::env::var_os(var).filter(|v| !v.is_empty()) else {
        return Vec::new();
    };
    std::env::split_paths(&raw)
        .map(|p| if p.as_os_str().is_empty() { PathBuf::from(".") } else { p })
        .collect()
}

/// Expand declarative `.pth` entries (skipping comments and executable `import`
/// lines, matching `python_packages.py`).
fn expand_pth_paths(directories: &[PathBuf]) -> Vec<PathBuf> {
    let mut expanded = Vec::new();
    for dir in directories {
        expanded.push(dir.clone());
        let Ok(entries) = std::fs::read_dir(dir) else {
            continue;
        };
        let mut pth_files: Vec<PathBuf> = entries
            .filter_map(|e| e.ok().map(|e| e.path()))
            .filter(|p| p.extension().is_some_and(|ext| ext == "pth"))
            .collect();
        pth_files.sort();
        for pth in pth_files {
            let Ok(text) = std::fs::read_to_string(&pth) else {
                continue;
            };
            let text = text.strip_prefix('\u{feff}').unwrap_or(&text);
            for line in text.lines() {
                let line = line.trim_end();
                if line.is_empty()
                    || line.starts_with('#')
                    || line.starts_with("import ")
                    || line.starts_with("import\t")
                {
                    continue;
                }
                expanded.push(dir.join(line));
            }
        }
    }
    expanded
}

fn dedup_paths(paths: Vec<PathBuf>) -> Vec<PathBuf> {
    let mut seen = HashSet::new();
    let mut out = Vec::new();
    for path in paths {
        let key = std::fs::canonicalize(&path).unwrap_or_else(|_| path.clone());
        if seen.insert(key) {
            out.push(path);
        }
    }
    out
}

/// Locate an optionally installed pinned CPython 3.12.3 pure-Python stdlib pack
/// (`make stdlib-pack`) for offline zero-Python `PYIB_FRONTEND=source-only` builds.
fn find_cached_stdlib_pack() -> Option<PathBuf> {
    let mut candidates: Vec<PathBuf> = Vec::new();
    if let Some(xdg) = std::env::var_os("XDG_CACHE_HOME").filter(|v| !v.is_empty()) {
        candidates.push(PathBuf::from(xdg).join("pyib/stdlib-3.12.3/Lib"));
    }
    if let Some(home) = std::env::var_os("HOME").filter(|v| !v.is_empty()) {
        candidates.push(PathBuf::from(home).join(".cache/pyib/stdlib-3.12.3/Lib"));
    }
    if let Ok(exe) = std::env::current_exe() {
        if let Some(dir) = exe.parent() {
            candidates.push(dir.join("stdlib/Lib"));
            if let Some(parent) = dir.parent() {
                candidates.push(parent.join("share/pyib/stdlib/Lib"));
            }
        }
    }
    candidates
        .into_iter()
        .find(|dir| dir.is_dir() && dir.join("colorsys.py").is_file())
}

enum DirHit {
    Source {
        path: PathBuf,
        is_package: bool,
        search_dirs: Vec<PathBuf>,
    },
    Binary(PathBuf),
    Sourceless(PathBuf),
    NamespaceDir(PathBuf),
}

fn is_binary_extension_name(file_name: &str, module_part: &str) -> bool {
    let Some(rest) = file_name.strip_prefix(module_part) else {
        return false;
    };
    if !rest.starts_with('.') {
        return false;
    }
    rest == ".so" || rest == ".pyd" || rest.ends_with(".so") || rest.ends_with(".pyd")
}

/// Case-sensitive check for a single `part` inside one directory `dir`.
fn inspect_dir(dir: &Path, part: &str) -> Option<DirHit> {
    let entries = std::fs::read_dir(dir).ok()?;
    let py_name = format!("{part}.py");
    let pyc_name = format!("{part}.pyc");
    let mut subdir: Option<PathBuf> = None;
    let mut py_file: Option<PathBuf> = None;
    let mut binary_file: Option<PathBuf> = None;
    let mut pyc_file: Option<PathBuf> = None;

    for entry in entries.flatten() {
        let name = entry.file_name();
        let Some(name_str) = name.to_str() else {
            continue;
        };
        let path = entry.path();
        if name_str == part && path.is_dir() {
            subdir = Some(path);
        } else if name_str == py_name && path.is_file() {
            py_file = Some(path);
        } else if is_binary_extension_name(name_str, part) && path.is_file() {
            if binary_file.is_none() {
                binary_file = Some(path);
            }
        } else if name_str == pyc_name && path.is_file() {
            pyc_file = Some(path);
        }
    }

    if let Some(pkg_dir) = subdir {
        // Case-sensitive check for `__init__.py` or `__init__.pyc` inside `pkg_dir`.
        if let Ok(sub_entries) = std::fs::read_dir(&pkg_dir) {
            let mut init_py = None;
            let mut init_pyc = None;
            for entry in sub_entries.flatten() {
                let name = entry.file_name();
                if name == "__init__.py" && entry.path().is_file() {
                    init_py = Some(entry.path());
                } else if name == "__init__.pyc" && entry.path().is_file() {
                    init_pyc = Some(entry.path());
                }
            }
            if let Some(init) = init_py {
                return Some(DirHit::Source {
                    path: init,
                    is_package: true,
                    search_dirs: vec![pkg_dir],
                });
            }
            if let Some(pyc) = init_pyc {
                return Some(DirHit::Sourceless(pyc));
            }
        }
        // A regular `.py` / binary module beats a namespace directory in the same root.
        if let Some(file) = py_file {
            return Some(DirHit::Source {
                path: file,
                is_package: false,
                search_dirs: Vec::new(),
            });
        }
        if let Some(ext) = binary_file {
            return Some(DirHit::Binary(ext));
        }
        if let Some(pyc) = pyc_file {
            return Some(DirHit::Sourceless(pyc));
        }
        return Some(DirHit::NamespaceDir(pkg_dir));
    }

    if let Some(file) = py_file {
        return Some(DirHit::Source {
            path: file,
            is_package: false,
            search_dirs: Vec::new(),
        });
    }
    if let Some(ext) = binary_file {
        return Some(DirHit::Binary(ext));
    }
    if let Some(pyc) = pyc_file {
        return Some(DirHit::Sourceless(pyc));
    }
    None
}

fn search_dirs_for(part: &str, dirs: &[PathBuf]) -> Located {
    let mut ns_dirs = Vec::new();
    for dir in dirs {
        match inspect_dir(dir, part) {
            Some(DirHit::Source {
                path,
                is_package,
                search_dirs,
            }) => {
                return Located::Source {
                    path,
                    is_package,
                    search_dirs,
                };
            }
            Some(DirHit::Binary(path)) => return Located::Binary(path),
            Some(DirHit::Sourceless(path)) => return Located::Sourceless(path),
            Some(DirHit::NamespaceDir(dir)) => ns_dirs.push(dir),
            None => {}
        }
    }
    if !ns_dirs.is_empty() {
        Located::Namespace {
            search_dirs: ns_dirs,
        }
    } else {
        Located::Missing
    }
}

pub(super) struct ModuleResolver {
    root: PathBuf,
    native_modules: HashSet<String>,
    builtin_members: HashSet<String>,
    override_paths: Vec<PathBuf>,
    explicit_stdlib: Option<Vec<PathBuf>>,
    stdlib_roots: Vec<PathBuf>,
    host_paths: Option<Result<Vec<PathBuf>, String>>,
    local_cache: HashMap<String, Located>,
    full_cache: HashMap<String, Located>,
}

impl ModuleResolver {
    pub(super) fn new(root: &Path) -> Self {
        let root = if root.as_os_str().is_empty() {
            PathBuf::from(".")
        } else {
            root.to_path_buf()
        };
        let native_modules = crate::compiler::builtin_module_names()
            .into_iter()
            .map(str::to_owned)
            .collect();
        let builtin_members = crate::compiler::builtin_member_shapes()
            .into_keys()
            .collect();
        let mut raw_overrides = env_path_list("PYIB_PACKAGE_PATH");
        raw_overrides.extend(env_path_list("PYTHONPATH"));
        let override_paths = dedup_paths(expand_pth_paths(&raw_overrides));
        let explicit_stdlib = {
            let paths = env_path_list("PYIB_STDLIB_PATH");
            if paths.is_empty() {
                None
            } else {
                Some(dedup_paths(paths))
            }
        };
        Self {
            root,
            native_modules,
            builtin_members,
            override_paths,
            explicit_stdlib,
            stdlib_roots: Vec::new(),
            host_paths: None,
            local_cache: HashMap::new(),
            full_cache: HashMap::new(),
        }
    }

    #[cfg(test)]
    fn with_paths(
        root: PathBuf,
        native_modules: HashSet<String>,
        override_paths: Vec<PathBuf>,
        stdlib_paths: Vec<PathBuf>,
        site_paths: Vec<PathBuf>,
    ) -> Self {
        let stdlib_roots = dedup_paths(stdlib_paths);
        let mut combined = stdlib_roots.clone();
        combined.extend(expand_pth_paths(&site_paths));
        Self {
            root,
            native_modules,
            builtin_members: HashSet::new(),
            override_paths: dedup_paths(expand_pth_paths(&override_paths)),
            explicit_stdlib: None,
            stdlib_roots,
            host_paths: Some(Ok(dedup_paths(combined))),
            local_cache: HashMap::new(),
            full_cache: HashMap::new(),
        }
    }

    pub(super) fn root(&self) -> &Path {
        &self.root
    }

    pub(super) fn is_stdlib_source(&self, path: Option<&Path>) -> bool {
        let Some(path) = path else { return false };
        let canonical = std::fs::canonicalize(path).unwrap_or_else(|_| path.to_path_buf());
        let check = |roots: &[PathBuf]| {
            roots.iter().any(|root| {
                let croot = std::fs::canonicalize(root).unwrap_or_else(|_| root.clone());
                canonical.starts_with(&croot) || path.starts_with(root)
            })
        };
        if let Some(ref explicit) = self.explicit_stdlib {
            return check(explicit);
        }
        check(&self.stdlib_roots)
    }

    pub(super) fn is_known_builtin_member(&self, qualified: &str) -> bool {
        self.builtin_members.contains(qualified)
    }

    /// Whether `parent` is a native builtin single-file module (never a package
    /// with submodules on disk, and not locally shadowed in `self.root`).
    /// Speculative `from <parent> import <attr>` lookups skip probing stdlib
    /// for these so `source-only` stays Python-free for `from enum import Enum`,
    /// `from abc import ABC`, `from typing import ...`, `from __future__ import ...`.
    pub(super) fn is_native_single_file_module(&mut self, parent: &str) -> bool {
        const NATIVE_PACKAGES: &[&str] = &[
            "collections",
            "urllib",
            "tkinter",
            "numpy",
            "safetensors",
        ];
        if !self.native_modules.contains(parent) {
            return false;
        }
        let root = parent.split('.').next().unwrap_or(parent);
        if NATIVE_PACKAGES.contains(&root) {
            return false;
        }
        matches!(self.locate_local_regular(parent), Located::Missing)
    }

    fn external_search_paths(&mut self) -> Result<Vec<PathBuf>, String> {
        let mut paths = vec![self.root.clone()];
        paths.extend(self.override_paths.iter().cloned());
        if let Some(ref stdlib) = self.explicit_stdlib {
            // Explicit PYIB_STDLIB_PATH keeps source-only completely offline.
            paths.extend(stdlib.iter().cloned());
            return Ok(dedup_paths(paths));
        }
        let prefer_pack = std::env::var_os("PYIB_STDLIB_PACK").is_some_and(|v| v == "1")
            || std::env::var_os("PYIB_OFFLINE").is_some_and(|v| v == "1");
        if prefer_pack {
            if let Some(pack) = find_cached_stdlib_pack() {
                paths.push(pack);
                return Ok(dedup_paths(paths));
            }
        }
        if self.host_paths.is_none() {
            self.host_paths = Some(match probe_host_python_paths() {
                Ok((stdlib, site)) => {
                    self.stdlib_roots = dedup_paths(stdlib.clone());
                    let mut combined = stdlib;
                    combined.extend(expand_pth_paths(&site));
                    Ok(dedup_paths(combined))
                }
                Err(err) => {
                    // Offline zero-Python fallback: only when PYIB_PYTHON was
                    // NOT explicitly requested and no wrong-version interpreter
                    // tripped the 3.12–3.15 version fence.
                    let explicit_python = std::env::var_os("PYIB_PYTHON")
                        .is_some_and(|v| !v.is_empty());
                    let version_fenced = err.contains("3.12") || err.contains("version");
                    if !explicit_python && !version_fenced {
                        if let Some(pack) = find_cached_stdlib_pack() {
                            self.stdlib_roots = vec![pack.clone()];
                            Ok(vec![pack])
                        } else {
                            Err(err)
                        }
                    } else {
                        Err(err)
                    }
                }
            });
        }
        match self.host_paths.as_ref().expect("initialized above") {
            Ok(host) => {
                paths.extend(host.iter().cloned());
                Ok(dedup_paths(paths))
            }
            Err(err) => Err(err.clone()),
        }
    }

    /// Locate a regular local module/package strictly inside `self.root`
    /// (excluding bare namespace directories, so a local namespace folder never
    /// shadows a native builtin).
    fn locate_local_regular(&mut self, name: &str) -> Located {
        if let Some(cached) = self.local_cache.get(name) {
            return cached.clone();
        }
        let located = match name.rsplit_once('.') {
            Some((parent, child)) => match self.locate_local_regular(parent) {
                Located::Source { search_dirs, .. } if !search_dirs.is_empty() => {
                    match search_dirs_for(child, &search_dirs) {
                        Located::Namespace { .. } => Located::Missing,
                        other => other,
                    }
                }
                _ => Located::Missing,
            },
            None => match search_dirs_for(name, std::slice::from_ref(&self.root)) {
                Located::Namespace { .. } => Located::Missing,
                other => other,
            },
        };
        self.local_cache.insert(name.to_owned(), located.clone());
        located
    }

    /// Locate a module across the full 5-tier search path (ignoring native
    /// exclusion so unregistered submodules of native packages can discover
    /// their parent package's directory on disk).
    fn locate_full(&mut self, name: &str) -> Result<Located, String> {
        if let Some(cached) = self.full_cache.get(name) {
            return Ok(cached.clone());
        }
        let located = match name.rsplit_once('.') {
            Some((parent, child)) => match self.locate_full(parent)? {
                Located::Source { search_dirs, .. } | Located::Namespace { search_dirs }
                    if !search_dirs.is_empty() =>
                {
                    search_dirs_for(child, &search_dirs)
                }
                _ => Located::Missing,
            },
            None => {
                // Fast local check first: avoids probing host Python whenever
                // the module is a regular file/package in the script directory.
                match search_dirs_for(name, std::slice::from_ref(&self.root)) {
                    hit @ (Located::Source { .. }
                    | Located::Binary(_)
                    | Located::Sourceless(_)) => hit,
                    _ => {
                        // Try explicit overrides before spawning host Python.
                        if !self.override_paths.is_empty() {
                            let mut early = vec![self.root.clone()];
                            early.extend(self.override_paths.iter().cloned());
                            match search_dirs_for(name, &early) {
                                hit @ (Located::Source { .. }
                                | Located::Binary(_)
                                | Located::Sourceless(_)) => {
                                    self.full_cache.insert(name.to_owned(), hit.clone());
                                    return Ok(hit);
                                }
                                _ => {}
                            }
                        }
                        let dirs = self.external_search_paths()?;
                        search_dirs_for(name, &dirs)
                    }
                }
            }
        };
        self.full_cache.insert(name.to_owned(), located.clone());
        Ok(located)
    }

    pub(super) fn classify(&mut self, name: &str) -> Result<ModuleKind, String> {
        let located = if self.native_modules.contains(name) {
            match self.locate_local_regular(name) {
                Located::Missing => return Ok(ModuleKind::Native),
                other => other,
            }
        } else if super::virtual_stdlib::lookup(name).is_some() {
            match self.locate_local_regular(name) {
                Located::Missing => return Ok(ModuleKind::Source),
                other => other,
            }
        } else {
            self.locate_full(name)?
        };
        Ok(match located {
            Located::Source { .. } | Located::Namespace { .. } => ModuleKind::Source,
            Located::Binary(_) | Located::Sourceless(_) => ModuleKind::Binary,
            Located::Missing => ModuleKind::Missing,
        })
    }

    pub(super) fn find(&mut self, name: &str) -> Result<Option<FoundSource>, String> {
        let located = if self.native_modules.contains(name) {
            match self.locate_local_regular(name) {
                Located::Missing => return Ok(None),
                other => other,
            }
        } else if super::virtual_stdlib::lookup(name).is_some() {
            match self.locate_local_regular(name) {
                Located::Missing => return Ok(None),
                other => other,
            }
        } else {
            self.locate_full(name)?
        };
        match located {
            Located::Source {
                path, is_package, ..
            } => Ok(Some(FoundSource {
                path: Some(path),
                is_package,
            })),
            Located::Namespace { .. } => Ok(Some(FoundSource {
                path: None,
                is_package: true,
            })),
            Located::Missing => Ok(None),
            Located::Binary(origin) | Located::Sourceless(origin) => Err(format!(
                "cannot compile module '{name}' from '{}': pyib requires Python source or a \
                 native builtin implementation; binary extension modules and \
                 sourceless bytecode are unsupported",
                origin.display()
            )),
        }
    }
}

// ---------------------------------------------------------------------------
// Static AST folding: `TYPE_CHECKING` / `__name__` and `try/except ImportError`
// ---------------------------------------------------------------------------

struct BindingCollector {
    bound: HashSet<String>,
    star_imported: bool,
    type_checking_attr_mutated: HashSet<String>,
}

impl BindingCollector {
    fn collect(body: &[ast::Stmt]) -> Self {
        let mut this = Self {
            bound: HashSet::new(),
            star_imported: false,
            type_checking_attr_mutated: HashSet::new(),
        };
        for stmt in body {
            this.visit_stmt(stmt);
        }
        this
    }
}

impl<'a> Visitor<'a> for BindingCollector {
    fn visit_stmt(&mut self, stmt: &'a ast::Stmt) {
        match stmt {
            ast::Stmt::FunctionDef(s) => {
                self.bound.insert(s.name.to_string());
                for p in s.parameters.iter_non_variadic_params() {
                    self.bound.insert(p.parameter.name.to_string());
                }
                if let Some(p) = &s.parameters.vararg {
                    self.bound.insert(p.name.to_string());
                }
                if let Some(p) = &s.parameters.kwarg {
                    self.bound.insert(p.name.to_string());
                }
            }
            ast::Stmt::ClassDef(s) => {
                self.bound.insert(s.name.to_string());
            }
            ast::Stmt::Import(s) => {
                for alias in &s.names {
                    if alias.name.as_str() != "typing" {
                        let name = alias
                            .asname
                            .as_ref()
                            .map(|n| n.to_string())
                            .unwrap_or_else(|| {
                                alias.name.as_str().split('.').next().unwrap_or("").to_owned()
                            });
                        self.bound.insert(name);
                    }
                }
            }
            ast::Stmt::ImportFrom(s) => {
                let is_typing = s.level == 0
                    && s.module.as_ref().is_some_and(|m| m.as_str() == "typing");
                for alias in &s.names {
                    if alias.name.as_str() == "*" {
                        self.star_imported = true;
                    } else if !(is_typing && alias.name.as_str() == "TYPE_CHECKING") {
                        let name = alias
                            .asname
                            .as_ref()
                            .map(|n| n.to_string())
                            .unwrap_or_else(|| alias.name.to_string());
                        self.bound.insert(name);
                    }
                }
            }
            ast::Stmt::Try(s) => {
                for handler in &s.handlers {
                    let ast::ExceptHandler::ExceptHandler(h) = handler;
                    if let Some(name) = &h.name {
                        self.bound.insert(name.to_string());
                    }
                }
            }
            _ => {}
        }
        ast::visitor::walk_stmt(self, stmt);
    }

    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        match expr {
            ast::Expr::Name(n) if n.ctx != ast::ExprContext::Load => {
                self.bound.insert(n.id.to_string());
            }
            ast::Expr::Attribute(a)
                if a.ctx != ast::ExprContext::Load && a.attr.as_str() == "TYPE_CHECKING" =>
            {
                if let ast::Expr::Name(base) = &*a.value {
                    self.type_checking_attr_mutated.insert(base.id.to_string());
                }
            }
            _ => {}
        }
        ast::visitor::walk_expr(self, expr);
    }
}

/// Fold `if TYPE_CHECKING:` and `if __name__ == "...":` branches before import
/// discovery, mirroring `python_packages.py::erase_type_checking`.
pub(super) fn erase_type_checking<S>(body: &mut S, module: &str)
where
    S: Default + IntoIterator<Item = ast::Stmt> + From<Vec<ast::Stmt>> + std::ops::Deref<Target = [ast::Stmt]>,
{
    let mut flags: HashMap<String, u32> = HashMap::new();
    let mut modules: HashMap<String, u32> = HashMap::new();
    for stmt in body.iter() {
        match stmt {
            ast::Stmt::ImportFrom(s)
                if s.level == 0 && s.module.as_ref().is_some_and(|m| m.as_str() == "typing") =>
            {
                for alias in &s.names {
                    if alias.name.as_str() == "TYPE_CHECKING" {
                        let bound = alias
                            .asname
                            .as_ref()
                            .map(|n| n.to_string())
                            .unwrap_or_else(|| "TYPE_CHECKING".to_owned());
                        flags.insert(bound, s.range().start().to_u32());
                    }
                }
            }
            ast::Stmt::Import(s) => {
                for alias in &s.names {
                    if alias.name.as_str() == "typing" {
                        let bound = alias
                            .asname
                            .as_ref()
                            .map(|n| n.to_string())
                            .unwrap_or_else(|| "typing".to_owned());
                        modules.insert(bound, s.range().start().to_u32());
                    }
                }
            }
            _ => {}
        }
    }
    let collected = BindingCollector::collect(body);
    let mut invalid = collected.bound;
    invalid.extend(collected.type_checking_attr_mutated);
    if collected.star_imported {
        invalid.extend(flags.keys().cloned());
        invalid.extend(modules.keys().cloned());
        invalid.insert("__name__".to_owned());
    }

    let ctx = TypeCheckFold {
        module,
        flags,
        modules,
        invalid,
    };
    *body = S::from(ctx.fold_stmts(std::mem::take(body)));
}

struct TypeCheckFold<'a> {
    module: &'a str,
    flags: HashMap<String, u32>,
    modules: HashMap<String, u32>,
    invalid: HashSet<String>,
}

impl TypeCheckFold<'_> {
    fn eval_guard(&self, expr: &ast::Expr) -> Option<bool> {
        match expr {
            ast::Expr::Compare(c) if c.ops.len() == 1 && !self.invalid.contains("__name__") => {
                let op = c.ops[0];
                if !matches!(op, ast::CmpOp::Eq | ast::CmpOp::NotEq) {
                    return None;
                }
                let (left, right) = (&*c.left, &c.comparators[0]);
                let (name_expr, str_expr) = match (left, right) {
                    (ast::Expr::Name(n), ast::Expr::StringLiteral(s)) => (n, s),
                    (ast::Expr::StringLiteral(s), ast::Expr::Name(n)) => (n, s),
                    _ => return None,
                };
                if name_expr.id.as_str() == "__name__" {
                    let equal = self.module == str_expr.value.to_str();
                    return Some(if op == ast::CmpOp::Eq { equal } else { !equal });
                }
                None
            }
            ast::Expr::Name(n) => {
                let id = n.id.as_str();
                if let Some(&pos) = self.flags.get(id) {
                    if !self.invalid.contains(id) && n.range().start().to_u32() > pos {
                        return Some(false);
                    }
                }
                None
            }
            ast::Expr::Attribute(a) if a.attr.as_str() == "TYPE_CHECKING" => {
                if let ast::Expr::Name(base) = &*a.value {
                    let id = base.id.as_str();
                    if let Some(&pos) = self.modules.get(id) {
                        if !self.invalid.contains(id) && a.range().start().to_u32() > pos {
                            return Some(false);
                        }
                    }
                }
                None
            }
            ast::Expr::UnaryOp(u) if u.op == ast::UnaryOp::Not => {
                self.eval_guard(&u.operand).map(|v| !v)
            }
            _ => None,
        }
    }

    fn fold_stmts(&self, stmts: impl IntoIterator<Item = ast::Stmt>) -> Vec<ast::Stmt> {
        let mut out = Vec::new();
        for stmt in stmts {
            match stmt {
                ast::Stmt::If(mut s) => {
                    if let Some(taken) = self.eval_guard(&s.test) {
                        if taken {
                            out.extend(self.fold_stmts(s.body));
                        } else if !s.elif_else_clauses.is_empty() {
                            let mut clauses = s.elif_else_clauses.into_iter();
                            let first = clauses.next().unwrap();
                            if let Some(test) = first.test {
                                s.test = Box::new(test);
                                s.body = first.body;
                                s.elif_else_clauses = clauses.collect();
                                out.extend(self.fold_stmts(vec![ast::Stmt::If(s)]));
                            } else {
                                out.extend(self.fold_stmts(first.body));
                            }
                        }
                    } else {
                        s.body = self.fold_stmts(s.body).into();
                        for clause in &mut s.elif_else_clauses {
                            clause.body = self.fold_stmts(std::mem::take(&mut clause.body)).into();
                        }
                        out.push(ast::Stmt::If(s));
                    }
                }
                ast::Stmt::FunctionDef(mut s) => {
                    s.body = self.fold_stmts(s.body).into();
                    out.push(ast::Stmt::FunctionDef(s));
                }
                ast::Stmt::ClassDef(mut s) => {
                    s.body = self.fold_stmts(s.body).into();
                    out.push(ast::Stmt::ClassDef(s));
                }
                ast::Stmt::For(mut s) => {
                    s.body = self.fold_stmts(s.body).into();
                    s.orelse = self.fold_stmts(s.orelse).into();
                    out.push(ast::Stmt::For(s));
                }
                ast::Stmt::While(mut s) => {
                    s.body = self.fold_stmts(s.body).into();
                    s.orelse = self.fold_stmts(s.orelse).into();
                    out.push(ast::Stmt::While(s));
                }
                ast::Stmt::With(mut s) => {
                    s.body = self.fold_stmts(s.body).into();
                    out.push(ast::Stmt::With(s));
                }
                ast::Stmt::Try(mut s) => {
                    s.body = self.fold_stmts(s.body).into();
                    for handler in &mut s.handlers {
                        let ast::ExceptHandler::ExceptHandler(h) = handler;
                        h.body = self.fold_stmts(std::mem::take(&mut h.body)).into();
                    }
                    s.orelse = self.fold_stmts(s.orelse).into();
                    s.finalbody = self.fold_stmts(s.finalbody).into();
                    out.push(ast::Stmt::Try(s));
                }
                other => out.push(other),
            }
        }
        out
    }
}

struct NameSearch<'a> {
    target: &'a str,
    found: bool,
}

impl<'a> Visitor<'a> for NameSearch<'_> {
    fn visit_expr(&mut self, expr: &'a ast::Expr) {
        if self.found {
            return;
        }
        if let ast::Expr::Name(n) = expr {
            if n.id.as_str() == self.target {
                self.found = true;
                return;
            }
        }
        ast::visitor::walk_expr(self, expr);
    }
}

fn uses_name(stmts: &[ast::Stmt], target: &str) -> bool {
    let mut search = NameSearch {
        target,
        found: false,
    };
    for stmt in stmts {
        search.visit_stmt(stmt);
        if search.found {
            return true;
        }
    }
    false
}

fn catches_import_error(expr: &ast::Expr, shadowed: &HashSet<String>) -> bool {
    match expr {
        ast::Expr::Name(n) => {
            matches!(n.id.as_str(), "ImportError" | "ModuleNotFoundError")
                && !shadowed.contains(n.id.as_str())
        }
        ast::Expr::Tuple(t) => t.elts.iter().any(|e| catches_import_error(e, shadowed)),
        _ => false,
    }
}

fn ancestors_available(fullname: &str, resolver: &mut ModuleResolver) -> Result<bool, String> {
    let parts: Vec<&str> = fullname.split('.').collect();
    for depth in 1..=parts.len() {
        let ancestor = parts[..depth].join(".");
        if matches!(
            resolver.classify(&ancestor)?,
            ModuleKind::Binary | ModuleKind::Missing
        ) {
            return Ok(false);
        }
    }
    Ok(true)
}

fn import_fails(
    stmt: &ast::Stmt,
    module: &str,
    is_package: bool,
    resolver: &mut ModuleResolver,
) -> Result<bool, String> {
    match stmt {
        ast::Stmt::Import(s) => {
            for alias in &s.names {
                if !ancestors_available(alias.name.as_str(), resolver)? {
                    return Ok(true);
                }
            }
            Ok(false)
        }
        ast::Stmt::ImportFrom(s) => {
            let base = if s.level == 0 {
                let target = s.module.as_ref().map(|m| m.as_str()).unwrap_or("");
                if target.is_empty() || !ancestors_available(target, resolver)? {
                    return Ok(true);
                }
                target.to_owned()
            } else {
                let mut parts: Vec<&str> = if module == "__main__" {
                    Vec::new()
                } else {
                    module.split('.').collect()
                };
                if !is_package {
                    parts.pop();
                }
                let drop = (s.level - 1) as usize;
                if parts.is_empty() || drop >= parts.len() {
                    return Ok(true);
                }
                let prefix = parts[..parts.len() - drop].join(".");
                let base = match &s.module {
                    Some(m) if !m.as_str().is_empty() => format!("{prefix}.{}", m.as_str()),
                    _ => prefix,
                };
                if !ancestors_available(&base, resolver)? {
                    return Ok(true);
                }
                base
            };
            let base_is_native = resolver.classify(&base)? == ModuleKind::Native;
            for alias in &s.names {
                if alias.name.as_str() == "*" {
                    continue;
                }
                let sub = format!("{base}.{}", alias.name.as_str());
                if resolver.is_known_builtin_member(&sub) {
                    continue;
                }
                if base_is_native
                    && crate::compiler::is_authoritative_native_module(&base)
                    && resolver.is_native_single_file_module(&base)
                {
                    return Ok(true);
                }
                if resolver.is_native_single_file_module(&base) {
                    continue;
                }
                if resolver.classify(&sub)? == ModuleKind::Binary {
                    return Ok(true);
                }
            }
            Ok(false)
        }
        _ => Ok(false),
    }
}

fn import_succeeds_statically(
    stmt: &ast::Stmt,
    resolver: &mut ModuleResolver,
) -> Result<bool, String> {
    match stmt {
        ast::Stmt::Import(s) => {
            for alias in &s.names {
                let name = alias.name.as_str();
                if resolver.classify(name)? != ModuleKind::Native
                    || !crate::compiler::is_authoritative_native_module(name)
                {
                    return Ok(false);
                }
            }
            Ok(true)
        }
        ast::Stmt::ImportFrom(s) if s.level == 0 => {
            let Some(base) = s.module.as_ref().map(|m| m.as_str()) else {
                return Ok(false);
            };
            if resolver.classify(base)? != ModuleKind::Native
                || !crate::compiler::is_authoritative_native_module(base)
            {
                return Ok(false);
            }
            for alias in &s.names {
                if alias.name.as_str() == "*" {
                    return Ok(false);
                }
                let sub = format!("{base}.{}", alias.name.as_str());
                if !resolver.is_known_builtin_member(&sub) {
                    return Ok(false);
                }
            }
            Ok(true)
        }
        _ => Ok(false),
    }
}

/// Statically fold `try/except (ImportError, ModuleNotFoundError)` blocks whose
/// direct import resolves to an unavailable module or binary extension.
pub(super) fn fold_import_errors<S>(
    body: &mut S,
    module: &str,
    is_package: bool,
    resolver: &mut ModuleResolver,
) -> Result<(), String>
where
    S: Default + IntoIterator<Item = ast::Stmt> + From<Vec<ast::Stmt>> + std::ops::Deref<Target = [ast::Stmt]>,
{
    let shadowed = BindingCollector::collect(body).bound;
    let folded = fold_try_stmts(
        std::mem::take(body),
        module,
        is_package,
        &shadowed,
        resolver,
    )?;
    *body = S::from(folded);
    Ok(())
}

fn fold_try_stmts(
    stmts: impl IntoIterator<Item = ast::Stmt>,
    module: &str,
    is_package: bool,
    shadowed: &HashSet<String>,
    resolver: &mut ModuleResolver,
) -> Result<Vec<ast::Stmt>, String> {
    let mut out = Vec::new();
    for stmt in stmts {
        match stmt {
            ast::Stmt::Try(mut s) => {
                let matching_index = s.handlers.iter().position(|handler| {
                    let ast::ExceptHandler::ExceptHandler(h) = handler;
                    h.type_
                        .as_deref()
                        .is_some_and(|ty| catches_import_error(ty, shadowed))
                });
                let can_fold_handler = matching_index.and_then(|idx| {
                    let ast::ExceptHandler::ExceptHandler(h) = &s.handlers[idx];
                    if h.name
                        .as_ref()
                        .is_some_and(|name| uses_name(&h.body, name.as_str()))
                    {
                        None
                    } else {
                        Some(idx)
                    }
                });

                let mut failing_index = None;
                if can_fold_handler.is_some() {
                    for (idx, inner) in s.body.iter().enumerate() {
                        if import_fails(inner, module, is_package, resolver)? {
                            failing_index = Some(idx);
                            break;
                        }
                    }
                }
                if failing_index.is_none() && matching_index.is_some() && !s.body.is_empty() {
                    let mut all_succeed = true;
                    for inner in &s.body {
                        if !import_succeeds_statically(inner, resolver)? {
                            all_succeed = false;
                            break;
                        }
                    }
                    if all_succeed {
                        let mut combined = s.body;
                        combined.extend(s.orelse);
                        combined.extend(fold_try_stmts(
                            s.finalbody,
                            module,
                            is_package,
                            shadowed,
                            resolver,
                        )?);
                        out.extend(combined);
                        continue;
                    }
                }

                if let (Some(handler_idx), Some(fail_idx)) = (can_fold_handler, failing_index) {
                    if fail_idx == 0 || handler_idx == 0 {
                        let prefix: Vec<ast::Stmt> =
                            std::mem::take(&mut s.body).into_iter().take(fail_idx).collect();
                        let ast::ExceptHandler::ExceptHandler(matched) =
                            s.handlers.swap_remove(handler_idx);
                        let mut combined =
                            fold_try_stmts(prefix, module, is_package, shadowed, resolver)?;
                        combined.extend(fold_try_stmts(
                            matched.body,
                            module,
                            is_package,
                            shadowed,
                            resolver,
                        )?);
                        if !s.finalbody.is_empty() {
                            s.body = combined.into();
                            s.handlers.clear();
                            s.orelse.clear();
                            s.finalbody = fold_try_stmts(
                                s.finalbody,
                                module,
                                is_package,
                                shadowed,
                                resolver,
                            )?
                            .into();
                            out.push(ast::Stmt::Try(s));
                        } else {
                            out.extend(combined);
                        }
                        continue;
                    }
                }

                s.body = fold_try_stmts(s.body, module, is_package, shadowed, resolver)?.into();
                for handler in &mut s.handlers {
                    let ast::ExceptHandler::ExceptHandler(h) = handler;
                    h.body = fold_try_stmts(
                        std::mem::take(&mut h.body),
                        module,
                        is_package,
                        shadowed,
                        resolver,
                    )?
                    .into();
                }
                s.orelse =
                    fold_try_stmts(s.orelse, module, is_package, shadowed, resolver)?.into();
                s.finalbody =
                    fold_try_stmts(s.finalbody, module, is_package, shadowed, resolver)?.into();
                out.push(ast::Stmt::Try(s));
            }
            ast::Stmt::FunctionDef(mut s) => {
                s.body = fold_try_stmts(s.body, module, is_package, shadowed, resolver)?.into();
                out.push(ast::Stmt::FunctionDef(s));
            }
            ast::Stmt::ClassDef(mut s) => {
                s.body = fold_try_stmts(s.body, module, is_package, shadowed, resolver)?.into();
                out.push(ast::Stmt::ClassDef(s));
            }
            ast::Stmt::If(mut s) => {
                s.body = fold_try_stmts(s.body, module, is_package, shadowed, resolver)?.into();
                for clause in &mut s.elif_else_clauses {
                    clause.body = fold_try_stmts(
                        std::mem::take(&mut clause.body),
                        module,
                        is_package,
                        shadowed,
                        resolver,
                    )?
                    .into();
                }
                out.push(ast::Stmt::If(s));
            }
            ast::Stmt::For(mut s) => {
                s.body = fold_try_stmts(s.body, module, is_package, shadowed, resolver)?.into();
                s.orelse =
                    fold_try_stmts(s.orelse, module, is_package, shadowed, resolver)?.into();
                out.push(ast::Stmt::For(s));
            }
            ast::Stmt::While(mut s) => {
                s.body = fold_try_stmts(s.body, module, is_package, shadowed, resolver)?.into();
                s.orelse =
                    fold_try_stmts(s.orelse, module, is_package, shadowed, resolver)?.into();
                out.push(ast::Stmt::While(s));
            }
            ast::Stmt::With(mut s) => {
                s.body = fold_try_stmts(s.body, module, is_package, shadowed, resolver)?.into();
                out.push(ast::Stmt::With(s));
            }
            other => out.push(other),
        }
    }
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use std::time::{SystemTime, UNIX_EPOCH};

    fn temp_dir(label: &str) -> PathBuf {
        let stamp = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        let dir = std::env::temp_dir().join(format!(
            "pyib-src-modules-{label}-{}-{stamp}",
            std::process::id()
        ));
        fs::create_dir_all(&dir).unwrap();
        dir
    }

    fn write_file(path: &Path, content: &str) {
        if let Some(parent) = path.parent() {
            fs::create_dir_all(parent).unwrap();
        }
        fs::write(path, content).unwrap();
    }

    #[test]
    fn five_tier_precedence_and_partially_native_submodules() {
        let base = temp_dir("precedence");
        let local = base.join("local");
        let overrides = base.join("overrides");
        let stdlib = base.join("stdlib");
        let site = base.join("site");
        fs::create_dir_all(&local).unwrap();

        write_file(&local.join("math.py"), "x = 1\n");
        write_file(&overrides.join("override_mod.py"), "x = 'override'\n");
        write_file(&stdlib.join("override_mod.py"), "x = 'stdlib'\n");
        write_file(&stdlib.join("pure_mod.py"), "x = 'stdlib'\n");
        write_file(&site.join("pure_mod.py"), "x = 'site'\n");
        write_file(&site.join("site_only.py"), "x = 'site'\n");
        write_file(&stdlib.join("collections/__init__.py"), "x = 'native'\n");
        write_file(&stdlib.join("collections/abc.py"), "x = 'abc'\n");
        write_file(&overrides.join("_ext.so"), "");

        let native: HashSet<String> = ["math", "collections", "urllib", "urllib.parse"]
            .into_iter()
            .map(str::to_owned)
            .collect();
        let mut resolver = ModuleResolver::with_paths(
            local.clone(),
            native,
            vec![overrides.clone()],
            vec![stdlib.clone()],
            vec![site.clone()],
        );

        // 1. Local overrides native.
        assert_eq!(
            resolver.find("math").unwrap(),
            Some(FoundSource {
                path: Some(local.join("math.py")),
                is_package: false,
            })
        );
        // 2. Native wins over stdlib for exact name, while unregistered submodule resolves.
        assert_eq!(resolver.find("collections").unwrap(), None);
        assert_eq!(resolver.classify("collections").unwrap(), ModuleKind::Native);
        assert_eq!(
            resolver.find("collections.abc").unwrap(),
            Some(FoundSource {
                path: Some(stdlib.join("collections/abc.py")),
                is_package: false,
            })
        );
        // 3. Override dir beats stdlib.
        assert_eq!(
            resolver.find("override_mod").unwrap(),
            Some(FoundSource {
                path: Some(overrides.join("override_mod.py")),
                is_package: false,
            })
        );
        // 4. Stdlib beats site-packages.
        assert_eq!(
            resolver.find("pure_mod").unwrap(),
            Some(FoundSource {
                path: Some(stdlib.join("pure_mod.py")),
                is_package: false,
            })
        );
        // 5. Site-packages fallback works.
        assert_eq!(
            resolver.find("site_only").unwrap(),
            Some(FoundSource {
                path: Some(site.join("site_only.py")),
                is_package: false,
            })
        );
        // Binary extension is classified as Binary and rejected by `find`.
        assert_eq!(resolver.classify("_ext").unwrap(), ModuleKind::Binary);
        assert!(resolver.find("_ext").unwrap_err().contains("binary extension"));

        let _ = fs::remove_dir_all(&base);
    }

    #[test]
    fn folds_optional_c_accelerator_and_type_checking_in_source_ast() {
        let base = temp_dir("fold");
        let local = base.join("local");
        let stdlib = base.join("stdlib");
        fs::create_dir_all(&local).unwrap();
        write_file(&stdlib.join("_ext.so"), "");

        let native: HashSet<String> = ["collections"].into_iter().map(str::to_owned).collect();
        let mut resolver = ModuleResolver::with_paths(
            local,
            native,
            Vec::new(),
            vec![stdlib],
            Vec::new(),
        );

        let src = super::super::parse::Source::new(
            PathBuf::from("bisect.py"),
            "\
from typing import TYPE_CHECKING
if TYPE_CHECKING:
    import nonexistent_typing_dep
if __name__ == '__main__':
    import nonexistent_demo_dep
def f():
    return 1
try:
    from _bisect import *
except ImportError:
    pass
try:
    import _ext
    mode = 'c'
except ModuleNotFoundError:
    mode = 'py'
try:
    from collections import deque
except ImportError:
    mode = 'bad'
"
            .to_owned(),
        );
        let mut tree = super::super::parse::parse(&src).unwrap();
        fold_import_errors(&mut tree.body, "bisect", false, &mut resolver).unwrap();
        erase_type_checking(&mut tree.body, "bisect");

        // Only the available `collections` try remains; `_bisect`, `_ext`, and
        // dead `TYPE_CHECKING` / `__main__` imports are all gone.
        let mut imports = Vec::new();
        super::super::stack::collect_imports(&tree.body, "bisect", false, &mut imports);
        assert!(imports.iter().any(|t| t.name == "typing"));
        assert!(imports.iter().any(|t| t.name == "collections"));
        assert!(!imports.iter().any(|t| t.name.contains("_bisect")));
        assert!(!imports.iter().any(|t| t.name.contains("_ext")));
        assert!(!imports.iter().any(|t| t.name.contains("nonexistent")));

        let _ = fs::remove_dir_all(&base);
    }
}
