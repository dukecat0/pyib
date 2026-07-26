use super::*;

// Standard-library modules that have no Python source to compile.
//
// `os` and `sys` are not files pyib can read and lower like a local module, so
// their members are provided here and resolved at compile time -- the same way
// `print` resolves to `CallTarget::Print` rather than to a function body.
//
// Only members with a well-defined answer for a *compiled binary* are exposed.
// `sys.prefix` and `sys.path` are deliberately absent: they describe a Python
// installation, and the compiled program has none, so any value would be a
// fabrication. Leaving them out makes the use a named compile error instead.
//
// Values are baked in for the machine pyib is built for, since that is also the
// machine the emitted binary targets. A Linux-built compiler therefore reports
// `sys.platform == "linux"`, and code branching on `win32` is unreachable in
// that binary -- correct for a native compiler, but worth knowing when
// compiling something that switches on the platform.

/// `sys.platform` for the target, matching CPython's spelling.
pub(crate) const fn target_platform() -> &'static str {
    if cfg!(target_os = "windows") {
        "win32"
    } else if cfg!(target_os = "macos") {
        "darwin"
    } else {
        "linux"
    }
}

/// Every string constant a builtin module exposes, as `(module, member, value)`.
///
/// Returned as a flat table because all three lookups the compiler needs --
/// "is this a builtin module", "does it have this member", and "what is the
/// value" -- are answered by scanning it, and it stays small.
#[cfg(target_os = "windows")]
pub(crate) static BUILTIN_STRING_CONSTANTS: &[(&str, &str, &str)] = &[
    ("os", "sep", "\\"),
    ("os", "altsep", "/"),
    ("os", "pathsep", ";"),
    ("os", "linesep", "\r\n"),
    ("os", "curdir", "."),
    ("os", "pardir", ".."),
    ("os", "extsep", "."),
    ("os", "devnull", "nul"),
    ("os", "name", "nt"),
    ("sys", "platform", target_platform()),
];

#[cfg(not(target_os = "windows"))]
pub(crate) static BUILTIN_STRING_CONSTANTS: &[(&str, &str, &str)] = &[
    ("os", "sep", "/"),
    ("os", "pathsep", ":"),
    ("os", "linesep", "\n"),
    ("os", "curdir", "."),
    ("os", "pardir", ".."),
    ("os", "extsep", "."),
    ("os", "devnull", "/dev/null"),
    ("os", "name", "posix"),
    ("sys", "platform", target_platform()),
];

pub(crate) fn builtin_string_constants() -> &'static [(&'static str, &'static str, &'static str)] {
    BUILTIN_STRING_CONSTANTS
}

/// Functions provided natively, as `(module, member)`.
///
/// POSIX semantics only. `ntpath` differs enough -- drive letters, both
/// separators, `\\?\` prefixes -- that pretending one implementation serves both
/// would produce quietly wrong paths, so a Windows build rejects these instead.
pub(crate) static BUILTIN_FUNCTIONS: &[(&str, &str)] = &[
    ("os", "getenv"),
    ("os", "getuid"),
    ("pathlib", "Path"),
    ("os.path", "expanduser"),
    ("os.path", "join"),
    ("os.path", "basename"),
    ("os.path", "dirname"),
    ("os.path", "normpath"),
];

pub(crate) fn builtin_functions() -> &'static [(&'static str, &'static str)] {
    if cfg!(target_os = "windows") {
        &[]
    } else {
        BUILTIN_FUNCTIONS
    }
}

pub(crate) fn is_builtin_function(module: &str, member: &str) -> bool {
    builtin_functions()
        .iter()
        .any(|(candidate, name)| *candidate == module && *name == member)
}

/// Boolean constants a builtin module exposes, as `(module, member, value)`.
///
/// `typing.TYPE_CHECKING` is the reason this exists. It is `False` at runtime
/// and `True` only to a type checker, so an `if TYPE_CHECKING:` block never
/// executes -- but its body still has to *compile*, and what it holds is
/// imports that exist purely for annotations. Baking in `False` is what makes
/// that block dead rather than a fabrication.
pub(crate) static BUILTIN_BOOL_CONSTANTS: &[(&str, &str, bool)] =
    &[("typing", "TYPE_CHECKING", false)];

/// The value of `module.member`, when it is a builtin boolean constant.
pub(crate) fn builtin_bool_constant(module: &str, member: &str) -> Option<bool> {
    BUILTIN_BOOL_CONSTANTS
        .iter()
        .find(|(candidate, name, _)| *candidate == module && *name == member)
        .map(|(_, _, value)| *value)
}

/// Modules that exist so an import of them succeeds, but that provide no values.
///
/// Real libraries import these for reasons that vanish at runtime: `__future__`
/// is a compiler directive, and `typing` and `abc` are named mostly in
/// annotations, which `from __future__ import annotations` turns into strings
/// that are never evaluated. Importing one binds the name; *reading* it is
/// still an error, since pyib has no value to give -- except for the members
/// listed in the constant tables above, and for a class base, which is
/// discarded rather than used (see `collect_classes`, which lets a class
/// inherit from something it cannot model and takes no members from it).
pub(crate) static STUB_MODULES: &[&str] = &["__future__", "typing", "abc"];

/// Modules that exist only to hold builtin members, including submodules like
/// `os.path` that are reached by attribute access rather than by import alone.
pub(crate) fn builtin_module_names() -> Vec<&'static str> {
    let mut names: Vec<&'static str> = builtin_string_constants()
        .iter()
        .map(|(module, _, _)| *module)
        .chain(builtin_functions().iter().map(|(module, _)| *module))
        .chain(BUILTIN_BOOL_CONSTANTS.iter().map(|(module, _, _)| *module))
        .chain(STUB_MODULES.iter().copied())
        .collect();
    names.sort_unstable();
    names.dedup();
    names
}

/// Modules provided natively rather than compiled from source.
pub(crate) fn is_builtin_module(name: &str) -> bool {
    builtin_module_names().contains(&name)
}

/// The value of `module.member`, when it is a builtin string constant.
pub(crate) fn builtin_string_constant(module: &str, member: &str) -> Option<&'static str> {
    builtin_string_constants()
        .iter()
        .find(|(candidate, name, _)| *candidate == module && *name == member)
        .map(|(_, _, value)| *value)
}

/// Every string the builtins need interned before any unit is compiled, since
/// the table is frozen at that point (see `interned_fold_id`).
///
/// Two kinds: the constants a program can name, and the literals the builtin
/// *implementations* construct internally. The latter are easy to forget --
/// `normpath` builds `"//"`, which only worked while a test happened to contain
/// that literal itself.
pub(crate) fn builtin_constant_texts() -> Vec<&'static str> {
    let mut texts: Vec<&'static str> = builtin_string_constants()
        .iter()
        .map(|(_, _, value)| *value)
        .collect();
    texts.extend_from_slice(&["", "/", "//", ".", "..", "HOME"]);
    texts.sort_unstable();
    texts.dedup();
    texts
}

/// Bind `module.member`: a nested module, a constant, or a callable.
///
/// Anything not in the tables is an error rather than a fabricated value -- for
/// `os` and `sys` that includes members describing a Python installation, which
/// a compiled binary does not have.
pub(crate) fn emit_builtin_member<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    module: &str,
    member: &str,
) -> Result<(), String> {
    // `os.path` is itself a module, so leave a fresh marker for the attribute
    // load that follows rather than resolving anything yet.
    let nested = format!("{module}.{member}");
    if is_builtin_module(&nested) {
        push_call_target(unit, CallTarget::ModuleRef(nested));
        return Ok(());
    }
    if let Some(text) = builtin_string_constant(module, member) {
        let id = string_id(state, text)?;
        return push_string_id(state, unit, id);
    }
    if let Some(value) = builtin_bool_constant(module, member) {
        return push_bool(
            state,
            unit,
            state.f64_type.const_float(if value { 1.0 } else { 0.0 }),
        );
    }
    if module == "os" && member == "environ" {
        let value = emit_environ_value(state)?;
        return push_value(state, unit, value);
    }
    if is_builtin_function(module, member) {
        push_call_target(unit, CallTarget::Builtin(nested));
        return Ok(());
    }
    let posix_only = cfg!(target_os = "windows") && module.starts_with("os.path");
    Err(error_at(
        instruction,
        if posix_only {
            format!(
                "'{module}.{member}' is only implemented for POSIX targets; \
                 Windows path semantics differ enough that sharing one \
                 implementation would give wrong paths"
            )
        } else {
            format!("'{module}.{member}' is not provided by pyib's builtin '{module}'")
        },
    ))
}
