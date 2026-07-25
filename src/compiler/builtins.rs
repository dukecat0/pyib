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
const fn target_platform() -> &'static str {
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
static BUILTIN_STRING_CONSTANTS: &[(&str, &str, &str)] = &[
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
static BUILTIN_STRING_CONSTANTS: &[(&str, &str, &str)] = &[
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

fn builtin_string_constants() -> &'static [(&'static str, &'static str, &'static str)] {
    BUILTIN_STRING_CONSTANTS
}

/// Modules provided natively rather than compiled from source.
fn is_builtin_module(name: &str) -> bool {
    builtin_string_constants()
        .iter()
        .any(|(module, _, _)| *module == name)
}

/// The value of `module.member`, when it is a builtin string constant.
fn builtin_string_constant(module: &str, member: &str) -> Option<&'static str> {
    builtin_string_constants()
        .iter()
        .find(|(candidate, name, _)| *candidate == module && *name == member)
        .map(|(_, _, value)| *value)
}

/// Every builtin constant's text, so the string table can reserve ids for them
/// before any unit is compiled (it is frozen at that point -- see
/// `interned_fold_id`).
fn builtin_constant_texts() -> Vec<&'static str> {
    builtin_string_constants()
        .iter()
        .map(|(_, _, value)| *value)
        .collect()
}

/// Push the value of a builtin constant, or report that the module has no such
/// member that pyib can provide.
fn emit_builtin_constant<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    module: &str,
    member: &str,
) -> Result<(), String> {
    let Some(text) = builtin_string_constant(module, member) else {
        return Err(error_at(
            instruction,
            format!(
                "'{module}.{member}' is not provided by pyib's builtin '{module}' \
                 (only a fixed set of constants is, and members describing a Python \
                 installation are deliberately omitted)"
            ),
        ));
    };
    let id = string_id(state, text)?;
    push_string_id(state, unit, id)
}
