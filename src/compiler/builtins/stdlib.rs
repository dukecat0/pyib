use super::*;
use std::sync::OnceLock;

// The registry of standard-library modules pyib provides natively.
//
// `os`, `sys`, `pathlib`, `string` and friends are not files pyib can read and
// lower like a local module, so their members are declared here and resolved at
// compile time -- the same way `print` resolves to `CallTarget::Print` rather
// than to a function body.
//
// Everything the compiler needs to know about a stdlib member lives in one row
// of `build_registry`: whether the module exists, whether the member exists,
// what it evaluates to, how many arguments it takes, what tag it returns, which
// runtime tables it needs, and which platforms it works on. Adding a function
// is adding a row and an emitter; nothing else in the compiler has to learn
// about it.
//
// See `DESIGN.md#standard-library` at the repository root for the step-by-step version of that,
// written for someone (or something) adding the next function.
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

/// Emits the code for a stdlib *call*. Arguments arrive already evaluated and
/// already checked against the declared arity, so an emitter may index `args`
/// up to that arity without re-checking. `names` is the trailing keywords, the
/// same slice `emit_path_method` receives for a method call -- an emitter that
/// takes no keywords leaves it unread, and one that does looks its own up by
/// name.
pub(crate) type StdlibCallEmitter = for<'ctx> fn(
    &mut CompilerState<'ctx>,
    &mut UnitState<'ctx>,
    &PyInstruction,
    &[StackValueInfo<'ctx>],
    &[String],
) -> Result<RuntimeValue<'ctx>, String>;

/// Emits a member that is a *value* rather than a constant or a callable --
/// `os.environ`, which is a dict built at startup.
pub(crate) type StdlibValueEmitter =
    for<'ctx> fn(&mut CompilerState<'ctx>) -> Result<RuntimeValue<'ctx>, String>;

/// Which targets a member works on.
///
/// POSIX-only is the honest answer for everything implemented so far: the path
/// functions assume `/`, and `ntpath` differs enough -- drive letters, both
/// separators, `\\?\` prefixes -- that pretending one implementation serves
/// both would produce quietly wrong paths. A Windows build rejects them by
/// name rather than approximating.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Availability {
    Anywhere,
    Posix,
    Windows,
}

impl Availability {
    fn is_available(self) -> bool {
        match self {
            Availability::Anywhere => true,
            Availability::Posix => !cfg!(target_os = "windows"),
            Availability::Windows => cfg!(target_os = "windows"),
        }
    }
}

/// How many arguments a stdlib function accepts.
#[derive(Clone, Copy, Debug)]
pub(crate) enum Arity {
    Exactly(usize),
    Between(usize, usize),
    AtLeast(usize),
}

impl Arity {
    fn accepts(self, count: usize) -> bool {
        match self {
            Arity::Exactly(n) => count == n,
            Arity::Between(low, high) => count >= low && count <= high,
            Arity::AtLeast(n) => count >= n,
        }
    }

    fn describe(self) -> String {
        match self {
            Arity::Exactly(0) => "takes no arguments".to_owned(),
            Arity::Exactly(1) => "takes exactly one argument".to_owned(),
            Arity::Exactly(n) => format!("takes exactly {n} arguments"),
            Arity::Between(low, high) => format!("takes between {low} and {high} arguments"),
            Arity::AtLeast(1) => "needs at least one argument".to_owned(),
            Arity::AtLeast(n) => format!("needs at least {n} arguments"),
        }
    }
}

/// What a member evaluates to.
#[derive(Clone, Copy)]
pub(crate) enum MemberKind {
    /// A string constant, interned before compilation like any other literal.
    Text(&'static str),
    /// A boolean constant. `typing.TYPE_CHECKING` is why this exists.
    Bool(bool),
    /// A float constant. `math.pi` is why this exists; `Text` and `Bool` were
    /// the only constant kinds while no module exposed a number.
    Float(f64),
    /// An integer constant. Distinct from `Float` because the tag is what the
    /// printer reads: CPython's `csv.QUOTE_ALL` is `1`, and a float constant
    /// would print as `1.0`. The payload is a double either way -- the split is
    /// of type, not of storage. See `TAG_INT`.
    Integer(i64),
    /// A value built where it is read, rather than a constant. `tag` is what it
    /// evaluates to, which the lattice needs in order to route a method call on
    /// it -- `os.environ.get(...)` is a dict method, and without the tag it is
    /// indistinguishable from a call on an unknown receiver.
    Value {
        tag: Option<u64>,
        emit: StdlibValueEmitter,
    },
    /// A callable. `returns` is the tag every call yields, or `None` when it
    /// depends on the arguments -- `os.getenv` gives back its default, which
    /// may be anything.
    Function {
        arity: Arity,
        returns: Option<u64>,
        emit: StdlibCallEmitter,
    },
}

/// One member of one stdlib module.
#[derive(Clone, Copy)]
pub(crate) struct StdlibMember {
    pub(crate) name: &'static str,
    pub(crate) kind: MemberKind,
    pub(crate) availability: Availability,
    /// The keyword names a call accepts, in addition to its positional
    /// arguments. An empty list means keywords are refused. Checked by the
    /// dispatcher, so a name here that no emitter reads is a silent no-op and
    /// must not happen -- see `csv.reader`'s `delimiter` for the pattern.
    pub(crate) keywords: &'static [&'static str],
    /// The list tables (also used for tuples) must exist before this member is
    /// reached. `scan_list_dict_usage` reads this to decide whether to build
    /// them, and the dispatcher re-checks it rather than writing through dummy
    /// globals.
    pub(crate) needs_lists: bool,
    /// Likewise the dict tables, which `os.environ` and everything reading it
    /// depend on.
    pub(crate) needs_dicts: bool,
}

impl StdlibMember {
    fn is_available(&self) -> bool {
        self.availability.is_available()
    }

    fn posix(mut self) -> Self {
        self.availability = Availability::Posix;
        self
    }

    fn windows(mut self) -> Self {
        self.availability = Availability::Windows;
        self
    }

    pub(super) fn keywords(mut self, names: &'static [&'static str]) -> Self {
        self.keywords = names;
        self
    }

    pub(super) fn with_lists(mut self) -> Self {
        self.needs_lists = true;
        self
    }

    fn with_dicts(mut self) -> Self {
        self.needs_dicts = true;
        self
    }
}

pub(crate) struct StdlibModule {
    pub(crate) name: &'static str,
    pub(crate) members: Vec<StdlibMember>,
}

fn member(name: &'static str, kind: MemberKind) -> StdlibMember {
    StdlibMember {
        name,
        kind,
        availability: Availability::Anywhere,
        keywords: &[],
        needs_lists: false,
        needs_dicts: false,
    }
}

/// A string constant: `os.sep`.
fn text(name: &'static str, value: &'static str) -> StdlibMember {
    member(name, MemberKind::Text(value))
}

/// A boolean constant: `typing.TYPE_CHECKING`.
fn boolean(name: &'static str, value: bool) -> StdlibMember {
    member(name, MemberKind::Bool(value))
}

/// A float constant: `math.pi`.
pub(super) fn number(name: &'static str, value: f64) -> StdlibMember {
    member(name, MemberKind::Float(value))
}

/// An integer constant: `csv.QUOTE_ALL`.
fn integer(name: &'static str, value: i64) -> StdlibMember {
    member(name, MemberKind::Integer(value))
}

/// A value built where it is read: `os.environ`.
pub(super) fn value(name: &'static str, tag: u64, emit: StdlibValueEmitter) -> StdlibMember {
    member(name, MemberKind::Value { tag: Some(tag), emit })
}

/// A function whose result tag is the same for every call.
pub(super) fn function(
    name: &'static str,
    arity: Arity,
    returns: u64,
    emit: StdlibCallEmitter,
) -> StdlibMember {
    member(
        name,
        MemberKind::Function {
            arity,
            returns: Some(returns),
            emit,
        },
    )
}

/// A function whose result tag depends on its arguments, so nothing can be
/// assumed about it at compile time.
fn untagged_function(name: &'static str, arity: Arity, emit: StdlibCallEmitter) -> StdlibMember {
    member(
        name,
        MemberKind::Function {
            arity,
            returns: None,
            emit,
        },
    )
}

fn module(name: &'static str, members: Vec<StdlibMember>) -> StdlibModule {
    StdlibModule { name, members }
}

fn emit_typing_cast<'ctx>(
    _state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _inst: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(args[1].runtime)
}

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

// ---------------------------------------------------------------------------
// The registry itself. One row per member; see DESIGN.md#standard-library before adding to it.
// ---------------------------------------------------------------------------

/// The `readline` surface, present only when the build found readline's
/// headers. Split out rather than inlined into `build_registry` because the
/// whole table has to vanish on a machine without the library: the emitters
/// call runtime functions whose bodies are stubs there, and a member that
/// compiled against a stub would silently do nothing -- exactly the plausible
/// wrong behaviour DESIGN.md#standard-library's rule forbids.
#[cfg(pyib_readline)]
fn readline_members() -> Vec<StdlibMember> {
    vec![
        // CPython 3.13's backend attribute: which library the module wrapped.
        text(
            "backend",
            if cfg!(pyib_readline_editline) {
                "editline"
            } else {
                "readline"
            },
        ),
        untagged_function("parse_and_bind", Arity::Exactly(1), emit_rl_parse_and_bind),
        function(
            "get_line_buffer",
            Arity::Exactly(0),
            TAG_STRING,
            emit_rl_get_line_buffer,
        ),
        untagged_function("insert_text", Arity::Exactly(1), emit_rl_insert_text),
        untagged_function(
            "read_init_file",
            Arity::Between(0, 1),
            emit_rl_read_init_file,
        ),
        untagged_function("redisplay", Arity::Exactly(0), emit_rl_redisplay),
        untagged_function("add_history", Arity::Exactly(1), emit_rl_add_history),
        untagged_function("clear_history", Arity::Exactly(0), emit_rl_clear_history),
        function(
            "get_current_history_length",
            Arity::Exactly(0),
            TAG_INT,
            emit_rl_get_current_history_length,
        ),
        function(
            "get_history_length",
            Arity::Exactly(0),
            TAG_INT,
            emit_rl_get_history_length,
        ),
        function(
            "set_history_length",
            Arity::Exactly(1),
            TAG_NONE,
            emit_rl_set_history_length,
        ),
        function(
            "set_auto_history",
            Arity::Exactly(1),
            TAG_NONE,
            emit_rl_set_auto_history,
        ),
        untagged_function(
            "get_history_item",
            Arity::Exactly(1),
            emit_rl_get_history_item,
        ),
        untagged_function(
            "remove_history_item",
            Arity::Exactly(1),
            emit_rl_remove_history_item,
        ),
        untagged_function(
            "replace_history_item",
            Arity::Exactly(2),
            emit_rl_replace_history_item,
        ),
        untagged_function(
            "read_history_file",
            Arity::Between(0, 1),
            emit_rl_read_history_file,
        ),
        untagged_function(
            "write_history_file",
            Arity::Between(0, 1),
            emit_rl_write_history_file,
        ),
        untagged_function(
            "append_history_file",
            Arity::Between(1, 2),
            emit_rl_append_history_file,
        ),
        untagged_function("set_completer", Arity::Between(0, 1), emit_rl_set_completer),
        untagged_function("get_completer", Arity::Exactly(0), emit_rl_get_completer),
        function(
            "get_completer_delims",
            Arity::Exactly(0),
            TAG_STRING,
            emit_rl_get_completer_delims,
        ),
        untagged_function(
            "set_completer_delims",
            Arity::Exactly(1),
            emit_rl_set_completer_delims,
        ),
        function("get_begidx", Arity::Exactly(0), TAG_INT, emit_rl_get_begidx),
        function("get_endidx", Arity::Exactly(0), TAG_INT, emit_rl_get_endidx),
        function(
            "get_completion_type",
            Arity::Exactly(0),
            TAG_INT,
            emit_rl_get_completion_type,
        ),
        untagged_function(
            "set_startup_hook",
            Arity::Between(0, 1),
            emit_rl_set_startup_hook,
        ),
        untagged_function(
            "set_pre_input_hook",
            Arity::Between(0, 1),
            emit_rl_set_pre_input_hook,
        ),
    ]
}

#[cfg(not(pyib_readline))]
fn readline_members() -> Vec<StdlibMember> {
    Vec::new()
}

fn build_registry() -> Vec<StdlibModule> {
    let windows = cfg!(target_os = "windows");
    vec![
        module(
            "os",
            vec![
                text("sep", if windows { "\\" } else { "/" }),
                // POSIX has no alternative separator (CPython reports `None`),
                // so the member exists only where it has a value.
                text("altsep", "/").windows(),
                text("pathsep", if windows { ";" } else { ":" }),
                text("linesep", if windows { "\r\n" } else { "\n" }),
                text("curdir", "."),
                text("pardir", ".."),
                text("extsep", "."),
                text("devnull", if windows { "nul" } else { "/dev/null" }),
                text("name", if windows { "nt" } else { "posix" }),
                // A real pyib dict, filled from libc's `environ` in `main`
                // before any module body runs.
                value("environ", TAG_DICT, emit_environ_member).with_dicts(),
                // Reads that same dict rather than libc, so a program that
                // assigns to `os.environ` sees its own write -- as it does in
                // CPython, where the assignment calls `setenv`. Returns the
                // default when the name is missing, so the result tag is
                // whatever the caller passed.
                untagged_function("getenv", Arity::Between(1, 2), call_os_getenv)
                    .posix()
                    .with_dicts(),
                function("getuid", Arity::Exactly(0), TAG_FLOAT, emit_getuid).posix(),
                function("getpid", Arity::Exactly(0), TAG_INT, emit_getpid).posix(),
                function("getppid", Arity::Exactly(0), TAG_INT, emit_getppid).posix(),
                function("getgid", Arity::Exactly(0), TAG_INT, emit_getgid).posix(),
                function("getegid", Arity::Exactly(0), TAG_INT, emit_getegid).posix(),
                function("geteuid", Arity::Exactly(0), TAG_INT, emit_geteuid).posix(),
                function("ctermid", Arity::Exactly(0), TAG_STRING, emit_ctermid).posix(),
                function("getlogin", Arity::Exactly(0), TAG_STRING, emit_getlogin).posix(),
                function("strerror", Arity::Exactly(1), TAG_STRING, emit_strerror),
                function("getcwd", Arity::Exactly(0), TAG_STRING, emit_getcwd).posix(),
                function("getcwdb", Arity::Exactly(0), TAG_STRING, emit_getcwd).posix(),
                function("chdir", Arity::Exactly(1), TAG_NONE, emit_chdir).posix(),
                function("mkdir", Arity::Between(1, 2), TAG_NONE, emit_mkdir).posix(),
                function("rmdir", Arity::Exactly(1), TAG_NONE, emit_rmdir).posix(),
                function("remove", Arity::Exactly(1), TAG_NONE, emit_unlink).posix(),
                function("unlink", Arity::Exactly(1), TAG_NONE, emit_unlink).posix(),
                function("rename", Arity::Exactly(2), TAG_NONE, emit_rename).posix(),
                function("replace", Arity::Exactly(2), TAG_NONE, emit_rename).posix(),
                function("chmod", Arity::Exactly(2), TAG_NONE, emit_chmod).posix(),
                function("symlink", Arity::Exactly(2), TAG_NONE, emit_symlink).posix(),
                function("link", Arity::Exactly(2), TAG_NONE, emit_link).posix(),
                function("readlink", Arity::Exactly(1), TAG_STRING, emit_readlink).posix(),
                function("access", Arity::Exactly(2), TAG_BOOL, emit_access).posix(),
                function("cpu_count", Arity::Exactly(0), TAG_INT, emit_cpu_count),
                function("getpriority", Arity::Exactly(2), TAG_INT, emit_getpriority).posix(),
                function("setpriority", Arity::Exactly(3), TAG_NONE, emit_setpriority).posix(),
                integer("PRIO_PROCESS", 0),
                integer("PRIO_PGRP", 1),
                integer("PRIO_USER", 2),
                function("listdir", Arity::Between(0, 1), TAG_LIST, emit_listdir)
                    .posix()
                    .with_lists(),
                function("get_exec_path", Arity::Between(0, 1), TAG_LIST, emit_get_exec_path)
                    .with_lists()
                    .with_dicts(),
                function("fspath", Arity::Exactly(1), TAG_STRING, emit_fspath),
                function("fsencode", Arity::Exactly(1), TAG_STRING, emit_fsencode),
                function("fsdecode", Arity::Exactly(1), TAG_STRING, emit_fsdecode),
                function("putenv", Arity::Exactly(2), TAG_NONE, emit_putenv).with_dicts(),
                function("unsetenv", Arity::Exactly(1), TAG_NONE, emit_unsetenv).with_dicts(),
                untagged_function("getenvb", Arity::Between(1, 2), call_os_getenvb)
                    .posix()
                    .with_dicts(),
                value("environb", TAG_DICT, emit_environ_member).with_dicts(),
                boolean("supports_bytes_environ", true),
                text("defpath", "/bin:/usr/bin"),
                integer("F_OK", 0),
                integer("R_OK", 4),
                integer("W_OK", 2),
                integer("X_OK", 1),
                function("uname", Arity::Exactly(0), TAG_TUPLE, emit_os_uname)
                    .posix()
                    .with_lists(),
                function("times", Arity::Exactly(0), TAG_TUPLE, emit_os_times)
                    .posix()
                    .with_lists(),
                function("getloadavg", Arity::Exactly(0), TAG_TUPLE, emit_os_getloadavg)
                    .posix()
                    .with_lists(),
            ]
            .into_iter()
            .chain(posix_extra_members())
            .collect(),
        ),
        // `numpy`, the v0 subset. The array is pyib's own -- runtime/arrays.c
        // rebuilds it rather than linking numpy. The opt-in C API layer does
        // not yet cover NumPy's extension requirements. What is here is exact
        // and what is not is a named error, which is this file's rule; DESIGN.md
        // *Arrays* has the scope and the argument.
        module("numpy", numpy_members()),
        // `safetensors.numpy.load_file`, natively: the package itself is a
        // Rust extension pyib cannot load, but its file format is a JSON
        // header over raw tensor data -- see runtime/array_bridge.c.
        module("safetensors", Vec::new()),
        module("safetensors.numpy", vec![
            function("load_file", Arity::Exactly(1), TAG_DICT,
                super::numpy::emit_safetensors_load_file).with_dicts(),
        ]),
        module("pyib_capi", vec![
            untagged_function("call", Arity::Between(3, 4), emit_capi_call)
                .posix().with_lists().with_dicts(),
            untagged_function("call_numpy", Arity::Between(3, 5), emit_capi_numpy_call)
                .posix().with_lists().with_dicts(),
        ]),
        // Everything here answers what CPython answers, including the *type*:
        // `sqrt` gives a float and `floor` an int. That distinction is why
        // `math` waited for `TAG_INT` -- without it, `math.floor(2.7)` would
        // have printed `2.0`.
        module(
            "math",
            vec![
                number("pi", std::f64::consts::PI),
                number("e", std::f64::consts::E),
                number("tau", std::f64::consts::TAU),
                number("inf", f64::INFINITY),
                number("nan", f64::NAN),
                function("sqrt", Arity::Exactly(1), TAG_FLOAT, emit_math_sqrt),
                function("sin", Arity::Exactly(1), TAG_FLOAT, emit_math_sin),
                function("cos", Arity::Exactly(1), TAG_FLOAT, emit_math_cos),
                function("exp", Arity::Exactly(1), TAG_FLOAT, emit_math_exp),
                function("log", Arity::Exactly(1), TAG_FLOAT, emit_math_log),
                function("log2", Arity::Exactly(1), TAG_FLOAT, emit_math_log2),
                function("log10", Arity::Exactly(1), TAG_FLOAT, emit_math_log10),
                function("fabs", Arity::Exactly(1), TAG_FLOAT, emit_math_fabs),
                function("pow", Arity::Exactly(2), TAG_FLOAT, emit_math_pow),
                // An int in Python 3, not a float.
                function("floor", Arity::Exactly(1), TAG_INT, emit_math_floor),
                function("ceil", Arity::Exactly(1), TAG_INT, emit_math_ceil),
                function("factorial", Arity::Exactly(1), TAG_INT, emit_math_factorial),
                function("tan", Arity::Exactly(1), TAG_FLOAT, emit_math_tan),
                function("asin", Arity::Exactly(1), TAG_FLOAT, emit_math_asin),
                function("acos", Arity::Exactly(1), TAG_FLOAT, emit_math_acos),
                function("atan", Arity::Exactly(1), TAG_FLOAT, emit_math_atan),
                function("sinh", Arity::Exactly(1), TAG_FLOAT, emit_math_sinh),
                function("cosh", Arity::Exactly(1), TAG_FLOAT, emit_math_cosh),
                function("tanh", Arity::Exactly(1), TAG_FLOAT, emit_math_tanh),
                function("erf", Arity::Exactly(1), TAG_FLOAT, emit_math_erf),
                function("erfc", Arity::Exactly(1), TAG_FLOAT, emit_math_erfc),
                function("log1p", Arity::Exactly(1), TAG_FLOAT, emit_math_log1p),
                function("expm1", Arity::Exactly(1), TAG_FLOAT, emit_math_expm1),
                function("atan2", Arity::Exactly(2), TAG_FLOAT, emit_math_atan2),
                function("hypot", Arity::Exactly(2), TAG_FLOAT, emit_math_hypot),
                function("copysign", Arity::Exactly(2), TAG_FLOAT, emit_math_copysign),
                function("fmod", Arity::Exactly(2), TAG_FLOAT, emit_math_fmod),
                function("trunc", Arity::Exactly(1), TAG_INT, emit_math_trunc),
                function("degrees", Arity::Exactly(1), TAG_FLOAT, emit_math_degrees),
                function("radians", Arity::Exactly(1), TAG_FLOAT, emit_math_radians),
                function("isnan", Arity::Exactly(1), TAG_BOOL, emit_math_isnan),
                function("isinf", Arity::Exactly(1), TAG_BOOL, emit_math_isinf),
                function("isfinite", Arity::Exactly(1), TAG_BOOL, emit_math_isfinite),
                function("isclose", Arity::Exactly(2), TAG_BOOL, emit_math_isclose)
                    .keywords(&["rel_tol", "abs_tol"]),
            ],
        ),
        module(
            "os.path",
            vec![
                function(
                    "expanduser",
                    Arity::Exactly(1),
                    TAG_STRING,
                    call_os_path_expanduser,
                )
                .posix()
                .with_dicts(),
                function("join", Arity::AtLeast(1), TAG_STRING, call_os_path_join)
                    .posix()
                    .with_lists(),
                function(
                    "basename",
                    Arity::Exactly(1),
                    TAG_STRING,
                    call_os_path_basename,
                )
                .posix(),
                function(
                    "dirname",
                    Arity::Exactly(1),
                    TAG_STRING,
                    call_os_path_dirname,
                )
                .posix(),
                function(
                    "normpath",
                    Arity::Exactly(1),
                    TAG_STRING,
                    call_os_path_normpath,
                )
                .posix()
                .with_lists(),
                function("isabs", Arity::Exactly(1), TAG_BOOL, emit_path_isabs).posix(),
                function(
                    "exists",
                    Arity::Exactly(1),
                    TAG_BOOL,
                    emit_path_exists_builtin,
                )
                .posix(),
                function("split", Arity::Exactly(1), TAG_TUPLE, emit_path_split)
                    .posix()
                    .with_lists(),
                function("splitext", Arity::Exactly(1), TAG_TUPLE, emit_path_splitext)
                    .posix()
                    .with_lists(),
                function("abspath", Arity::Exactly(1), TAG_STRING, emit_path_abspath)
                    .posix()
                    .with_lists(),
            ],
        ),
        module(
            "sys",
            vec![
                text("platform", target_platform()),
                // A fresh list of the command-line arguments, rebuilt on each
                // read (runtime/process.c). argv[0] is the compiled binary, not
                // the script name -- the one deliberate divergence, and only
                // visible to a program that prints it.
                value("argv", TAG_LIST, emit_sys_argv_member).with_lists(),
                value("stdout", TAG_WFILE, emit_sys_stdout_member).posix(),
                value("stderr", TAG_WFILE, emit_sys_stderr_member).posix(),
                value("__stdout__", TAG_WFILE, emit_sys_stdout_member).posix(),
                value("__stderr__", TAG_WFILE, emit_sys_stderr_member).posix(),
                value("modules", TAG_DICT, emit_sys_modules_member).with_dicts(),
                function(
                    "get_int_max_str_digits",
                    Arity::Exactly(0),
                    TAG_INT,
                    emit_sys_get_int_max_str_digits,
                ),
            ],
        ),
        // PEP 421 implementation identity: `name == "pyib"` lets upstream
        // CPython-only guards (`@support.cpython_only`, `check_impl_detail()`)
        // distinguish pyib from CPython while matching the 3.12 compatibility
        // baseline metadata.
        module(
            "sys.implementation",
            vec![
                text("name", "pyib"),
                value("cache_tag", TAG_NONE, emit_sys_implementation_cache_tag),
                value("version", TAG_TUPLE, emit_sys_implementation_version).with_lists(),
                integer("hexversion", 0x030c_03f0),
            ],
        ),
        module(
            "time",
            vec![
                function("time", Arity::Exactly(0), TAG_FLOAT, call_time_time).posix(),
                function("monotonic", Arity::Exactly(0), TAG_FLOAT, call_time_monotonic).posix(),
                function("perf_counter", Arity::Exactly(0), TAG_FLOAT, call_time_monotonic).posix(),
                function("sleep", Arity::Exactly(1), TAG_NONE, call_time_sleep).posix(),
            ],
        ),
        module(
            "_thread",
            vec![
                untagged_function("_local", Arity::AtLeast(0), emit_local_base).posix(),
                function("get_ident", Arity::Exactly(0), TAG_INT, call_thread_get_ident).posix(),
                function("start_new_thread", Arity::Exactly(2), TAG_INT, call_thread_start_new_thread).posix().with_lists(),
                function("_lock_new", Arity::Exactly(0), TAG_INT, call_thread_lock_new).posix(),
                function("_lock_acquire", Arity::Exactly(3), TAG_BOOL, call_thread_lock_acquire).posix(),
                function("_lock_release", Arity::Exactly(1), TAG_NONE, call_thread_lock_release).posix(),
                function("_lock_locked", Arity::Exactly(1), TAG_BOOL, call_thread_lock_locked).posix(),
                function("_rlock_new", Arity::Exactly(0), TAG_INT, call_thread_rlock_new).posix(),
                function("_rlock_acquire", Arity::Exactly(3), TAG_BOOL, call_thread_rlock_acquire).posix(),
                function("_rlock_release", Arity::Exactly(1), TAG_NONE, call_thread_rlock_release).posix(),
                function("_rlock_locked", Arity::Exactly(1), TAG_BOOL, call_thread_rlock_locked).posix(),
                number("TIMEOUT_MAX", 9_223_372_036.0),
            ],
        ),
        module(
            "builtins",
            vec![
                function("repr", Arity::Exactly(1), TAG_STRING, call_builtins_repr),
            ],
        ),
        module(
            "_pyib_weakref",
            vec![
                function("_new", Arity::Exactly(1), TAG_INT, call_weakref_new),
                function("_alive", Arity::Exactly(1), TAG_BOOL, call_weakref_alive),
                untagged_function("_get", Arity::Exactly(1), call_weakref_get),
                function("_count", Arity::Exactly(1), TAG_INT, call_weakref_count),
                function("_ids", Arity::Exactly(1), TAG_LIST, call_weakref_ids).with_lists(),
            ],
        ),
        module(
            "random",
            vec![
                function("seed", Arity::Between(0, 1), TAG_NONE, emit_random_seed),
                function("random", Arity::Exactly(0), TAG_FLOAT, emit_random_random),
                function("uniform", Arity::Exactly(2), TAG_FLOAT, emit_random_uniform),
                function("randint", Arity::Exactly(2), TAG_INT, emit_random_randint),
                function("randrange", Arity::Between(1, 3), TAG_INT, emit_random_randrange),
                untagged_function("choice", Arity::Exactly(1), emit_random_choice).with_lists(),
                function("shuffle", Arity::Exactly(1), TAG_NONE, emit_random_shuffle).with_lists(),
                function("sample", Arity::Exactly(2), TAG_LIST, emit_random_sample).with_lists(),
                function("getrandbits", Arity::Exactly(1), TAG_INT, emit_random_getrandbits),
            ],
        ),
        // `statistics`. The arithmetic is CPython's *exactly*: the runtime
        // (runtime/stats.c) computes on rationals and rounds once, as
        // CPython's Fraction-based module does, so `mean([0.1, 0.2, 0.3])`
        // is `0.2` here too and naive summation's `0.20000000000000004`
        // never appears. The tag column is left off where CPython's answer
        // can be int or float depending on the data -- `mean([1, 2, 3])` is
        // the int `2` -- and StatisticsError paths trap naming the
        // function, since pyib has nothing catchable.
        module(
            "statistics",
            vec![
                untagged_function("mean", Arity::Exactly(1), call_stats_mean).with_lists(),
                function("fmean", Arity::Exactly(1), TAG_FLOAT, call_stats_fmean).with_lists(),
                untagged_function("median", Arity::Exactly(1), call_stats_median).with_lists(),
                untagged_function("median_low", Arity::Exactly(1), call_stats_median_low)
                    .with_lists(),
                untagged_function("median_high", Arity::Exactly(1), call_stats_median_high)
                    .with_lists(),
                untagged_function("mode", Arity::Exactly(1), call_stats_mode).with_lists(),
                untagged_function("variance", Arity::Exactly(1), call_stats_variance)
                    .with_lists(),
                untagged_function("pvariance", Arity::Exactly(1), call_stats_pvariance)
                    .with_lists(),
                function("stdev", Arity::Exactly(1), TAG_FLOAT, call_stats_stdev).with_lists(),
                function("pstdev", Arity::Exactly(1), TAG_FLOAT, call_stats_pstdev).with_lists(),
            ],
        ),
        module(
            "pathlib",
            vec![
                function("Path", Arity::AtLeast(1), TAG_PATH, call_pathlib_path)
                    .posix()
                    .with_lists(),
            ],
        ),
        // `csv`. The parsing is runtime/csv.c; see src/compiler/csv_builtins.rs
        // for what is deliberately absent and why -- in short, anything needing
        // a keyword argument, a dialect object, or a catchable exception.
        //
        // `re`, over the Thompson NFA in runtime/regex.c. Linear in the subject
        // with no pattern that makes it worse, which is why it is an engine
        // here rather than a port of CPython's backtracker. The two features
        // backtracking has and this does not -- backreferences and lookaround
        // -- are refused by name rather than approximated.
        //
        // `finditer` is absent for DESIGN.md#standard-library's reason: CPython returns an
        // iterator, and a list would be a different object the moment anything
        // printed it. `findall` covers what `finditer` is used for.
        module(
            "re",
            vec![
                // CPython's own bit values, so `re.I | re.M` means what it says.
                integer("IGNORECASE", 2),
                integer("I", 2),
                integer("MULTILINE", 8),
                integer("M", 8),
                integer("DOTALL", 16),
                integer("S", 16),
                integer("VERBOSE", 64),
                integer("X", 64),
                integer("ASCII", 256),
                integer("A", 256),
                function("compile", Arity::Between(1, 2), TAG_PATTERN, emit_re_compile).keywords(&["flags"]),
                // A match or `None`, which is not one tag -- see `match_or_none`.
                untagged_function("search", Arity::Between(2, 3), emit_re_search),
                untagged_function("match", Arity::Between(2, 3), emit_re_match),
                untagged_function("fullmatch", Arity::Between(2, 3), emit_re_fullmatch),
                function("findall", Arity::Between(2, 3), TAG_LIST, emit_re_findall)
                    .with_lists(),
                // The limit by position or keyword (3.13 deprecates position).
                // A keyword value lands in the same `args` slot a positional
                // one would, so the emitters read it unchanged.
                function("sub", Arity::Between(3, 4), TAG_STRING, emit_re_sub).keywords(&["count"]),
                function("subn", Arity::Between(3, 4), TAG_TUPLE, emit_re_subn).with_lists().keywords(&["count"]),
                function("split", Arity::Between(2, 3), TAG_LIST, emit_re_split).with_lists().keywords(&["maxsplit"]),
                function("escape", Arity::Exactly(1), TAG_STRING, emit_re_escape),
            ],
        ),
        // `reader` and `DictReader` return the rows already parsed rather than a
        // lazy iterator, so they are lists. `for row in csv.reader(f)` and
        // `list(csv.reader(f))` behave exactly as in CPython; `next(reader)` and
        // `reader.line_num` are absent rather than approximated.
        module(
            "csv",
            vec![
                function("reader", Arity::Exactly(1), TAG_LIST, emit_csv_reader)
                    .posix()
                    .with_lists()
                    .keywords(&["delimiter"]),
                function(
                    "DictReader",
                    Arity::Exactly(1),
                    TAG_LIST,
                    emit_csv_dictreader,
                )
                .posix()
                .with_lists()
                .with_dicts()
                .keywords(&["delimiter"]),
                function("writer", Arity::Exactly(1), TAG_CSVWRITER, emit_csv_writer)
                    .posix()
                    .with_lists()
                    .keywords(&["delimiter"]),
                function(
                    "DictWriter",
                    Arity::Exactly(2),
                    TAG_CSVWRITER,
                    emit_csv_dictwriter,
                )
                .posix()
                .with_lists()
                .with_dicts()
                .keywords(&["delimiter"]),
                // `list_dialects`, `get_dialect` and `register_dialect` are
                // absent rather than partial. CPython registers `excel`,
                // `excel-tab` and `unix`; pyib can honour only the first, so
                // the honest list is one name and the accurate one is three
                // names of which two do not work. Neither is worth returning.
                //
                // The quoting constants. Only QUOTE_MINIMAL is reachable --
                // selecting another needs `quoting=` -- but they are the
                // module's documented values and a program that names one in a
                // comparison should get the right answer rather than an error.
                integer("QUOTE_MINIMAL", 0),
                integer("QUOTE_ALL", 1),
                integer("QUOTE_NONNUMERIC", 2),
                integer("QUOTE_NONE", 3),
                integer("QUOTE_STRINGS", 4),
                integer("QUOTE_NOTNULL", 5),
            ],
        ),
        // `urllib.parse`: percent-encoding and query strings. The emitters are
        // thin over `runtime/urllib.c`; what is absent (`urlsplit` and the
        // rest, which return a `SplitResult`) is recorded there. The parent
        // module exists so `import urllib.parse` and the attribute path both
        // resolve -- a submodule is only ever reached through its parent.
        // `json`: decoding only, scanned by `runtime/json.c`. The result's tag
        // is the document's, so neither function declares one.
        module(
            "json",
            vec![
                untagged_function("loads", Arity::Exactly(1), emit_json_loads)
                    .with_lists()
                    .with_dicts(),
                untagged_function("load", Arity::Exactly(1), emit_json_load)
                    .with_lists()
                    .with_dicts(),
                function("dumps", Arity::Between(1, 5), TAG_STRING, emit_json_dumps)
                    .keywords(&["indent", "sort_keys", "ensure_ascii", "separators"])
                    .with_lists()
                    .with_dicts(),
            ],
        ),
        // `collections`: defaultdict, Counter and OrderedDict as dict rows
        // with a kind (`runtime/collections.c`, `collections_builtins.rs`).
        module(
            "collections",
            vec![
                function("defaultdict", Arity::Between(0, 2), TAG_DICT,
                    super::collections::emit_defaultdict)
                    .keywords(&["**"])
                    .with_lists()
                    .with_dicts(),
                function("Counter", Arity::Between(0, 1), TAG_DICT,
                    super::collections::emit_counter)
                    .keywords(&["**"])
                    .with_lists()
                    .with_dicts(),
                function("OrderedDict", Arity::Between(0, 1), TAG_DICT,
                    super::collections::emit_ordereddict)
                    .keywords(&["**"])
                    .with_lists()
                    .with_dicts(),
            ],
        ),
        module("urllib", Vec::new()),
        module(
            "urllib.parse",
            vec![
                function("quote", Arity::Between(1, 2), TAG_STRING, emit_url_quote)
                    .keywords(&["safe"]),
                function(
                    "quote_plus",
                    Arity::Between(1, 2),
                    TAG_STRING,
                    emit_url_quote_plus,
                )
                .keywords(&["safe"]),
                function("unquote", Arity::Exactly(1), TAG_STRING, emit_url_unquote),
                function(
                    "unquote_plus",
                    Arity::Exactly(1),
                    TAG_STRING,
                    emit_url_unquote_plus,
                ),
                function("urlencode", Arity::Exactly(1), TAG_STRING, emit_url_encode)
                    .with_lists(),
                function(
                    "parse_qsl",
                    Arity::Between(1, 2),
                    TAG_LIST,
                    emit_url_parse_qsl,
                )
                .with_lists()
                .keywords(&["keep_blank_values"]),
                function("parse_qs", Arity::Between(1, 2), TAG_DICT, emit_url_parse_qs)
                    .with_lists()
                    .with_dicts()
                    .keywords(&["keep_blank_values"]),
            ],
        ),
        // Pure data, and the simplest possible module: no emitters at all.
        // CPython's values, which are fixed by the language rather than by the
        // machine, so there is nothing to fabricate.
        module(
            "string",
            vec![
                text("ascii_lowercase", "abcdefghijklmnopqrstuvwxyz"),
                text("ascii_uppercase", "ABCDEFGHIJKLMNOPQRSTUVWXYZ"),
                text(
                    "ascii_letters",
                    "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ",
                ),
                text("digits", "0123456789"),
                text("hexdigits", "0123456789abcdefABCDEF"),
                text("octdigits", "01234567"),
                text("punctuation", "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~"),
                text("whitespace", " \t\n\r\x0b\x0c"),
            ],
        ),
        // Modules that exist so an import of them succeeds, but that provide no
        // values. Real libraries import these for reasons that vanish at
        // runtime: `__future__` is a compiler directive, and `typing` and `abc`
        // are named mostly in annotations, which `from __future__ import
        // annotations` turns into strings that are never evaluated. Importing
        // one binds the name; *reading* a member is still an error, except for
        // the ones listed here and for a class base, which is discarded rather
        // than used (see `collect_classes`).
        module("__future__", Vec::new()),
        module("abc", Vec::new()),
        // `readline` configures the line editor `input()` uses. The whole
        // module is conditional on the build having found readline's headers
        // (the `pyib_readline` cfg build.rs prints); without them the module
        // exists but provides nothing, so a member read is refused by name
        // rather than failing at link time against symbols that were stubbed.
        module("readline", readline_members()),
        // `TYPE_CHECKING` is `False` at runtime and `True` only to a type
        // checker, so an `if TYPE_CHECKING:` block never executes -- but its
        // body still has to *compile*, and what it holds is imports that exist
        // purely for annotations. Baking in `False` is what makes that block
        // dead rather than a fabrication.
        module(
            "typing",
            vec![
                boolean("TYPE_CHECKING", false),
                untagged_function("cast", Arity::Exactly(2), emit_typing_cast),
            ],
        ),
        module(
            "argparse",
            vec![
                function(
                    "ArgumentParser",
                    Arity::Between(0, 2),
                    TAG_ARGPARSER,
                    call_argparse_argument_parser,
                )
                .keywords(&[
                    "prog",
                    "usage",
                    "description",
                    "epilog",
                    "parents",
                    "formatter_class",
                    "prefix_chars",
                    "fromfile_prefix_chars",
                    "argument_default",
                    "allow_abbrev",
                    "conflict_handler",
                    "add_help",
                    "exit_on_error",
                    "suggest_on_error",
                    "color",
                ]),
                function("Namespace", Arity::Between(0, 0), TAG_NAMESPACE, call_argparse_namespace)
                    .with_dicts(),
                function("FileType", Arity::Between(1, 2), TAG_STRING, call_argparse_filetype)
                    .keywords(&["mode", "bufsize", "encoding", "errors"]),
                function(
                    "ArgumentError",
                    Arity::Between(1, 2),
                    TAG_EXCEPTION,
                    call_argparse_argument_error,
                ),
                function(
                    "ArgumentTypeError",
                    Arity::Between(1, 1),
                    TAG_EXCEPTION,
                    call_argparse_argument_type_error,
                ),
                function("Action", Arity::Between(0, 0), TAG_NONE, call_argparse_action),
                function(
                    "BooleanOptionalAction",
                    Arity::Between(0, 0),
                    TAG_NONE,
                    call_argparse_boolean_optional_action,
                ),
                function("HelpFormatter", Arity::Between(0, 0), TAG_NONE, call_argparse_help_formatter),
                function(
                    "RawDescriptionHelpFormatter",
                    Arity::Between(0, 0),
                    TAG_NONE,
                    call_argparse_raw_description_formatter,
                ),
                function(
                    "RawTextHelpFormatter",
                    Arity::Between(0, 0),
                    TAG_NONE,
                    call_argparse_raw_text_formatter,
                ),
                function(
                    "ArgumentDefaultsHelpFormatter",
                    Arity::Between(0, 0),
                    TAG_NONE,
                    call_argparse_argument_defaults_formatter,
                ),
                function(
                    "MetavarTypeHelpFormatter",
                    Arity::Between(0, 0),
                    TAG_NONE,
                    call_argparse_metavar_type_formatter,
                ),
                text("SUPPRESS", "==SUPPRESS=="),
                text("OPTIONAL", "?"),
                text("ZERO_OR_MORE", "*"),
                text("ONE_OR_MORE", "+"),
                text("REMAINDER", "..."),
                text("PARSER", "A..."),
            ],
        ),
        // `tkinter` -- DESIGN.md#tkinter Stage 2: options via dict, proper quoting,
        // aliases bg/fg/bd. Unknown option is a compile error, which is
        // DESIGN.md#standard-library's rule.
        module(
            "tkinter",
            vec![
                function("Tk", Arity::Exactly(0), TAG_WIDGET, emit_tk_new),
                function("Tcl", Arity::Exactly(0), TAG_WIDGET, emit_tcl_new).with_lists(),
                function("Label", Arity::Between(1, 1), TAG_WIDGET, emit_tk_label)
                    .with_dicts()
                    .keywords(&[
                        "text", "width", "height", "bg", "background", "fg", "foreground", "relief",
                        "borderwidth", "bd", "anchor", "justify", "font", "padx", "pady", "wraplength",
                        "command",
                    ]),
                function("Button", Arity::Between(1, 1), TAG_WIDGET, emit_tk_button)
                    .with_dicts()
                    .keywords(&[
                        "text", "width", "height", "bg", "background", "fg", "foreground", "relief",
                        "borderwidth", "bd", "anchor", "justify", "font", "padx", "pady", "wraplength",
                        "command",
                    ]),
                function("Frame", Arity::Between(1, 1), TAG_WIDGET, emit_tk_frame)
                    .with_dicts()
                    .keywords(&[
                        "width", "height", "bg", "background", "relief", "borderwidth", "bd", "padx",
                        "pady",
                    ]),
                function("Entry", Arity::Between(1, 1), TAG_WIDGET, emit_entry_new)
                    .with_dicts()
                    .keywords(&[
                        "width", "textvariable", "bg", "background", "fg", "foreground", "relief",
                        "borderwidth", "bd", "font", "show", "state", "justify",
                    ]),
                function("StringVar", Arity::Between(0, 2), TAG_VAR, emit_stringvar_new)
                    .with_dicts().with_lists()
                    .keywords(&["master", "value"]),
                function("IntVar", Arity::Between(0, 2), TAG_VAR, emit_stringvar_new)
                    .with_dicts().with_lists()
                    .keywords(&["master", "value"]),
                function("DoubleVar", Arity::Between(0, 2), TAG_VAR, emit_stringvar_new)
                    .with_dicts().with_lists()
                    .keywords(&["master", "value"]),
                function("BooleanVar", Arity::Between(0, 2), TAG_VAR, emit_stringvar_new)
                    .with_dicts().with_lists()
                    .keywords(&["master", "value"]),
                function("Checkbutton", Arity::Between(1, 1), TAG_WIDGET, emit_checkbutton_new)
                    .with_dicts()
                    .keywords(&[
                        "text", "variable", "onvalue", "offvalue", "command", "width", "height", "bg",
                        "background", "fg", "foreground", "relief", "borderwidth", "bd", "anchor",
                        "justify", "font", "padx", "pady", "wraplength", "state", "indicatoron",
                        "selectcolor",
                    ]),
                function("Radiobutton", Arity::Between(1, 1), TAG_WIDGET, emit_radiobutton_new)
                    .with_dicts()
                    .keywords(&[
                        "text", "variable", "value", "command", "width", "height", "bg", "background",
                        "fg", "foreground", "relief", "borderwidth", "bd", "anchor", "justify", "font",
                        "padx", "pady", "wraplength", "state", "indicatoron", "selectcolor",
                    ]),
                function("Scale", Arity::Between(1, 1), TAG_WIDGET, emit_scale_new)
                    .with_dicts()
                    .keywords(&[
                        "from_", "from", "to", "orient", "variable", "command", "width", "bg",
                        "background", "fg", "foreground", "relief", "borderwidth", "bd", "font",
                        "state", "length", "sliderlength", "showvalue", "resolution", "tickinterval",
                    ]),
                function("Listbox", Arity::Between(1, 1), TAG_WIDGET, emit_listbox_new)
                    .with_dicts()
                    .keywords(&[
                        "height", "width", "bg", "background", "fg", "foreground", "relief",
                        "borderwidth", "bd", "font", "selectmode", "state", "activestyle",
                    ]),
                function("Scrollbar", Arity::Between(1, 1), TAG_WIDGET, emit_scrollbar_new)
                    .with_dicts()
                    .keywords(&["orient", "command", "width", "bg", "background", "relief", "borderwidth", "bd"]),
                function("Toplevel", Arity::Between(0, 1), TAG_WIDGET, emit_toplevel_new)
                    .with_dicts()
                    .keywords(&["bg", "background", "relief", "borderwidth", "bd", "padx", "pady"]),
                function("Text", Arity::Between(1, 1), TAG_WIDGET, emit_text_new)
                    .with_dicts()
                    .keywords(&[
                        "width", "height", "bg", "background", "fg", "foreground", "relief", "borderwidth", "bd",
                        "font", "wrap", "undo", "tabs", "padx", "pady", "spacing1", "spacing2", "spacing3",
                        "selectbackground", "selectforeground", "state", "cursor", "insertbackground",
                        "exportselection", "highlightthickness",
                    ]),
                function("Canvas", Arity::Between(1, 1), TAG_WIDGET, emit_canvas_new)
                    .with_dicts()
                    .keywords(&[
                        "width", "height", "bg", "background", "relief", "borderwidth", "bd", "cursor",
                        "highlightthickness", "scrollregion", "selectbackground", "selectforeground",
                    ]),
                function("Menu", Arity::Between(1, 1), TAG_WIDGET, emit_menu_new)
                    .with_dicts()
                    .keywords(&[
                        "activebackground", "activeforeground", "bg", "background", "bd", "borderwidth", "fg",
                        "foreground", "font", "relief", "tearoff", "activeborderwidth", "disabledforeground",
                    ]),
                function("Menubutton", Arity::Between(1, 1), TAG_WIDGET, emit_menubutton_new)
                    .with_dicts()
                    .keywords(&[
                        "text", "width", "height", "bg", "background", "fg", "foreground", "relief",
                        "borderwidth", "bd", "anchor", "justify", "font", "padx", "pady", "menu",
                        "indicatoron", "direction", "state", "disabledforeground",
                    ]),
                function("Message", Arity::Between(1, 1), TAG_WIDGET, emit_message_new)
                    .with_dicts()
                    .keywords(&[
                        "text", "width", "aspect", "bg", "background", "fg", "foreground", "relief",
                        "borderwidth", "bd", "font", "anchor", "justify", "padx", "pady",
                    ]),
                function("LabelFrame", Arity::Between(1, 1), TAG_WIDGET, emit_labelframe_new)
                    .with_dicts()
                    .keywords(&[
                        "text", "width", "height", "bg", "background", "fg", "foreground", "relief",
                        "borderwidth", "bd", "font", "padx", "pady", "labelanchor", "labelwidget",
                    ]),
                function("PanedWindow", Arity::Between(1, 1), TAG_WIDGET, emit_panedwindow_new)
                    .with_dicts()
                    .keywords(&[
                        "orient", "handlepad", "handlesize", "showhandle", "sashpad", "sashwidth", "sashrelief",
                        "bg", "background", "borderwidth", "bd", "opaqueresize",
                    ]),
                function("Spinbox", Arity::Between(1, 1), TAG_WIDGET, emit_spinbox_new)
                    .with_dicts()
                    .keywords(&[
                        "from_", "from", "to", "increment", "values", "textvariable", "command", "width", "bg",
                        "background", "fg", "foreground", "relief", "borderwidth", "bd", "font", "state", "wrap",
                        "format", "justify", "show",
                    ]),
                function("OptionMenu", Arity::AtLeast(2), TAG_WIDGET, emit_optionmenu_new)
                    .with_dicts()
                    .with_lists(),
                function("PhotoImage", Arity::Between(0, 0), TAG_IMAGE, emit_photoimage_new)
                    .with_dicts()
                    .keywords(&["file", "data", "format", "width", "height", "gamma", "palette"]),
                function("BitmapImage", Arity::Between(0, 0), TAG_IMAGE, emit_bitmapimage_new)
                    .with_dicts()
                    .keywords(&["file", "data", "background", "foreground", "maskfile", "maskdata"]),
                // Module-level aliases and helpers.
                function("mainloop", Arity::Exactly(0), TAG_NONE, emit_tk_mainloop_standalone),
                function("update", Arity::Exactly(0), TAG_NONE, emit_tk_update_standalone),
                function("update_idletasks", Arity::Exactly(0), TAG_NONE, emit_tk_update_idletasks_standalone),
                function("getboolean", Arity::Exactly(1), TAG_BOOL, emit_tk_getboolean),
                function("getint", Arity::Exactly(1), TAG_INT, emit_tk_getint),
                function("getdouble", Arity::Exactly(1), TAG_FLOAT, emit_tk_getdouble),
                // Pure data constants, string module style.
                text("ACTIVE", "active"),
                text("ALL", "all"),
                text("ANCHOR", "anchor"),
                text("ARC", "arc"),
                text("BASELINE", "baseline"),
                text("BEVEL", "bevel"),
                text("BOTH", "both"),
                text("BOTTOM", "bottom"),
                text("BROWSE", "browse"),
                text("BUTT", "butt"),
                text("CASCADE", "cascade"),
                text("CENTER", "center"),
                text("CHAR", "char"),
                text("CHECKBUTTON", "checkbutton"),
                text("CHORD", "chord"),
                text("COMMAND", "command"),
                text("CURRENT", "current"),
                text("DISABLED", "disabled"),
                text("DOTBOX", "dotbox"),
                text("E", "e"),
                text("END", "end"),
                text("EW", "ew"),
                text("EXTENDED", "extended"),
                integer("FALSE", 0),
                text("FIRST", "first"),
                text("FLAT", "flat"),
                text("GROOVE", "groove"),
                text("HIDDEN", "hidden"),
                text("HORIZONTAL", "horizontal"),
                text("INSERT", "insert"),
                text("INSIDE", "inside"),
                text("LAST", "last"),
                text("LEFT", "left"),
                text("MITER", "miter"),
                text("MOVETO", "moveto"),
                text("MULTIPLE", "multiple"),
                text("N", "n"),
                text("NE", "ne"),
                integer("NO", 0),
                text("NONE", "none"),
                text("NORMAL", "normal"),
                text("NS", "ns"),
                text("NSEW", "nsew"),
                text("NUMERIC", "numeric"),
                text("NW", "nw"),
                integer("OFF", 0),
                integer("ON", 1),
                text("OUTSIDE", "outside"),
                text("PAGES", "pages"),
                text("PIESLICE", "pieslice"),
                text("PROJECTING", "projecting"),
                text("RADIOBUTTON", "radiobutton"),
                text("RAISED", "raised"),
                text("RIDGE", "ridge"),
                text("RIGHT", "right"),
                text("ROUND", "round"),
                text("S", "s"),
                text("SCROLL", "scroll"),
                text("SE", "se"),
                text("SEL", "sel"),
                text("SEL_FIRST", "sel.first"),
                text("SEL_LAST", "sel.last"),
                text("SEPARATOR", "separator"),
                text("SINGLE", "single"),
                text("SOLID", "solid"),
                text("SUNKEN", "sunken"),
                text("SW", "sw"),
                text("TOP", "top"),
                integer("TRUE", 1),
                text("UNDERLINE", "underline"),
                text("UNITS", "units"),
                text("VERTICAL", "vertical"),
                text("W", "w"),
                text("WORD", "word"),
                text("X", "x"),
                text("Y", "y"),
                integer("YES", 1),
            ],
        ),
        module(
            "tkinter.constants",
            vec![
                text("ACTIVE", "active"),
                text("ALL", "all"),
                text("ANCHOR", "anchor"),
                text("ARC", "arc"),
                text("BASELINE", "baseline"),
                text("BEVEL", "bevel"),
                text("BOTH", "both"),
                text("BOTTOM", "bottom"),
                text("BROWSE", "browse"),
                text("BUTT", "butt"),
                text("CASCADE", "cascade"),
                text("CENTER", "center"),
                text("CHAR", "char"),
                text("CHECKBUTTON", "checkbutton"),
                text("CHORD", "chord"),
                text("COMMAND", "command"),
                text("CURRENT", "current"),
                text("DISABLED", "disabled"),
                text("DOTBOX", "dotbox"),
                text("E", "e"),
                text("END", "end"),
                text("EW", "ew"),
                text("EXTENDED", "extended"),
                integer("FALSE", 0),
                text("FIRST", "first"),
                text("FLAT", "flat"),
                text("GROOVE", "groove"),
                text("HIDDEN", "hidden"),
                text("HORIZONTAL", "horizontal"),
                text("INSERT", "insert"),
                text("INSIDE", "inside"),
                text("LAST", "last"),
                text("LEFT", "left"),
                text("MITER", "miter"),
                text("MOVETO", "moveto"),
                text("MULTIPLE", "multiple"),
                text("N", "n"),
                text("NE", "ne"),
                integer("NO", 0),
                text("NONE", "none"),
                text("NORMAL", "normal"),
                text("NS", "ns"),
                text("NSEW", "nsew"),
                text("NUMERIC", "numeric"),
                text("NW", "nw"),
                integer("OFF", 0),
                integer("ON", 1),
                text("OUTSIDE", "outside"),
                text("PAGES", "pages"),
                text("PIESLICE", "pieslice"),
                text("PROJECTING", "projecting"),
                text("RADIOBUTTON", "radiobutton"),
                text("RAISED", "raised"),
                text("RIDGE", "ridge"),
                text("RIGHT", "right"),
                text("ROUND", "round"),
                text("S", "s"),
                text("SCROLL", "scroll"),
                text("SE", "se"),
                text("SEL", "sel"),
                text("SEL_FIRST", "sel.first"),
                text("SEL_LAST", "sel.last"),
                text("SEPARATOR", "separator"),
                text("SINGLE", "single"),
                text("SOLID", "solid"),
                text("SUNKEN", "sunken"),
                text("SW", "sw"),
                text("TOP", "top"),
                integer("TRUE", 1),
                text("UNDERLINE", "underline"),
                text("UNITS", "units"),
                text("VERTICAL", "vertical"),
                text("W", "w"),
                text("WORD", "word"),
                text("X", "x"),
                text("Y", "y"),
                integer("YES", 1),
            ],
        ),
        module(
            "tkinter.ttk",
            vec![
                function("Frame", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_frame)
                    .with_dicts()
                    .keywords(&["width", "height", "padding", "style"]),
                function("Label", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_label)
                    .with_dicts()
                    .keywords(&["text", "width", "background", "foreground", "font", "anchor", "justify", "wraplength"]),
                function("Button", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_button)
                    .with_dicts()
                    .keywords(&["text", "width", "command", "style"]),
                function("Checkbutton", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_checkbutton)
                    .with_dicts()
                    .keywords(&["text", "variable", "onvalue", "offvalue", "command", "style"]),
                function("Radiobutton", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_radiobutton)
                    .with_dicts()
                    .keywords(&["text", "variable", "value", "command", "style"]),
                function("Entry", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_entry)
                    .with_dicts()
                    .keywords(&["textvariable", "width", "show", "font", "style"]),
                function("Combobox", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_combobox)
                    .with_dicts()
                    .keywords(&["textvariable", "values", "width", "state", "font", "style"]),
                function("Notebook", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_notebook)
                    .with_dicts()
                    .keywords(&["width", "height", "style"]),
                function("Progressbar", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_progressbar)
                    .with_dicts()
                    .keywords(&["orient", "length", "mode", "maximum", "value", "variable", "style"]),
                function("Separator", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_separator)
                    .with_dicts()
                    .keywords(&["orient", "style"]),
                function("Scale", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_scale)
                    .with_dicts()
                    .keywords(&["from_", "from", "to", "orient", "variable", "command", "style"]),
                function("Scrollbar", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_scrollbar)
                    .with_dicts()
                    .keywords(&["orient", "command", "style"]),
                function("Treeview", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_treeview)
                    .with_dicts()
                    .keywords(&["columns", "show", "height", "selectmode", "style"]),
                function("Labelframe", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_labelframe)
                    .with_dicts()
                    .keywords(&["text", "width", "height", "style"]),
                function("Menubutton", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_menubutton)
                    .with_dicts()
                    .keywords(&["text", "menu", "style"]),
                function("Panedwindow", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_panedwindow)
                    .with_dicts()
                    .keywords(&["orient", "style"]),
                function("Spinbox", Arity::Between(1, 1), TAG_WIDGET, emit_ttk_spinbox)
                    .with_dicts()
                    .keywords(&["from_", "from", "to", "increment", "values", "textvariable", "command", "style"]),
                function("Style", Arity::Between(0, 0), TAG_WIDGET, emit_ttk_style_new),
            ],
        ),
        module(
            "tkinter.filedialog",
            vec![
                function("askopenfilename", Arity::Between(0, 0), TAG_STRING, emit_filedialog_open).with_dicts().keywords(&["title", "filetypes", "initialdir", "initialfile", "defaultextension"]),
                function("asksaveasfilename", Arity::Between(0, 0), TAG_STRING, emit_filedialog_save).with_dicts().keywords(&["title", "filetypes", "initialdir", "initialfile", "defaultextension"]),
                function("askdirectory", Arity::Between(0, 0), TAG_STRING, emit_filedialog_dir).with_dicts().keywords(&["title", "initialdir", "mustexist"]),
                function("askopenfilenames", Arity::Between(0, 0), TAG_STRING, emit_filedialog_open).with_dicts().keywords(&["title", "filetypes", "initialdir"]),
            ],
        ),
        module(
            "tkinter.messagebox",
            vec![
                function("showinfo", Arity::Between(0, 2), TAG_STRING, emit_messagebox_info).with_dicts().keywords(&["title", "message"]),
                function("showwarning", Arity::Between(0, 2), TAG_STRING, emit_messagebox_warning).with_dicts().keywords(&["title", "message"]),
                function("showerror", Arity::Between(0, 2), TAG_STRING, emit_messagebox_error).with_dicts().keywords(&["title", "message"]),
                function("askyesno", Arity::Between(0, 2), TAG_BOOL, emit_messagebox_askyesno).with_dicts().keywords(&["title", "message"]),
                function("askokcancel", Arity::Between(0, 2), TAG_BOOL, emit_messagebox_askokcancel).with_dicts().keywords(&["title", "message"]),
                function("askretrycancel", Arity::Between(0, 2), TAG_BOOL, emit_messagebox_askretry).with_dicts().keywords(&["title", "message"]),
                function("askquestion", Arity::Between(0, 2), TAG_STRING, emit_messagebox_askquestion).with_dicts().keywords(&["title", "message"]),
            ],
        ),
        module(
            "tkinter.font",
            vec![
                function("families", Arity::Exactly(0), TAG_LIST, emit_font_families).with_lists(),
                function("names", Arity::Exactly(0), TAG_LIST, emit_font_names).with_lists(),
                function("Font", Arity::Between(0, 0), TAG_STRING, emit_font_new).with_dicts().keywords(&["family", "size", "weight", "slant", "underline", "overstrike"]),
            ],
        ),
        module(
            "tkinter.colorchooser",
            vec![function("askcolor", Arity::Between(0, 0), TAG_STRING, emit_colorchooser).with_dicts().keywords(&["color", "title"])],
        ),
        module(
            "tkinter.scrolledtext",
            vec![function("ScrolledText", Arity::Between(1, 1), TAG_WIDGET, emit_scrolledtext_new).with_dicts().keywords(&["width", "height", "wrap", "font", "bg", "fg"])],
        ),
        module(
            "tkinter.simpledialog",
            vec![
                function("askstring", Arity::Between(2, 3), TAG_STRING, emit_simpledialog_string).with_dicts().keywords(&["title", "prompt", "initialvalue"]),
                function("askinteger", Arity::Between(2, 3), TAG_INT, emit_simpledialog_integer).with_dicts().keywords(&["title", "prompt", "initialvalue", "minvalue", "maxvalue"]),
                function("askfloat", Arity::Between(2, 3), TAG_FLOAT, emit_simpledialog_float).with_dicts().keywords(&["title", "prompt", "initialvalue", "minvalue", "maxvalue"]),
            ],
        ),
        module("enum", Vec::new()),
        module("errno", errno_members()),
        module("posix", posix_module_members()),
        module("fcntl", fcntl_members()),
        module("signal", signal_members()),
        module("_mmap", mmap_members()),
        module("_struct", struct_members()),
        module("_zlib", zlib_members()),
        module("_hashlib", hashlib_members()),
        module("_sqlite3", sqlite3_members()),
        module("_random", random_raw_members()),
        module("_csv", csv_raw_members()),
        module("_json", json_raw_members()),
        module("_socket", socket_raw_members()),
        module("_select", select_raw_members()),
        module("_ssl", ssl_raw_members()),
    ]
}

fn errno_members() -> Vec<StdlibMember> {
    macro_rules! err {
        ($name:ident) => {{
            fn emit<'ctx>(state: &mut CompilerState<'ctx>) -> Result<RuntimeValue<'ctx>, String> {
                emit_errno_const(state, stringify!($name))
            }
            value(stringify!($name), TAG_INT, emit)
        }};
    }
    vec![
        value("errorcode", TAG_DICT, emit_errno_errorcode).with_dicts(),
        err!(EPERM),
        err!(ENOENT),
        err!(ESRCH),
        err!(EINTR),
        err!(EIO),
        err!(ENXIO),
        err!(E2BIG),
        err!(ENOEXEC),
        err!(EBADF),
        err!(ECHILD),
        err!(EAGAIN),
        err!(ENOMEM),
        err!(EACCES),
        err!(EFAULT),
        err!(EBUSY),
        err!(EEXIST),
        err!(EXDEV),
        err!(ENODEV),
        err!(ENOTDIR),
        err!(EISDIR),
        err!(EINVAL),
        err!(ENFILE),
        err!(EMFILE),
        err!(ENOTTY),
        err!(ETXTBSY),
        err!(EFBIG),
        err!(ENOSPC),
        err!(ESPIPE),
        err!(EROFS),
        err!(EMLINK),
        err!(EPIPE),
        err!(EDOM),
        err!(ERANGE),
        err!(EDEADLK),
        err!(ENAMETOOLONG),
        err!(ENOLCK),
        err!(ENOSYS),
        err!(ENOTEMPTY),
        err!(ELOOP),
        err!(EWOULDBLOCK),
        err!(ENOMSG),
        err!(EBADMSG),
        err!(ECANCELED),
        err!(ENODATA),
        err!(ENOTSUP),
        err!(EOPNOTSUPP),
        err!(EOVERFLOW),
        err!(EPROTO),
        err!(EAFNOSUPPORT),
        err!(EPROTONOSUPPORT),
        err!(ENOBUFS),
        err!(EISCONN),
        err!(ENOTCONN),
        err!(ETIMEDOUT),
        err!(ECONNREFUSED),
        err!(ECONNRESET),
        err!(EHOSTUNREACH),
        err!(ENETUNREACH),
        err!(EADDRINUSE),
        err!(EADDRNOTAVAIL),
        err!(EALREADY),
        err!(EINPROGRESS),
    ]
}

fn posix_extra_members() -> Vec<StdlibMember> {
    macro_rules! pconst {
        ($name:ident) => {{
            fn emit<'ctx>(state: &mut CompilerState<'ctx>) -> Result<RuntimeValue<'ctx>, String> {
                emit_posix_const(state, stringify!($name))
            }
            value(stringify!($name), TAG_INT, emit).posix()
        }};
    }
    vec![
        pconst!(O_RDONLY),
        pconst!(O_WRONLY),
        pconst!(O_RDWR),
        pconst!(O_CREAT),
        pconst!(O_EXCL),
        pconst!(O_TRUNC),
        pconst!(O_APPEND),
        pconst!(O_NONBLOCK),
        pconst!(O_CLOEXEC),
        pconst!(O_NOCTTY),
        pconst!(O_DIRECTORY),
        pconst!(O_NOFOLLOW),
        pconst!(O_SYNC),
        pconst!(SEEK_SET),
        pconst!(SEEK_CUR),
        pconst!(SEEK_END),
        pconst!(WNOHANG),
        pconst!(WUNTRACED),
        function("open", Arity::Between(2, 3), TAG_INT, emit_posix_open).posix(),
        function("read", Arity::Exactly(2), TAG_BYTES, emit_posix_read).posix().with_lists(),
        function("write", Arity::Exactly(2), TAG_INT, emit_posix_write).posix().with_lists(),
        function("close", Arity::Exactly(1), TAG_NONE, emit_posix_close).posix(),
        function("lseek", Arity::Exactly(3), TAG_INT, emit_posix_lseek).posix(),
        function("dup", Arity::Exactly(1), TAG_INT, emit_posix_dup).posix(),
        function("dup2", Arity::Exactly(2), TAG_INT, emit_posix_dup2).posix(),
        function("pipe", Arity::Exactly(0), TAG_TUPLE, emit_posix_pipe).posix().with_lists(),
        function("isatty", Arity::Exactly(1), TAG_BOOL, emit_posix_isatty).posix(),
        function("ftruncate", Arity::Exactly(2), TAG_NONE, emit_posix_ftruncate).posix(),
        function("fsync", Arity::Exactly(1), TAG_NONE, emit_posix_fsync).posix(),
        function("umask", Arity::Exactly(1), TAG_INT, emit_posix_umask).posix(),
        function("fork", Arity::Exactly(0), TAG_INT, emit_posix_fork).posix(),
        function("waitpid", Arity::Between(1, 2), TAG_TUPLE, emit_posix_waitpid).posix().with_lists(),
        function("_exit", Arity::Exactly(1), TAG_NONE, emit_posix_exit).posix(),
        function("kill", Arity::Exactly(2), TAG_NONE, emit_posix_kill).posix(),
        function("getpgrp", Arity::Exactly(0), TAG_INT, emit_posix_getpgrp).posix(),
        function("setsid", Arity::Exactly(0), TAG_INT, emit_posix_setsid).posix(),
        function("WIFEXITED", Arity::Exactly(1), TAG_BOOL, emit_posix_wifexited).posix(),
        function("WEXITSTATUS", Arity::Exactly(1), TAG_INT, emit_posix_wexitstatus).posix(),
        function("WIFSIGNALED", Arity::Exactly(1), TAG_BOOL, emit_posix_wifsignaled).posix(),
        function("WTERMSIG", Arity::Exactly(1), TAG_INT, emit_posix_wtermsig).posix(),
        function("stat", Arity::Exactly(1), TAG_TUPLE, emit_posix_stat).posix().with_lists(),
        function("lstat", Arity::Exactly(1), TAG_TUPLE, emit_posix_lstat).posix().with_lists(),
        function("fstat", Arity::Exactly(1), TAG_TUPLE, emit_posix_fstat).posix().with_lists(),
        function("execv", Arity::Exactly(2), TAG_NONE, emit_posix_execv).posix().with_lists(),
        function("execvp", Arity::Exactly(2), TAG_NONE, emit_posix_execvp).posix().with_lists(),
        function("execve", Arity::Exactly(3), TAG_NONE, emit_posix_execve).posix().with_lists().with_dicts(),
        function("_scandir_entries", Arity::Exactly(1), TAG_LIST, emit_posix_scandir_entries).posix().with_lists(),
        function("_urandom", Arity::Exactly(1), TAG_TUPLE, emit_posix_urandom).posix().with_lists(),
    ]
}

fn fcntl_members() -> Vec<StdlibMember> {
    macro_rules! fconst {
        ($name:ident) => {{
            fn emit<'ctx>(state: &mut CompilerState<'ctx>) -> Result<RuntimeValue<'ctx>, String> {
                emit_fcntl_const(state, stringify!($name))
            }
            value(stringify!($name), TAG_INT, emit).posix()
        }};
    }
    vec![
        fconst!(FD_CLOEXEC),
        fconst!(F_DUPFD),
        fconst!(F_DUPFD_CLOEXEC),
        fconst!(F_GETFD),
        fconst!(F_SETFD),
        fconst!(F_GETFL),
        fconst!(F_SETFL),
        fconst!(F_GETLK),
        fconst!(F_SETLK),
        fconst!(F_SETLKW),
        fconst!(F_RDLCK),
        fconst!(F_WRLCK),
        fconst!(F_UNLCK),
        fconst!(F_GETOWN),
        fconst!(F_SETOWN),
        fconst!(LOCK_SH),
        fconst!(LOCK_EX),
        fconst!(LOCK_NB),
        fconst!(LOCK_UN),
        fconst!(FIONREAD),
        fconst!(FIONBIO),
        fconst!(TIOCGWINSZ),
        untagged_function("fcntl", Arity::Between(2, 3), emit_fcntl_fcntl).posix().with_lists(),
        untagged_function("ioctl", Arity::Between(2, 4), emit_fcntl_ioctl).posix().with_lists(),
        function("flock", Arity::Exactly(2), TAG_NONE, emit_fcntl_flock).posix(),
        function("lockf", Arity::Between(2, 5), TAG_NONE, emit_fcntl_lockf).posix(),
    ]
}

fn signal_members() -> Vec<StdlibMember> {
    macro_rules! sconst {
        ($name:ident) => {{
            fn emit<'ctx>(state: &mut CompilerState<'ctx>) -> Result<RuntimeValue<'ctx>, String> {
                emit_signal_const(state, stringify!($name))
            }
            value(stringify!($name), TAG_INT, emit).posix()
        }};
    }
    vec![
        sconst!(SIG_DFL),
        sconst!(SIG_IGN),
        sconst!(NSIG),
        sconst!(SIGHUP),
        sconst!(SIGINT),
        sconst!(SIGQUIT),
        sconst!(SIGILL),
        sconst!(SIGTRAP),
        sconst!(SIGABRT),
        sconst!(SIGBUS),
        sconst!(SIGFPE),
        sconst!(SIGKILL),
        sconst!(SIGUSR1),
        sconst!(SIGSEGV),
        sconst!(SIGUSR2),
        sconst!(SIGPIPE),
        sconst!(SIGALRM),
        sconst!(SIGTERM),
        sconst!(SIGCHLD),
        sconst!(SIGCONT),
        sconst!(SIGSTOP),
        sconst!(SIGTSTP),
        sconst!(SIGTTIN),
        sconst!(SIGTTOU),
        sconst!(SIGURG),
        sconst!(SIGXCPU),
        sconst!(SIGXFSZ),
        sconst!(SIGVTALRM),
        sconst!(SIGPROF),
        sconst!(SIGWINCH),
        sconst!(SIGIO),
        sconst!(SIGSYS),
        sconst!(SIGPWR),
        untagged_function("getsignal", Arity::Exactly(1), emit_signal_getsignal).posix(),
        untagged_function("signal", Arity::Exactly(2), emit_signal_signal).posix(),
        function("raise_signal", Arity::Exactly(1), TAG_NONE, emit_signal_raise).posix(),
        function("alarm", Arity::Exactly(1), TAG_INT, emit_signal_alarm).posix(),
        function("pause", Arity::Exactly(0), TAG_NONE, emit_signal_pause).posix(),
        untagged_function("strsignal", Arity::Exactly(1), emit_signal_strsignal).posix(),
        function("valid_signals", Arity::Exactly(0), TAG_SET, emit_signal_valid_signals).posix().with_dicts(),
    ]
}

fn mmap_members() -> Vec<StdlibMember> {
    macro_rules! mconst {
        ($name:ident) => {{
            fn emit<'ctx>(state: &mut CompilerState<'ctx>) -> Result<RuntimeValue<'ctx>, String> {
                emit_mmap_const(state, stringify!($name))
            }
            value(stringify!($name), TAG_INT, emit).posix()
        }};
    }
    vec![
        mconst!(PROT_READ),
        mconst!(PROT_WRITE),
        mconst!(PROT_EXEC),
        mconst!(PROT_NONE),
        mconst!(MAP_SHARED),
        mconst!(MAP_PRIVATE),
        mconst!(MAP_ANONYMOUS),
        mconst!(MAP_ANON),
        mconst!(MAP_POPULATE),
        mconst!(PAGESIZE),
        mconst!(ALLOCATIONGRANULARITY),
        mconst!(ACCESS_DEFAULT),
        mconst!(ACCESS_READ),
        mconst!(ACCESS_WRITE),
        mconst!(ACCESS_COPY),
        function("open", Arity::Exactly(6), TAG_INT, emit_mmap_open).posix(),
        function("close", Arity::Exactly(1), TAG_NONE, emit_mmap_close).posix(),
        function("is_closed", Arity::Exactly(1), TAG_BOOL, emit_mmap_is_closed).posix(),
        function("length", Arity::Exactly(1), TAG_INT, emit_mmap_len).posix(),
        function("size", Arity::Exactly(1), TAG_INT, emit_mmap_size).posix(),
        function("read", Arity::Exactly(3), TAG_BYTES, emit_mmap_read).posix().with_lists(),
        function("write", Arity::Exactly(3), TAG_INT, emit_mmap_write).posix().with_lists(),
        function("get_byte", Arity::Exactly(2), TAG_INT, emit_mmap_get_byte).posix(),
        function("set_byte", Arity::Exactly(3), TAG_NONE, emit_mmap_set_byte).posix(),
        function("move", Arity::Exactly(4), TAG_NONE, emit_mmap_move).posix(),
        function("find", Arity::Exactly(5), TAG_INT, emit_mmap_find).posix().with_lists(),
        function("flush", Arity::Exactly(3), TAG_NONE, emit_mmap_flush).posix(),
        function("resize", Arity::Exactly(2), TAG_NONE, emit_mmap_resize).posix(),
    ]
}

fn struct_members() -> Vec<StdlibMember> {
    vec![
        function("calcsize", Arity::Exactly(1), TAG_TUPLE, emit_struct_calcsize).with_lists(),
        function("pack", Arity::Exactly(2), TAG_TUPLE, emit_struct_pack).with_lists(),
        function("pack_into", Arity::Exactly(4), TAG_TUPLE, emit_struct_pack_into).with_lists(),
        function("unpack_from", Arity::Exactly(4), TAG_TUPLE, emit_struct_unpack_from).with_lists(),
        function("iter_unpack", Arity::Exactly(2), TAG_TUPLE, emit_struct_iter_unpack).with_lists(),
    ]
}

fn emit_struct_calcsize<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let val = state
        .builder
        .build_call(
            state.rt.get("pyib_struct_calcsize"),
            &[args[0].runtime.payload().into()],
            "struct_calcsize",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_struct_calcsize returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(val, tag_const(state, TAG_TUPLE)))
}

fn emit_struct_pack<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let val = state
        .builder
        .build_call(
            state.rt.get("pyib_struct_pack"),
            &[args[0].runtime.payload().into(), args[1].runtime.payload().into()],
            "struct_pack",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_struct_pack returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(val, tag_const(state, TAG_TUPLE)))
}

fn emit_struct_pack_into<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let val = state
        .builder
        .build_call(
            state.rt.get("pyib_struct_pack_into"),
            &[
                args[0].runtime.payload().into(),
                args[1].runtime.payload().into(),
                args[1].runtime.tag().into(),
                args[2].runtime.payload().into(),
                args[3].runtime.payload().into(),
            ],
            "struct_pack_into",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_struct_pack_into returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(val, tag_const(state, TAG_TUPLE)))
}

fn emit_struct_unpack_from<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let exact = state
        .builder
        .build_float_to_signed_int(args[3].runtime.payload(), state.i32_type, "struct_exact")
        .map_err(builder_error)?;
    let val = state
        .builder
        .build_call(
            state.rt.get("pyib_struct_unpack_from"),
            &[
                args[0].runtime.payload().into(),
                args[1].runtime.payload().into(),
                args[1].runtime.tag().into(),
                args[2].runtime.payload().into(),
                exact.into(),
            ],
            "struct_unpack_from",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_struct_unpack_from returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(val, tag_const(state, TAG_TUPLE)))
}

fn emit_struct_iter_unpack<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let val = state
        .builder
        .build_call(
            state.rt.get("pyib_struct_iter_unpack"),
            &[
                args[0].runtime.payload().into(),
                args[1].runtime.payload().into(),
                args[1].runtime.tag().into(),
            ],
            "struct_iter_unpack",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_struct_iter_unpack returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(val, tag_const(state, TAG_TUPLE)))
}

fn call_rt_f64<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    sym: &str,
    args: &[inkwell::values::BasicMetadataValueEnum<'ctx>],
    out_tag: u64,
) -> Result<RuntimeValue<'ctx>, String> {
    let val = state
        .builder
        .build_call(state.rt.get(sym), args, sym)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, format!("{sym} returned void")))?
        .into_float_value();
    Ok(RuntimeValue::new(val, tag_const(state, out_tag)))
}

fn zlib_members() -> Vec<StdlibMember> {
    vec![
        function("version", Arity::Exactly(0), TAG_STRING, emit_zlib_version),
        function("adler32", Arity::Exactly(2), TAG_TUPLE, emit_zlib_adler32).with_lists(),
        function("crc32", Arity::Exactly(2), TAG_TUPLE, emit_zlib_crc32).with_lists(),
        function("compress", Arity::Exactly(3), TAG_TUPLE, emit_zlib_compress).with_lists(),
        function("decompress", Arity::Exactly(2), TAG_TUPLE, emit_zlib_decompress).with_lists(),
        function("compressobj_new", Arity::Exactly(6), TAG_TUPLE, emit_zlib_compressobj_new).with_lists(),
        function("compressobj_compress", Arity::Exactly(2), TAG_TUPLE, emit_zlib_compressobj_compress).with_lists(),
        function("compressobj_flush", Arity::Exactly(2), TAG_TUPLE, emit_zlib_compressobj_flush).with_lists(),
        function("decompressobj_new", Arity::Exactly(2), TAG_TUPLE, emit_zlib_decompressobj_new).with_lists(),
        function("decompressobj_decompress", Arity::Exactly(3), TAG_TUPLE, emit_zlib_decompressobj_decompress).with_lists(),
        function("decompressobj_flush", Arity::Exactly(1), TAG_TUPLE, emit_zlib_decompressobj_flush).with_lists(),
        function("obj_free", Arity::Exactly(1), TAG_NONE, emit_zlib_obj_free),
    ]
}

fn emit_zlib_version<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, _args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_zlib_version", &[], TAG_STRING)
}
fn emit_zlib_adler32<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_zlib_adler32", &[args[0].runtime.payload().into(), args[0].runtime.tag().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_zlib_crc32<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_zlib_crc32", &[args[0].runtime.payload().into(), args[0].runtime.tag().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_zlib_compress<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_zlib_compress", &[args[0].runtime.payload().into(), args[0].runtime.tag().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into()], TAG_TUPLE)
}
fn emit_zlib_decompress<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_zlib_decompress", &[args[0].runtime.payload().into(), args[0].runtime.tag().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_zlib_compressobj_new<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_zlib_compressobj_new", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), args[3].runtime.payload().into(), args[4].runtime.payload().into(), args[5].runtime.payload().into(), args[5].runtime.tag().into()], TAG_TUPLE)
}
fn emit_zlib_compressobj_compress<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_zlib_compressobj_compress", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[1].runtime.tag().into()], TAG_TUPLE)
}
fn emit_zlib_compressobj_flush<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_zlib_compressobj_flush", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_zlib_decompressobj_new<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_zlib_decompressobj_new", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[1].runtime.tag().into()], TAG_TUPLE)
}
fn emit_zlib_decompressobj_decompress<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_zlib_decompressobj_decompress", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[1].runtime.tag().into(), args[2].runtime.payload().into()], TAG_TUPLE)
}
fn emit_zlib_decompressobj_flush<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_zlib_decompressobj_flush", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_zlib_obj_free<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, _inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    state.builder.build_call(state.rt.get("pyib_zlib_obj_free"), &[args[0].runtime.payload().into()], "zlib_obj_free").map_err(builder_error)?;
    Ok(RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_NONE)))
}

fn hashlib_members() -> Vec<StdlibMember> {
    vec![
        function("new", Arity::Exactly(6), TAG_TUPLE, emit_hash_new).with_lists(),
        function("update", Arity::Exactly(2), TAG_TUPLE, emit_hash_update).with_lists(),
        function("digest", Arity::Exactly(1), TAG_TUPLE, emit_hash_digest).with_lists(),
        function("copy", Arity::Exactly(1), TAG_TUPLE, emit_hash_copy).with_lists(),
        function("info", Arity::Exactly(1), TAG_TUPLE, emit_hash_info).with_lists(),
        function("pbkdf2_hmac", Arity::Exactly(5), TAG_TUPLE, emit_hash_pbkdf2_hmac).with_lists(),
    ]
}

fn emit_hash_new<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_hash_new", &[
        args[0].runtime.payload().into(),
        args[1].runtime.payload().into(), args[1].runtime.tag().into(),
        args[2].runtime.payload().into(),
        args[3].runtime.payload().into(), args[3].runtime.tag().into(),
        args[4].runtime.payload().into(), args[4].runtime.tag().into(),
        args[5].runtime.payload().into(), args[5].runtime.tag().into(),
    ], TAG_TUPLE)
}
fn emit_hash_update<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_hash_update", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[1].runtime.tag().into()], TAG_TUPLE)
}
fn emit_hash_digest<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_hash_digest", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_hash_copy<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_hash_copy", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_hash_info<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_hash_info", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_hash_pbkdf2_hmac<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_hash_pbkdf2_hmac", &[
        args[0].runtime.payload().into(),
        args[1].runtime.payload().into(), args[1].runtime.tag().into(),
        args[2].runtime.payload().into(), args[2].runtime.tag().into(),
        args[3].runtime.payload().into(),
        args[4].runtime.payload().into(),
    ], TAG_TUPLE)
}

fn sqlite3_members() -> Vec<StdlibMember> {
    vec![
        function("version", Arity::Exactly(0), TAG_STRING, emit_sqlite_version),
        function("open", Arity::Exactly(1), TAG_TUPLE, emit_sqlite_open).with_lists(),
        function("close", Arity::Exactly(1), TAG_TUPLE, emit_sqlite_close).with_lists(),
        function("in_transaction", Arity::Exactly(1), TAG_BOOL, emit_sqlite_in_transaction),
        function("total_changes", Arity::Exactly(1), TAG_INT, emit_sqlite_total_changes),
        function("exec_script", Arity::Exactly(2), TAG_TUPLE, emit_sqlite_exec_script).with_lists(),
        function("query", Arity::Exactly(3), TAG_TUPLE, emit_sqlite_query).with_lists().with_dicts(),
    ]
}

fn emit_sqlite_version<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, _args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_sqlite_version", &[], TAG_STRING)
}
fn emit_sqlite_open<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_sqlite_open", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_sqlite_close<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_sqlite_close", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_sqlite_in_transaction<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_sqlite_in_transaction", &[args[0].runtime.payload().into()], TAG_BOOL)
}
fn emit_sqlite_total_changes<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_sqlite_total_changes", &[args[0].runtime.payload().into()], TAG_INT)
}
fn emit_sqlite_exec_script<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_sqlite_exec_script", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_sqlite_query<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_sqlite_query", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), args[2].runtime.tag().into()], TAG_TUPLE)
}

fn emit_posix_urandom<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_posix_urandom", &[args[0].runtime.payload().into()], TAG_TUPLE)
}

fn emit_random_getstate<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, _args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_random_getstate", &[], TAG_TUPLE)
}

fn emit_random_setstate<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, _inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    state.builder.build_call(state.rt.get("pyib_random_setstate"), &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], "random_setstate").map_err(builder_error)?;
    Ok(RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_NONE)))
}

fn random_raw_members() -> Vec<StdlibMember> {
    vec![
        function("seed", Arity::Between(0, 1), TAG_NONE, emit_random_seed),
        function("random", Arity::Exactly(0), TAG_FLOAT, emit_random_random),
        function("getrandbits", Arity::Exactly(1), TAG_INT, emit_random_getrandbits),
        function("getstate", Arity::Exactly(0), TAG_TUPLE, emit_random_getstate).with_lists(),
        function("setstate", Arity::Exactly(2), TAG_NONE, emit_random_setstate),
    ]
}

fn socket_raw_members() -> Vec<StdlibMember> {
    vec![
        function("const", Arity::Exactly(1), TAG_INT, emit_socket_const).posix(),
        function("create", Arity::Exactly(3), TAG_TUPLE, emit_socket_create).posix().with_lists(),
        function("socketpair", Arity::Exactly(3), TAG_TUPLE, emit_socket_socketpair).posix().with_lists(),
        function("close", Arity::Exactly(1), TAG_TUPLE, emit_socket_close).posix().with_lists(),
        function("shutdown", Arity::Exactly(2), TAG_TUPLE, emit_socket_shutdown).posix().with_lists(),
        function("bind", Arity::Exactly(3), TAG_TUPLE, emit_socket_bind).posix().with_lists(),
        function("listen", Arity::Exactly(2), TAG_TUPLE, emit_socket_listen).posix().with_lists(),
        function("accept", Arity::Exactly(3), TAG_TUPLE, emit_socket_accept).posix().with_lists(),
        function("connect", Arity::Exactly(4), TAG_TUPLE, emit_socket_connect).posix().with_lists(),
        function("send", Arity::Exactly(4), TAG_TUPLE, emit_socket_send).posix().with_lists(),
        function("sendto", Arity::Exactly(6), TAG_TUPLE, emit_socket_sendto).posix().with_lists(),
        function("recv", Arity::Exactly(4), TAG_TUPLE, emit_socket_recv).posix().with_lists(),
        function("recvfrom", Arity::Exactly(5), TAG_TUPLE, emit_socket_recvfrom).posix().with_lists(),
        function("getsockname", Arity::Exactly(2), TAG_TUPLE, emit_socket_getsockname).posix().with_lists(),
        function("getpeername", Arity::Exactly(2), TAG_TUPLE, emit_socket_getpeername).posix().with_lists(),
        function("setsockopt_int", Arity::Exactly(4), TAG_TUPLE, emit_socket_setsockopt_int).posix().with_lists(),
        function("getsockopt_int", Arity::Exactly(3), TAG_TUPLE, emit_socket_getsockopt_int).posix().with_lists(),
        function("setblocking", Arity::Exactly(2), TAG_TUPLE, emit_socket_setblocking).posix().with_lists(),
        function("getaddrinfo", Arity::Exactly(6), TAG_TUPLE, emit_socket_getaddrinfo).posix().with_lists(),
        function("gethostname", Arity::Exactly(0), TAG_TUPLE, emit_socket_gethostname).posix().with_lists(),
        function("inet_aton", Arity::Exactly(1), TAG_TUPLE, emit_socket_inet_aton).posix().with_lists(),
        function("inet_ntoa", Arity::Exactly(1), TAG_TUPLE, emit_socket_inet_ntoa).posix().with_lists(),
        function("htons", Arity::Exactly(1), TAG_INT, emit_socket_htons).posix(),
        function("ntohs", Arity::Exactly(1), TAG_INT, emit_socket_ntohs).posix(),
        function("htonl", Arity::Exactly(1), TAG_INT, emit_socket_htonl).posix(),
        function("ntohl", Arity::Exactly(1), TAG_INT, emit_socket_ntohl).posix(),
        function("dup", Arity::Exactly(1), TAG_TUPLE, emit_socket_dup).posix().with_lists(),
    ]
}

fn select_raw_members() -> Vec<StdlibMember> {
    vec![
        function("const", Arity::Exactly(1), TAG_INT, emit_select_const).posix(),
        function("select", Arity::Exactly(4), TAG_TUPLE, emit_select_select).posix().with_lists(),
        function("poll", Arity::Exactly(3), TAG_TUPLE, emit_select_poll).posix().with_lists(),
        function("epoll_create", Arity::Exactly(1), TAG_TUPLE, emit_epoll_create).posix().with_lists(),
        function("epoll_ctl", Arity::Exactly(4), TAG_TUPLE, emit_epoll_ctl).posix().with_lists(),
        function("epoll_wait", Arity::Exactly(3), TAG_TUPLE, emit_epoll_wait).posix().with_lists(),
    ]
}

fn emit_socket_const<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_const", &[args[0].runtime.payload().into()], TAG_INT)
}
fn emit_socket_create<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_create", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_socketpair<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_socketpair", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_close<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_close", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_shutdown<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_shutdown", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_bind<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_bind", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), args[2].runtime.tag().into()], TAG_TUPLE)
}
fn emit_socket_listen<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_listen", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_accept<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_accept", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_connect<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_connect", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), args[2].runtime.tag().into(), args[3].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_send<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_send", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[1].runtime.tag().into(), args[2].runtime.payload().into(), args[3].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_sendto<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_sendto", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[1].runtime.tag().into(), args[2].runtime.payload().into(), args[3].runtime.payload().into(), args[4].runtime.payload().into(), args[4].runtime.tag().into(), args[5].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_recv<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_recv", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), args[3].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_recvfrom<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_recvfrom", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), args[3].runtime.payload().into(), args[4].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_getsockname<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_getsockname", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_getpeername<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_getpeername", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_setsockopt_int<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_setsockopt_int", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), args[3].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_getsockopt_int<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_getsockopt_int", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_setblocking<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_setblocking", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_getaddrinfo<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_getaddrinfo", &[args[0].runtime.payload().into(), args[0].runtime.tag().into(), args[1].runtime.payload().into(), args[1].runtime.tag().into(), args[2].runtime.payload().into(), args[3].runtime.payload().into(), args[4].runtime.payload().into(), args[5].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_gethostname<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, _args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_gethostname", &[], TAG_TUPLE)
}
fn emit_socket_inet_aton<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_inet_aton", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_socket_inet_ntoa<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_inet_ntoa", &[args[0].runtime.payload().into(), args[0].runtime.tag().into()], TAG_TUPLE)
}
fn emit_socket_htons<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_htons", &[args[0].runtime.payload().into()], TAG_INT)
}
fn emit_socket_ntohs<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_ntohs", &[args[0].runtime.payload().into()], TAG_INT)
}
fn emit_socket_htonl<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_htonl", &[args[0].runtime.payload().into()], TAG_INT)
}
fn emit_socket_ntohl<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_ntohl", &[args[0].runtime.payload().into()], TAG_INT)
}
fn emit_socket_dup<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_socket_dup", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_select_const<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_select_const", &[args[0].runtime.payload().into()], TAG_INT)
}
fn emit_select_select<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_select_select", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), args[3].runtime.payload().into()], TAG_TUPLE)
}
fn emit_select_poll<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_select_poll", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into()], TAG_TUPLE)
}
fn emit_epoll_create<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_epoll_create", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_epoll_ctl<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_epoll_ctl", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), args[3].runtime.payload().into()], TAG_TUPLE)
}
fn emit_epoll_wait<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_epoll_wait", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into()], TAG_TUPLE)
}

fn ssl_raw_members() -> Vec<StdlibMember> {
    vec![
        function("const", Arity::Exactly(1), TAG_INT, emit_ssl_const).posix(),
        function("openssl_version", Arity::Exactly(0), TAG_TUPLE, emit_ssl_openssl_version).posix().with_lists(),
        function("ctx_new", Arity::Exactly(1), TAG_TUPLE, emit_ssl_ctx_new).posix().with_lists(),
        function("ctx_free", Arity::Exactly(1), TAG_NONE, emit_ssl_ctx_free).posix(),
        function("ctx_set_verify", Arity::Exactly(2), TAG_TUPLE, emit_ssl_ctx_set_verify).posix().with_lists(),
        function("ctx_set_check_hostname", Arity::Exactly(2), TAG_TUPLE, emit_ssl_ctx_set_check_hostname).posix().with_lists(),
        function("ctx_load_default_verify_paths", Arity::Exactly(1), TAG_TUPLE, emit_ssl_ctx_load_default_verify_paths).posix().with_lists(),
        function("ctx_load_verify_locations", Arity::Exactly(3), TAG_TUPLE, emit_ssl_ctx_load_verify_locations).posix().with_lists(),
        function("ctx_load_cert_chain", Arity::Exactly(4), TAG_TUPLE, emit_ssl_ctx_load_cert_chain).posix().with_lists(),
        function("ctx_set_alpn_protocols", Arity::Exactly(2), TAG_TUPLE, emit_ssl_ctx_set_alpn_protocols).posix().with_lists(),
        function("ctx_set_ciphers", Arity::Exactly(2), TAG_TUPLE, emit_ssl_ctx_set_ciphers).posix().with_lists(),
        function("ctx_set_min_proto_version", Arity::Exactly(2), TAG_TUPLE, emit_ssl_ctx_set_min_proto_version).posix().with_lists(),
        function("ssl_new", Arity::Exactly(4), TAG_TUPLE, emit_ssl_new).posix().with_lists(),
        function("handshake", Arity::Exactly(1), TAG_TUPLE, emit_ssl_handshake).posix().with_lists(),
        function("read", Arity::Exactly(2), TAG_TUPLE, emit_ssl_read).posix().with_lists(),
        function("write", Arity::Exactly(2), TAG_TUPLE, emit_ssl_write).posix().with_lists(),
        function("shutdown", Arity::Exactly(1), TAG_TUPLE, emit_ssl_shutdown).posix().with_lists(),
        function("free", Arity::Exactly(1), TAG_NONE, emit_ssl_free).posix(),
        function("version", Arity::Exactly(1), TAG_TUPLE, emit_ssl_version).posix().with_lists(),
        function("cipher", Arity::Exactly(1), TAG_TUPLE, emit_ssl_cipher).posix().with_lists(),
        function("selected_alpn", Arity::Exactly(1), TAG_TUPLE, emit_ssl_selected_alpn).posix().with_lists(),
        function("getpeercert", Arity::Exactly(2), TAG_TUPLE, emit_ssl_getpeercert).posix().with_lists().with_dicts(),
        function("pending", Arity::Exactly(1), TAG_TUPLE, emit_ssl_pending).posix().with_lists(),
    ]
}

fn emit_ssl_const<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_const", &[args[0].runtime.payload().into()], TAG_INT)
}
fn emit_ssl_openssl_version<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, _args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_openssl_version", &[], TAG_TUPLE)
}
fn emit_ssl_ctx_new<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_ctx_new", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_ctx_free<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, _inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    state.builder.build_call(state.rt.get("pyib_ssl_ctx_free"), &[args[0].runtime.payload().into()], "ssl_ctx_free").map_err(builder_error)?;
    Ok(RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_NONE)))
}
fn emit_ssl_ctx_set_verify<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_ctx_set_verify", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_ctx_set_check_hostname<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_ctx_set_check_hostname", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_ctx_load_default_verify_paths<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_ctx_load_default_verify_paths", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_ctx_load_verify_locations<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_ctx_load_verify_locations", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[1].runtime.tag().into(), args[2].runtime.payload().into(), args[2].runtime.tag().into()], TAG_TUPLE)
}
fn emit_ssl_ctx_load_cert_chain<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_ctx_load_cert_chain", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), args[2].runtime.tag().into(), args[3].runtime.payload().into(), args[3].runtime.tag().into()], TAG_TUPLE)
}
fn emit_ssl_ctx_set_alpn_protocols<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_ctx_set_alpn_protocols", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_ctx_set_ciphers<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_ctx_set_ciphers", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_ctx_set_min_proto_version<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_ctx_set_min_proto_version", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_new<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_new", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[2].runtime.payload().into(), args[3].runtime.payload().into(), args[3].runtime.tag().into()], TAG_TUPLE)
}
fn emit_ssl_handshake<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_handshake", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_read<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_read", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_write<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_write", &[args[0].runtime.payload().into(), args[1].runtime.payload().into(), args[1].runtime.tag().into()], TAG_TUPLE)
}
fn emit_ssl_shutdown<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_shutdown", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_free<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, _inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    state.builder.build_call(state.rt.get("pyib_ssl_free"), &[args[0].runtime.payload().into()], "ssl_free").map_err(builder_error)?;
    Ok(RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_NONE)))
}
fn emit_ssl_version<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_version", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_cipher<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_cipher", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_selected_alpn<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_selected_alpn", &[args[0].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_getpeercert<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_getpeercert", &[args[0].runtime.payload().into(), args[1].runtime.payload().into()], TAG_TUPLE)
}
fn emit_ssl_pending<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, inst: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    call_rt_f64(state, inst, "pyib_ssl_pending", &[args[0].runtime.payload().into()], TAG_TUPLE)
}

fn csv_raw_members() -> Vec<StdlibMember> {
    vec![
        function("reader", Arity::Exactly(1), TAG_LIST, emit_csv_reader).posix().with_lists().keywords(&["delimiter"]),
        function("DictReader", Arity::Exactly(1), TAG_LIST, emit_csv_dictreader).posix().with_lists().with_dicts().keywords(&["delimiter"]),
        function("writer", Arity::Exactly(1), TAG_CSVWRITER, emit_csv_writer).posix().with_lists().keywords(&["delimiter"]),
        function("DictWriter", Arity::Exactly(2), TAG_CSVWRITER, emit_csv_dictwriter).posix().with_lists().with_dicts().keywords(&["delimiter"]),
        integer("QUOTE_MINIMAL", 0),
        integer("QUOTE_ALL", 1),
        integer("QUOTE_NONNUMERIC", 2),
        integer("QUOTE_NONE", 3),
        integer("QUOTE_STRINGS", 4),
        integer("QUOTE_NOTNULL", 5),
    ]
}

fn json_raw_members() -> Vec<StdlibMember> {
    vec![
        untagged_function("loads", Arity::Exactly(1), emit_json_loads).with_lists().with_dicts(),
        untagged_function("load", Arity::Exactly(1), emit_json_load).with_lists().with_dicts(),
        function("dumps", Arity::Between(1, 5), TAG_STRING, emit_json_dumps)
            .keywords(&["indent", "sort_keys", "ensure_ascii", "separators"])
            .with_lists()
            .with_dicts(),
    ]
}

fn posix_module_members() -> Vec<StdlibMember> {
    let mut members = vec![
        value("environ", TAG_DICT, emit_environ_member).with_dicts(),
        function("getuid", Arity::Exactly(0), TAG_FLOAT, emit_getuid).posix(),
        function("getpid", Arity::Exactly(0), TAG_INT, emit_getpid).posix(),
        function("getppid", Arity::Exactly(0), TAG_INT, emit_getppid).posix(),
        function("getgid", Arity::Exactly(0), TAG_INT, emit_getgid).posix(),
        function("getegid", Arity::Exactly(0), TAG_INT, emit_getegid).posix(),
        function("geteuid", Arity::Exactly(0), TAG_INT, emit_geteuid).posix(),
        function("ctermid", Arity::Exactly(0), TAG_STRING, emit_ctermid).posix(),
        function("getlogin", Arity::Exactly(0), TAG_STRING, emit_getlogin).posix(),
        function("strerror", Arity::Exactly(1), TAG_STRING, emit_strerror),
        function("getcwd", Arity::Exactly(0), TAG_STRING, emit_getcwd).posix(),
        function("getcwdb", Arity::Exactly(0), TAG_STRING, emit_getcwd).posix(),
        function("chdir", Arity::Exactly(1), TAG_NONE, emit_chdir).posix(),
        function("mkdir", Arity::Between(1, 2), TAG_NONE, emit_mkdir).posix(),
        function("rmdir", Arity::Exactly(1), TAG_NONE, emit_rmdir).posix(),
        function("remove", Arity::Exactly(1), TAG_NONE, emit_unlink).posix(),
        function("unlink", Arity::Exactly(1), TAG_NONE, emit_unlink).posix(),
        function("rename", Arity::Exactly(2), TAG_NONE, emit_rename).posix(),
        function("replace", Arity::Exactly(2), TAG_NONE, emit_rename).posix(),
        function("chmod", Arity::Exactly(2), TAG_NONE, emit_chmod).posix(),
        function("symlink", Arity::Exactly(2), TAG_NONE, emit_symlink).posix(),
        function("link", Arity::Exactly(2), TAG_NONE, emit_link).posix(),
        function("readlink", Arity::Exactly(1), TAG_STRING, emit_readlink).posix(),
        function("access", Arity::Exactly(2), TAG_BOOL, emit_access).posix(),
        function("cpu_count", Arity::Exactly(0), TAG_INT, emit_cpu_count),
        function("getpriority", Arity::Exactly(2), TAG_INT, emit_getpriority).posix(),
        function("setpriority", Arity::Exactly(3), TAG_NONE, emit_setpriority).posix(),
        function("putenv", Arity::Exactly(2), TAG_NONE, emit_putenv).posix(),
        function("unsetenv", Arity::Exactly(1), TAG_NONE, emit_unsetenv).posix(),
        integer("PRIO_PROCESS", 0),
        integer("PRIO_PGRP", 1),
        integer("PRIO_USER", 2),
        integer("F_OK", 0),
        integer("R_OK", 4),
        integer("W_OK", 2),
        integer("X_OK", 1),
        function("listdir", Arity::Between(0, 1), TAG_LIST, emit_listdir)
            .posix()
            .with_lists(),
        function("uname", Arity::Exactly(0), TAG_TUPLE, emit_os_uname)
            .posix()
            .with_lists(),
        function("times", Arity::Exactly(0), TAG_TUPLE, emit_os_times)
            .posix()
            .with_lists(),
        function("getloadavg", Arity::Exactly(0), TAG_TUPLE, emit_os_getloadavg)
            .posix()
            .with_lists(),
    ];
    members.extend(posix_extra_members());
    members
}

pub(crate) fn registry() -> &'static [StdlibModule] {
    static REGISTRY: OnceLock<Vec<StdlibModule>> = OnceLock::new();
    REGISTRY.get_or_init(build_registry).as_slice()
}

// ---------------------------------------------------------------------------
// Emitter adapters.
//
// Every row above points at a function with the `StdlibCallEmitter` shape. The
// implementations that predate the registry take other shapes, so each gets a
// one-line adapter here rather than a rewrite. A *new* function should be
// written with this signature directly and referenced without an adapter.
// ---------------------------------------------------------------------------

fn emit_environ_member<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_environ_value(state)
}

fn emit_sys_argv_member<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let list = state
        .builder
        .build_call(state.rt.get("pyib_sys_argv"), &[], "sys_argv")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_sys_argv returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(list, tag_const(state, TAG_LIST)))
}

fn emit_sys_output_member<'ctx>(
    state: &mut CompilerState<'ctx>,
    descriptor: u64,
) -> Result<RuntimeValue<'ctx>, String> {
    let handle = state
        .builder
        .build_call(
            state.rt.get("pyib_file_standard"),
            &[state.i32_type.const_int(descriptor, false).into()],
            "standard_output",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_file_standard returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(handle, tag_const(state, TAG_WFILE)))
}

fn emit_sys_stdout_member<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_sys_output_member(state, 1)
}

fn emit_sys_stderr_member<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_sys_output_member(state, 2)
}

fn emit_sys_modules_member<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let dict = state
        .builder
        .build_call(state.rt.get("pyib_dict_new"), &[], "sys_modules")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_dict_new returned void".to_owned())?
        .into_float_value();
    let mut names: std::collections::BTreeSet<String> = std::collections::BTreeSet::new();
    names.insert("__main__".to_owned());
    names.insert("builtins".to_owned());
    names.insert("sys".to_owned());
    for module in state.import_names.values() {
        names.insert(module.clone());
    }
    for name in names {
        let raw = state
            .builder
            .build_global_string_ptr(&name, "sys_mod_name")
            .map_err(builder_error)?
            .as_pointer_value();
        let str_id = state
            .builder
            .build_call(
                state.rt.get("pyib_str_new"),
                &[raw.into(), state.i32_type.const_int(name.len() as u64, false).into()],
                "sys_mod_str",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_str_new returned void".to_owned())?
            .into_float_value();
        state
            .builder
            .build_call(
                state.rt.get("pyib_dict_store"),
                &[
                    dict.into(),
                    str_id.into(),
                    tag_const(state, TAG_STRING).into(),
                    str_id.into(),
                    tag_const(state, TAG_MODULE).into(),
                ],
                "",
            )
            .map_err(builder_error)?;
    }
    Ok(RuntimeValue::new(dict, tag_const(state, TAG_DICT)))
}

fn emit_sys_get_int_max_str_digits<'ctx>(
    state: &mut CompilerState<'ctx>,
    _scratch: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(RuntimeValue::new(
        state.f64_type.const_float(4300.0),
        tag_const(state, TAG_INT),
    ))
}

fn emit_sys_implementation_cache_tag<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(none_value(state))
}

fn emit_sys_implementation_version<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let list = state
        .builder
        .build_call(
            state.rt.get("pyib_list_new_reserved"),
            &[state.i32_type.const_int(5, false).into()],
            "sys_impl_version",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_new_reserved returned void".to_owned())?
        .into_float_value();
    let release = state
        .builder
        .build_global_string_ptr("final", "sys_impl_release")
        .map_err(builder_error)?;
    let release_str = state
        .builder
        .build_call(
            state.rt.get("pyib_str_new"),
            &[
                release.as_pointer_value().into(),
                state.i32_type.const_int(5, false).into(),
            ],
            "sys_impl_release_str",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_new returned void".to_owned())?
        .into_float_value();
    let append = state.rt.get("pyib_list_append");
    let elements = [
        (state.f64_type.const_float(3.0), tag_const(state, TAG_INT)),
        (state.f64_type.const_float(12.0), tag_const(state, TAG_INT)),
        (state.f64_type.const_float(3.0), tag_const(state, TAG_INT)),
        (release_str, tag_const(state, TAG_STRING)),
        (state.f64_type.const_float(0.0), tag_const(state, TAG_INT)),
    ];
    for (payload, tag) in elements {
        state
            .builder
            .build_call(append, &[list.into(), payload.into(), tag.into()], "")
            .map_err(builder_error)?;
    }
    Ok(RuntimeValue::new(list, tag_const(state, TAG_TUPLE)))
}

fn call_time_monotonic<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_call(state.rt.get("pyib_time_monotonic"), &[], "monotonic")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_time_monotonic returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(value, tag_const(state, TAG_FLOAT)))
}

fn call_time_sleep<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let secs = args[0].runtime.payload();
    state
        .builder
        .build_call(state.rt.get("pyib_time_sleep"), &[secs.into()], "")
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(
        state.f64_type.const_float(0.0),
        tag_const(state, TAG_NONE),
    ))
}

fn call_thread_get_ident<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_call(state.rt.get("pyib_thread_get_ident"), &[], "thread_ident")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_thread_get_ident returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_INT)))
}

fn call_thread_start_new_thread<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let func = args[0].runtime;
    let fargs = args[1].runtime;
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_thread_start_new_thread"),
            &[
                func.payload().into(),
                func.tag().into(),
                fargs.payload().into(),
                fargs.tag().into(),
            ],
            "thread_start",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_thread_start_new_thread returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_INT)))
}

fn call_thread_sync_new<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    symbol: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_call(state.rt.get(symbol), &[], symbol)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, &format!("{symbol} returned void")))?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_INT)))
}

fn call_thread_sync_acquire<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    symbol: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_float_to_signed_int(args[0].runtime.payload(), state.i32_type, "lock_id")
        .map_err(builder_error)?;
    let blocking = state
        .builder
        .build_float_to_signed_int(args[1].runtime.payload(), state.i32_type, "lock_blocking")
        .map_err(builder_error)?;
    let timeout = args[2].runtime.payload();
    let ok = state
        .builder
        .build_call(
            state.rt.get(symbol),
            &[id.into(), blocking.into(), timeout.into()],
            symbol,
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, &format!("{symbol} returned void")))?
        .into_int_value();
    let as_f64 = state
        .builder
        .build_signed_int_to_float(ok, state.f64_type, "lock_ok_f64")
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(as_f64, tag_const(state, TAG_BOOL)))
}

fn call_thread_sync_release<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    symbol: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_float_to_signed_int(args[0].runtime.payload(), state.i32_type, "lock_id")
        .map_err(builder_error)?;
    let rc = state
        .builder
        .build_call(state.rt.get(symbol), &[id.into()], symbol)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, &format!("{symbol} returned void")))?
        .into_int_value();
    let failed = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLT,
            rc,
            state.i32_type.const_zero(),
            "lock_rel_failed",
        )
        .map_err(builder_error)?;
    emit_condition_error_check(
        state,
        unit,
        instruction,
        failed,
        EXC_CODE_RUNTIME,
        "release unlocked lock",
    )?;
    Ok(RuntimeValue::new(
        state.f64_type.const_float(0.0),
        tag_const(state, TAG_NONE),
    ))
}

fn call_thread_sync_locked<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    symbol: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_float_to_signed_int(args[0].runtime.payload(), state.i32_type, "lock_id")
        .map_err(builder_error)?;
    let locked = state
        .builder
        .build_call(state.rt.get(symbol), &[id.into()], symbol)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, &format!("{symbol} returned void")))?
        .into_int_value();
    let as_f64 = state
        .builder
        .build_signed_int_to_float(locked, state.f64_type, "lock_locked_f64")
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(as_f64, tag_const(state, TAG_BOOL)))
}

fn call_thread_lock_new<'ctx>(
    state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction, _args: &[StackValueInfo<'ctx>], _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_thread_sync_new(state, instruction, "pyib_thread_lock_new")
}

fn call_thread_lock_acquire<'ctx>(
    state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_thread_sync_acquire(state, instruction, args, "pyib_thread_lock_acquire")
}

fn call_thread_lock_release<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_thread_sync_release(state, unit, instruction, args, "pyib_thread_lock_release")
}

fn call_thread_lock_locked<'ctx>(
    state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_thread_sync_locked(state, instruction, args, "pyib_thread_lock_locked")
}

fn call_thread_rlock_new<'ctx>(
    state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction, _args: &[StackValueInfo<'ctx>], _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_thread_sync_new(state, instruction, "pyib_thread_rlock_new")
}

fn call_thread_rlock_acquire<'ctx>(
    state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_thread_sync_acquire(state, instruction, args, "pyib_thread_rlock_acquire")
}

fn call_thread_rlock_release<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_thread_sync_release(state, unit, instruction, args, "pyib_thread_rlock_release")
}

fn call_thread_rlock_locked<'ctx>(
    state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction, args: &[StackValueInfo<'ctx>], _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    call_thread_sync_locked(state, instruction, args, "pyib_thread_rlock_locked")
}

fn call_weakref_new<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let val = args[0].runtime;
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_weakref_new"),
            &[val.payload().into(), val.tag().into()],
            "weakref_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_weakref_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_INT)))
}

fn call_weakref_alive<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let alive = state
        .builder
        .build_call(
            state.rt.get("pyib_weakref_alive"),
            &[args[0].runtime.payload().into()],
            "weakref_alive",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_weakref_alive returned void".to_owned())?
        .into_int_value();
    let payload = state
        .builder
        .build_unsigned_int_to_float(alive, state.f64_type, "weakref_alive_f64")
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(payload, tag_const(state, TAG_BOOL)))
}

fn call_weakref_get<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let tag_slot = entry_alloca(state, state.i32_type, "weakref_out_tag")?;
    let payload = state
        .builder
        .build_call(
            state.rt.get("pyib_weakref_get"),
            &[args[0].runtime.payload().into(), tag_slot.into()],
            "weakref_get",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_weakref_get returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "weakref_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

fn call_weakref_count<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let val = args[0].runtime;
    let count = state
        .builder
        .build_call(
            state.rt.get("pyib_weakref_count_for"),
            &[val.payload().into(), val.tag().into()],
            "weakref_count",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_weakref_count_for returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(count, tag_const(state, TAG_INT)))
}

fn call_weakref_ids<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let val = args[0].runtime;
    let ids = state
        .builder
        .build_call(
            state.rt.get("pyib_weakref_ids_for"),
            &[val.payload().into(), val.tag().into()],
            "weakref_ids",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_weakref_ids_for returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(ids, tag_const(state, TAG_LIST)))
}

fn call_builtins_repr<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let value = args[0].runtime;
    let text = state
        .builder
        .build_call(
            state.rt.get("pyib_repr_of"),
            &[value.payload().into(), value.tag().into()],
            "builtins_repr",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_repr_of returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(text, tag_const(state, TAG_STRING)))
}

fn call_time_time<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_call(state.rt.get("pyib_time_time"), &[], "time_time")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| error_at(instruction, "pyib_time_time returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(value, tag_const(state, TAG_FLOAT)))
}

fn call_os_getenv<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_getenv(state, unit, instruction, args)
}

/// `os.getenvb(key)`: the environment is str-keyed here, so a bytes key is
/// decoded for the lookup and a str result encoded back to bytes.
fn call_os_getenvb<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let mut args = args.to_vec();
    if let Some(key) = args.first_mut() {
        let original = key.runtime;
        let is_bytes = emit_tag_in(state, original.tag(), &[TAG_BYTES])?;
        key.runtime = emit_branch_value(
            state,
            unit,
            is_bytes,
            |state, _| {
                let status = entry_alloca(state, state.i32_type, "getenvb_status")?;
                let message = entry_alloca(state, state.f64_type, "getenvb_message")?;
                let text = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_bytes_decode_utf8"),
                        &[original.payload().into(), state.i32_type.const_zero().into(), status.into(), message.into()],
                        "getenvb_key",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or("pyib_bytes_decode_utf8 returned void")?
                    .into_float_value();
                Ok(RuntimeValue::new(text, tag_const(state, TAG_STRING)))
            },
            |_, _| Ok(original),
        )?;
        key.known_tag = None;
    }
    let value = emit_getenv(state, unit, instruction, &args)?;
    let is_text = emit_tag_in(state, value.tag(), &[TAG_STRING])?;
    emit_branch_value(
        state,
        unit,
        is_text,
        |state, _| {
            let encoded = state
                .builder
                .build_call(state.rt.get("pyib_str_encode_utf8"), &[value.payload().into()], "getenvb_value")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or("pyib_str_encode_utf8 returned void")?
                .into_float_value();
            Ok(RuntimeValue::new(encoded, tag_const(state, TAG_BYTES)))
        },
        |_, _| Ok(value),
    )
}

fn call_os_path_expanduser<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_path_expanduser(state, unit, args)
}

fn call_os_path_join<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_path_join(state, args)
}

fn call_os_path_basename<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_path_basename(state, args)
}

fn call_os_path_dirname<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_path_dirname(state, args)
}

fn call_os_path_normpath<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_path_normpath(state, unit, args)
}

fn call_pathlib_path<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_pathlib_new(state, unit, instruction, args)
}

fn call_argparse_argument_parser<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_argparser_create(state, unit, instruction, args, names)
}

fn call_argparse_namespace<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_namespace_create(state, unit, instruction, args, names)
}

fn call_argparse_filetype<'ctx>(
    _state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if args.is_empty() {
        return Err(error_at(instruction, "FileType() requires at least one argument"));
    }
    Ok(args[0].runtime)
}

fn call_argparse_argument_error<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let code = state.i32_type.const_int(crate::compiler::emit::exceptions::EXC_CODE_VALUE, false);
    emit_construct_exception(state, unit, code, args)
}

fn call_argparse_argument_type_error<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let code = state.i32_type.const_int(crate::compiler::emit::exceptions::EXC_CODE_VALUE, false);
    emit_construct_exception(state, unit, code, args)
}

fn call_argparse_action<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(none_value(state))
}

fn call_argparse_boolean_optional_action<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(none_value(state))
}

fn call_argparse_help_formatter<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(none_value(state))
}

fn call_argparse_raw_description_formatter<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(none_value(state))
}

fn call_argparse_raw_text_formatter<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(none_value(state))
}

fn call_argparse_argument_defaults_formatter<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(none_value(state))
}

fn call_argparse_metavar_type_formatter<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    _args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(none_value(state))
}

// ---------------------------------------------------------------------------
// Lookups. Everything else in the compiler asks its question here rather than
// carrying its own list of names.
// ---------------------------------------------------------------------------

fn lookup_module(name: &str) -> Option<&'static StdlibModule> {
    registry().iter().find(|module| module.name == name)
}

/// The member `module.name`, whether or not it is available on this target --
/// so the caller can tell "no such member" from "not on this platform".
fn lookup_member(module: &str, name: &str) -> Option<&'static StdlibMember> {
    lookup_module(module)?
        .members
        .iter()
        .find(|member| member.name == name)
}

/// The member `module.name`, if this target has it.
fn available_member(module: &str, name: &str) -> Option<&'static StdlibMember> {
    lookup_member(module, name).filter(|member| member.is_available())
}

/// Split `"os.path.join"` into `("os.path", "join")`.
fn split_qualified(qualified: &str) -> (&str, &str) {
    match qualified.rsplit_once('.') {
        Some((module, member)) => (module, member),
        None => ("", qualified),
    }
}

/// Modules provided natively rather than compiled from source, including
/// submodules like `os.path` that are reached by attribute access.
pub(crate) fn is_builtin_module(name: &str) -> bool {
    lookup_module(name).is_some()
}

pub(crate) fn builtin_module_names() -> Vec<&'static str> {
    registry().iter().map(|module| module.name).collect()
}

/// Native C/POSIX acceleration modules whose registered member list in
/// `stdlib.rs` is authoritative for `try: from <mod> import <name> except ImportError:`.
/// Excludes language-special modules (`typing`, `abc`, `enum`, `__future__`)
/// and package roots (`collections`, `urllib`, `tkinter`, `numpy`, `safetensors`).
pub(crate) fn is_authoritative_native_module(name: &str) -> bool {
    matches!(
        name,
        "_json"
            | "_csv"
            | "_random"
            | "_socket"
            | "_select"
            | "_ssl"
            | "_struct"
            | "_zlib"
            | "_hashlib"
            | "_sqlite3"
            | "_mmap"
            | "posix"
            | "fcntl"
            | "signal"
            | "errno"
    )
}

/// Map from each authoritative native module name to all of its available
/// member names (including underscore-prefixed names).
pub(crate) fn authoritative_native_members() -> HashMap<String, Vec<String>> {
    registry()
        .iter()
        .filter(|module| is_authoritative_native_module(module.name))
        .map(|module| {
            let names = module
                .members
                .iter()
                .filter(|member| member.is_available())
                .map(|member| member.name.to_owned())
                .collect();
            (module.name.to_owned(), names)
        })
        .collect()
}

/// Public (non-underscore) available member names of a native builtin module,
/// used for static `from mod import *` expansion.
pub(crate) fn builtin_module_exports(name: &str) -> Option<Vec<&'static str>> {
    let module = lookup_module(name)?;
    Some(
        module
            .members
            .iter()
            .filter(|m| m.is_available() && !m.name.starts_with('_'))
            .map(|m| m.name)
            .collect(),
    )
}

/// Every available member of every builtin module, in the shape the IR's
/// lowerer reads: `("os.path.join", Callable(Tag::Str))`.
///
/// Derived from the registry rather than listed a second time -- the whole point
/// of the registry is that adding a member is adding a row. The lowerer has to
/// decide whether `os.path.join` is a callable before it can lower the call, and
/// it may not reach into the compiler, so the answer is exported as data.
///
/// Unavailable members are left out rather than reported: on a Windows build
/// `os.path.join` must not resolve at all, and the emitter's own error names the
/// platform when the fallback path reaches it.
pub(crate) fn member_shapes() -> HashMap<String, crate::ir::MemberShape> {
    use crate::ir::MemberShape;
    let mut shapes = HashMap::new();
    for module in registry() {
        for member in &module.members {
            if !member.is_available() {
                continue;
            }
            let shape = match member.kind {
                MemberKind::Text(_) => MemberShape::Value(crate::ir::tags::Tag::Str),
                MemberKind::Bool(_) => MemberShape::Value(crate::ir::tags::Tag::Bool),
                MemberKind::Float(_) => MemberShape::Value(crate::ir::tags::Tag::Float),
                MemberKind::Integer(_) => MemberShape::Value(crate::ir::tags::Tag::Int),
                MemberKind::Value { tag, .. } => MemberShape::Value(lattice_tag(tag)),
                MemberKind::Function { returns, .. } => {
                    MemberShape::Callable(lattice_tag(returns))
                }
            };
            shapes.insert(format!("{}.{}", module.name, member.name), shape);
        }
    }
    shapes
}

/// The lattice tag for a runtime tag the registry declares. `None` -- a return
/// that depends on the arguments, as `os.getenv`'s does -- is `Top`.
fn lattice_tag(returns: Option<u64>) -> crate::ir::tags::Tag {
    use crate::ir::tags::Tag;
    match returns {
        Some(TAG_STRING) => Tag::Str,
        Some(TAG_BOOL) => Tag::Bool,
        Some(TAG_NONE) => Tag::None,
        Some(TAG_FLOAT) => Tag::Number,
        Some(TAG_LIST) => Tag::List,
        Some(TAG_TUPLE) => Tag::Tuple,
        Some(TAG_DICT) => Tag::Dict,
        Some(TAG_PATH) => Tag::Path,
        Some(TAG_FILE) => Tag::File,
        Some(TAG_WFILE) => Tag::WFile,
        Some(TAG_CSVWRITER) => Tag::CsvWriter,
        Some(TAG_PATTERN) => Tag::Pattern,
        Some(TAG_MATCH) => Tag::Match,
        Some(TAG_ARGPARSER) => Tag::Argparser,
        Some(TAG_ARRAY) => Tag::Array,
        Some(TAG_NUMPY_DTYPE) => Tag::NumpyDtype,
        Some(TAG_WIDGET) => Tag::Widget,
        Some(TAG_VAR) => Tag::Var,
        Some(TAG_IMAGE) => Tag::Image,
        _ => Tag::Top,
    }
}

/// The value of `module.member`, when it is a builtin string constant.
pub(crate) fn builtin_string_constant(module: &str, member: &str) -> Option<&'static str> {
    match available_member(module, member)?.kind {
        MemberKind::Text(value) => Some(value),
        _ => None,
    }
}

/// The value of `module.member`, when it is a builtin boolean constant.
pub(crate) fn builtin_bool_constant(module: &str, member: &str) -> Option<bool> {
    match available_member(module, member)?.kind {
        MemberKind::Bool(value) => Some(value),
        _ => None,
    }
}

/// The tag `module.member(...)` evaluates to, for the return-tag inference in
/// `analysis.rs`. `None` means "not known at compile time", which is always
/// safe: it costs a specialisation, not a correct answer.
pub(crate) fn builtin_return_tag(qualified: &str) -> Option<u64> {
    let (module, member) = split_qualified(qualified);
    match available_member(module, member)?.kind {
        MemberKind::Function { returns, .. } => returns,
        _ => None,
    }
}

/// Which runtime tables a *bare* member name implies, for
/// `scan_list_dict_usage`, which sees names before imports are resolved and so
/// cannot qualify them. Answering for any module that has a member of this name
/// only ever turns tables on that would otherwise be missing; the cost of a
/// false positive is an unused table, and the cost of a miss is a compile error
/// at the use site.
pub(crate) fn stdlib_member_needs(name: &str) -> (bool, bool) {
    let mut lists = false;
    let mut dicts = false;
    for module in registry() {
        for member in &module.members {
            if member.name == name && member.is_available() {
                lists |= member.needs_lists;
                dicts |= member.needs_dicts;
            }
        }
    }
    (lists, dicts)
}

/// The strings the builtins need interned before any unit is compiled, since
/// the table is frozen at that point (see `interned_fold_id`).
///
/// Two kinds, and they are gated differently.
///
/// The constants a program can *name* are included only when `referenced`
/// contains the member's name. Seeding all of them made every binary carry the
/// whole registry: a program with no strings at all was paying for
/// `string.hexdigits`, `os.devnull` and `sys.platform`, ~19 constants it had no
/// way to reach. `referenced` over-includes rather than under-includes, and
/// under-including is a compile error rather than a wrong answer, so this is
/// safe to keep tight.
///
/// The literals the builtin *implementations* construct internally are always
/// included. They are not named in the source, so nothing in `referenced` could
/// imply them -- and they are easy to forget: `normpath` builds `"//"`, which
/// only worked while a test happened to contain that literal itself. Eleven
/// bytes in total, which is not worth a second gating rule to save.
pub(crate) fn builtin_constant_texts(referenced: &HashSet<String>) -> Vec<&'static str> {
    let mut texts: Vec<&'static str> = registry()
        .iter()
        .flat_map(|module| module.members.iter())
        .filter(|member| member.is_available())
        .filter(|member| referenced.contains(member.name))
        .filter_map(|member| match member.kind {
            MemberKind::Text(value) => Some(value),
            _ => None,
        })
        .collect();
    texts.extend_from_slice(&["", "/", "//", ".", "..", "HOME", "PATH", ":", "/bin:/usr/bin", "/dev/tty"]);
    texts.sort_unstable();
    texts.dedup();
    texts
}

// ---------------------------------------------------------------------------
// Dispatch.
// ---------------------------------------------------------------------------

/// Bind `module.member`: a nested module, a constant, a value, or a callable.
///
/// Anything not in the registry is an error rather than a fabricated value --
/// for `os` and `sys` that includes members describing a Python installation,
/// which a compiled binary does not have.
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
        push_call_target(unit, CallTarget::ModuleRef);
        return Ok(());
    }

    let Some(found) = lookup_member(module, member) else {
        return Err(error_at(
            instruction,
            format!("'{module}.{member}' is not provided by pyib's builtin '{module}'"),
        ));
    };
    if !found.is_available() {
        return Err(unavailable_error(instruction, module, member, found));
    }

    match found.kind {
        MemberKind::Text(text) => {
            let id = string_id(state, text)?;
            push_string_id(state, unit, id)
        }
        MemberKind::Bool(value) => push_bool(
            state,
            unit,
            state.f64_type.const_float(if value { 1.0 } else { 0.0 }),
        ),
        MemberKind::Float(value) => {
            push_number(state, unit, state.f64_type.const_float(value))
        }
        MemberKind::Integer(value) => push_value(
            state,
            unit,
            RuntimeValue::new(
                state.f64_type.const_float(value as f64),
                tag_const(state, TAG_INT),
            ),
        ),
        MemberKind::Value { emit, .. } => {
            check_needs(state, instruction, &nested, found)?;
            let value = emit(state)?;
            push_value(state, unit, value)
        }
        MemberKind::Function { .. } => {
            push_call_target(unit, CallTarget::Builtin(nested));
            Ok(())
        }
    }
}

/// Call `module.member(...)`, the target a `CallTarget::Builtin` names.
///
/// Arity, availability and table requirements are checked here, from the
/// registry, so an emitter only has to emit.
pub(crate) fn emit_builtin_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    qualified: &str,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let (module, name) = split_qualified(qualified);
    let found = lookup_member(module, name).ok_or_else(|| {
        error_at(
            instruction,
            format!("builtin '{qualified}' is not implemented"),
        )
    })?;
    if !found.is_available() {
        return Err(unavailable_error(instruction, module, name, found));
    }
    let MemberKind::Function { arity, emit, .. } = found.kind else {
        return Err(error_at(
            instruction,
            format!("'{qualified}' is not callable"),
        ));
    };
    // The keyword values ride `args` behind the positional ones, so the arity
    // check counts only the positional prefix.
    let positional = args.len() - names.len();
    if !arity.accepts(positional) {
        return Err(error_at(
            instruction,
            format!("{qualified}() {}, got {positional}", arity.describe()),
        ));
    }
    if let Some(unknown) = names
        .iter()
        .find(|keyword| !found.keywords.contains(&"**") && !found.keywords.contains(&keyword.as_str()))
    {
        return Err(error_at(
            instruction,
            format!("{qualified}() has no '{unknown}' keyword"),
        ));
    }
    check_needs(state, instruction, qualified, found)?;
    emit(state, unit, instruction, args, names)
}

/// Everything `emit_builtin_member` and `emit_builtin_call` would refuse, asked
/// *before* anything is emitted.
///
/// The IR path cannot abandon emission halfway -- the blocks are already on the
/// LLVM function -- so `can_emit` has to reach the same answer this dispatcher
/// would, without emitting. `argc` is `None` for a member being read rather than
/// called.
pub(crate) fn check_member(
    state: &CompilerState<'_>,
    qualified: &str,
    argc: Option<usize>,
    kwnames: &[String],
) -> Result<(), String> {
    if qualified == "enum.Enum" || qualified.ends_with(".Enum") || qualified.ends_with(":Enum") {
        return Err("functional enum creation is not supported (use class syntax)".to_owned());
    }
    let (module, name) = split_qualified(qualified);
    let found = lookup_member(module, name)
        .ok_or_else(|| format!("builtin '{qualified}' is not implemented"))?;
    if !found.is_available() {
        return Err(format!("'{qualified}' is not provided on this target"));
    }
    // `argc` counts everything on the call stack, keyword values included; the
    // arity is over the positional prefix only.
    let positional = argc.map(|count| count - kwnames.len());
    match (positional, found.kind) {
        (Some(count), MemberKind::Function { arity, .. }) if !arity.accepts(count) => {
            return Err(format!("{qualified}() {}, got {count}", arity.describe()));
        }
        (Some(_), MemberKind::Function { .. }) => {}
        (Some(_), _) => return Err(format!("'{qualified}' is not callable")),
        (None, MemberKind::Function { .. }) => {
            return Err(format!("'{qualified}' is a function, not a value"));
        }
        (None, _) => {}
    }
    if let Some(unknown) = kwnames
        .iter()
        .find(|keyword| !found.keywords.contains(&"**") && !found.keywords.contains(&keyword.as_str()))
    {
        return Err(format!("{qualified}() has no '{unknown}' keyword"));
    }
    if found.needs_lists && !state.uses_list {
        return Err(format!("{qualified} needs list support, which this program does not enable"));
    }
    if found.needs_dicts && !state.uses_dict {
        return Err(format!("{qualified} needs dict support, which this program does not enable"));
    }
    Ok(())
}

/// Split `"os.path.join"` into `("os.path", "join")`, for a caller that has the
/// qualified name and needs the pair the emitters take.
pub(crate) fn split_builtin_member(qualified: &str) -> (&str, &str) {
    split_qualified(qualified)
}

/// The tables a member needs are switched on by `scan_list_dict_usage`, which
/// reads the same registry rows. Re-checking here turns a scan that missed the
/// use into a named error rather than a write through a dummy global.
fn check_needs<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
    qualified: &str,
    member: &StdlibMember,
) -> Result<(), String> {
    if member.needs_lists && !state.uses_list {
        return Err(error_at(
            instruction,
            format!("{qualified}() needs list support, which this program does not enable"),
        ));
    }
    if member.needs_dicts && !state.uses_dict {
        return Err(error_at(
            instruction,
            format!("{qualified}() needs dict support, which this program does not enable"),
        ));
    }
    Ok(())
}

fn unavailable_error(
    instruction: &PyInstruction,
    module: &str,
    member: &str,
    found: &StdlibMember,
) -> String {
    match found.availability {
        Availability::Posix => error_at(
            instruction,
            format!(
                "'{module}.{member}' is only implemented for POSIX targets; \
                 Windows path semantics differ enough that sharing one \
                 implementation would give wrong paths"
            ),
        ),
        _ => error_at(
            instruction,
            format!("'{module}.{member}' is not provided on this target"),
        ),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn module_names_are_unique() {
        let mut names = builtin_module_names();
        let count = names.len();
        names.sort_unstable();
        names.dedup();
        assert_eq!(names.len(), count, "a module is registered twice");
    }

    #[test]
    fn member_names_are_unique_within_a_module() {
        for module in registry() {
            let mut names: Vec<&str> = module.members.iter().map(|m| m.name).collect();
            let count = names.len();
            names.sort_unstable();
            names.dedup();
            assert_eq!(
                names.len(),
                count,
                "module '{}' registers a member twice",
                module.name
            );
        }
    }

    /// A submodule is only reachable when its parent is registered too:
    /// `os.path` is found by the `LOAD_ATTR` after `os`.
    #[test]
    fn submodules_have_a_registered_parent() {
        for module in registry() {
            if let Some((parent, _)) = module.name.rsplit_once('.') {
                assert!(
                    lookup_module(parent).is_some(),
                    "submodule '{}' has no parent module '{parent}'",
                    module.name
                );
            }
        }
    }

    /// Every available constant is reachable through the seeding path, given a
    /// program that names it. The table freezes before any unit compiles, so a
    /// member missing here is a compile error the first time someone reads it.
    #[test]
    fn constants_are_interned_before_compilation() {
        let referenced: HashSet<String> = registry()
            .iter()
            .flat_map(|module| module.members.iter())
            .map(|member| member.name.to_owned())
            .collect();
        let texts = builtin_constant_texts(&referenced);
        for module in registry() {
            for member in &module.members {
                if let MemberKind::Text(value) = member.kind {
                    if member.is_available() {
                        assert!(
                            texts.contains(&value),
                            "'{}.{}' is not interned",
                            module.name,
                            member.name
                        );
                    }
                }
            }
        }
    }

    /// ...and a program that names none of them seeds none of them. Without
    /// this the gate could silently stop gating and the only symptom would be
    /// binaries quietly carrying the whole registry again.
    #[test]
    fn unreferenced_constants_are_not_interned() {
        let texts = builtin_constant_texts(&HashSet::new());
        // Only the literals the builtin implementations construct internally,
        // which no source name implies.
        assert_eq!(
            texts,
            vec!["", ".", "..", "/", "//", "/bin:/usr/bin", "/dev/tty", ":", "HOME", "PATH"]
        );

        // Naming one member brings in that member and nothing else.
        let referenced: HashSet<String> = ["hexdigits".to_owned()].into_iter().collect();
        let texts = builtin_constant_texts(&referenced);
        assert!(texts.contains(&"0123456789abcdefABCDEF"));
        assert!(
            !texts.contains(&"/dev/null"),
            "os.devnull is not implied by naming string.hexdigits"
        );
    }

    /// A function that builds a tuple or a list must say so, or it writes
    /// through tables that were never allocated.
    #[test]
    fn tuple_and_list_returns_need_lists() {
        for module in registry() {
            for member in &module.members {
                if let MemberKind::Function {
                    returns: Some(tag), ..
                } = member.kind
                {
                    if tag == TAG_TUPLE || tag == TAG_LIST {
                        assert!(
                            member.needs_lists,
                            "'{}.{}' returns a sequence but does not need the list tables",
                            module.name, member.name
                        );
                    }
                }
            }
        }
    }

    #[test]
    fn qualified_names_split_into_module_and_member() {
        assert_eq!(split_qualified("os.path.join"), ("os.path", "join"));
        assert_eq!(split_qualified("os.getenv"), ("os", "getenv"));
    }

    #[test]
    fn arity_describes_and_accepts() {
        assert!(Arity::Exactly(1).accepts(1));
        assert!(!Arity::Exactly(1).accepts(2));
        assert!(Arity::Between(1, 2).accepts(2));
        assert!(!Arity::Between(1, 2).accepts(3));
        assert!(Arity::AtLeast(1).accepts(9));
        assert!(!Arity::AtLeast(1).accepts(0));
        assert_eq!(Arity::Exactly(0).describe(), "takes no arguments");
    }

    #[test]
    fn known_members_resolve_and_unknown_ones_do_not() {
        assert!(is_builtin_module("os"));
        assert!(is_builtin_module("os.path"));
        assert!(is_builtin_module("string"));
        assert!(is_builtin_module("json"));
        assert!(!is_builtin_module("pickle"));
        assert_eq!(builtin_string_constant("os", "curdir"), Some("."));
        assert_eq!(
            builtin_string_constant("string", "digits"),
            Some("0123456789")
        );
        // Describes a Python installation the compiled binary does not have.
        assert_eq!(builtin_string_constant("sys", "prefix"), None);
        assert_eq!(
            builtin_bool_constant("typing", "TYPE_CHECKING"),
            Some(false)
        );
    }

    #[test]
    fn function_return_tags_come_from_the_registry() {
        if cfg!(target_os = "windows") {
            return;
        }
        assert_eq!(builtin_return_tag("os.path.join"), Some(TAG_STRING));
        assert_eq!(builtin_return_tag("os.path.isabs"), Some(TAG_BOOL));
        assert_eq!(builtin_return_tag("os.path.splitext"), Some(TAG_TUPLE));
        assert_eq!(builtin_return_tag("os.getuid"), Some(TAG_FLOAT));
        // Gives back the caller's default when the name is missing.
        assert_eq!(builtin_return_tag("os.getenv"), None);
        assert_eq!(builtin_return_tag("os.path.nope"), None);
    }

    #[test]
    fn member_needs_are_reported_for_bare_names() {
        if cfg!(target_os = "windows") {
            return;
        }
        assert_eq!(stdlib_member_needs("normpath"), (true, false));
        assert_eq!(stdlib_member_needs("environ"), (false, true));
        assert_eq!(stdlib_member_needs("basename"), (false, false));
        assert_eq!(stdlib_member_needs("not_a_member"), (false, false));
    }
}

// ---------------------------------------------------------------------------
// `math`
// ---------------------------------------------------------------------------

/// Call one of LLVM's floating-point intrinsics on a single argument.
///
/// Through the intrinsic rather than through a pyib runtime function for three
/// reasons: it *is* libm on the platforms pyib targets, a literal argument
/// folds at compile time, and the back end can pick a vector or a hardware
/// instruction where one exists. Declared on first use, like every other
/// external the module needs.
fn emit_libm_unary<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    intrinsic: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = match state.module.get_function(intrinsic) {
        Some(function) => function,
        None => state.module.add_function(
            intrinsic,
            state.f64_type.fn_type(&[state.f64_type.into()], false),
            None,
        ),
    };
    let input = emit_numpy_numeric_operand(state, args[0])?;
    let out = state
        .builder
        .build_call(function, &[input.into()], "math_call")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{intrinsic} returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(out, tag_const(state, TAG_FLOAT)))
}

/// One emitter per member, because `StdlibCallEmitter` is a bare function
/// pointer with nowhere to carry the intrinsic's name.
macro_rules! libm_unary {
    ($($emitter:ident => $intrinsic:literal),* $(,)?) => {
        $(
            fn $emitter<'ctx>(
                state: &mut CompilerState<'ctx>,
                _unit: &mut UnitState<'ctx>,
                _instruction: &PyInstruction,
                args: &[StackValueInfo<'ctx>],
                _names: &[String],
            ) -> Result<RuntimeValue<'ctx>, String> {
                emit_libm_unary(state, args, $intrinsic)
            }
        )*
    };
}

libm_unary! {
    emit_math_sqrt => "llvm.sqrt.f64",
    emit_math_sin => "llvm.sin.f64",
    emit_math_cos => "llvm.cos.f64",
    emit_math_exp => "llvm.exp.f64",
    emit_math_log => "llvm.log.f64",
    emit_math_log2 => "llvm.log2.f64",
    emit_math_log10 => "llvm.log10.f64",
    emit_math_fabs => "llvm.fabs.f64",
}

// The C library's own functions, declared by name: libm is linked into every
// program, and these have no LLVM intrinsic.
libm_unary! {
    emit_math_tan => "tan",
    emit_math_asin => "asin",
    emit_math_acos => "acos",
    emit_math_atan => "atan",
    emit_math_sinh => "sinh",
    emit_math_cosh => "cosh",
    emit_math_tanh => "tanh",
    emit_math_erf => "erf",
    emit_math_erfc => "erfc",
    emit_math_log1p => "log1p",
    emit_math_expm1 => "expm1",
}

/// A two-argument libm function (`atan2`, `hypot`, `copysign`, `fmod`).
fn emit_libm_binary<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let function = match state.module.get_function(name) {
        Some(function) => function,
        None => state.module.add_function(name,
            state.f64_type.fn_type(&[state.f64_type.into(), state.f64_type.into()], false), None),
    };
    let left = emit_numpy_numeric_operand(state, args[0])?;
    let right = emit_numpy_numeric_operand(state, args[1])?;
    let out = state.builder.build_call(function, &[left.into(), right.into()], "math_binary")
        .map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or_else(|| format!("{name} returned void"))?.into_float_value();
    Ok(RuntimeValue::new(out, tag_const(state, TAG_FLOAT)))
}

macro_rules! libm_binary {
    ($($emitter:ident => $name:literal),* $(,)?) => {
        $(
            fn $emitter<'ctx>(
                state: &mut CompilerState<'ctx>,
                _unit: &mut UnitState<'ctx>,
                _instruction: &PyInstruction,
                args: &[StackValueInfo<'ctx>],
                _names: &[String],
            ) -> Result<RuntimeValue<'ctx>, String> {
                emit_libm_binary(state, args, $name)
            }
        )*
    };
}

libm_binary! {
    emit_math_atan2 => "atan2",
    emit_math_hypot => "hypot",
    emit_math_copysign => "copysign",
    emit_math_fmod => "fmod",
}

fn emit_math_trunc<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_math_rounding(state, args, "llvm.trunc.f64")
}

/// `degrees(x)` / `radians(x)`: one multiplication by the constant CPython uses.
fn emit_math_scale<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    factor: f64,
) -> Result<RuntimeValue<'ctx>, String> {
    let input = emit_numpy_numeric_operand(state, args[0])?;
    let out = state.builder.build_float_mul(input, state.f64_type.const_float(factor), "math_scale")
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(out, tag_const(state, TAG_FLOAT)))
}

fn emit_math_degrees<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_math_scale(state, args, 180.0 / std::f64::consts::PI)
}

fn emit_math_radians<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_math_scale(state, args, std::f64::consts::PI / 180.0)
}

/// `isnan` / `isinf` / `isfinite` as a bool: 0 NaN, 1 infinity, 2 finite.
fn emit_math_classify<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    which: u8,
) -> Result<RuntimeValue<'ctx>, String> {
    let value = emit_numpy_numeric_operand(state, args[0])?;
    let fabs = match state.module.get_function("llvm.fabs.f64") {
        Some(function) => function,
        None => state.module.add_function("llvm.fabs.f64", state.f64_type.fn_type(&[state.f64_type.into()], false), None),
    };
    let magnitude = state.builder.build_call(fabs, &[value.into()], "math_abs").map_err(builder_error)?
        .try_as_basic_value().basic().ok_or("llvm.fabs.f64 returned void")?.into_float_value();
    let bit = match which {
        0 => state.builder.build_float_compare(FloatPredicate::UNO, value, value, "math_isnan"),
        1 => state.builder.build_float_compare(FloatPredicate::OEQ, magnitude,
            state.f64_type.const_float(f64::INFINITY), "math_isinf"),
        _ => state.builder.build_float_compare(FloatPredicate::OLT, magnitude,
            state.f64_type.const_float(f64::INFINITY), "math_isfinite"),
    }.map_err(builder_error)?;
    let out = state.builder.build_unsigned_int_to_float(bit, state.f64_type, "math_class")
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(out, tag_const(state, TAG_BOOL)))
}

fn emit_math_isnan<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    emit_math_classify(state, args, 0)
}

fn emit_math_isinf<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    emit_math_classify(state, args, 1)
}

fn emit_math_isfinite<'ctx>(state: &mut CompilerState<'ctx>, _unit: &mut UnitState<'ctx>, _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>], _names: &[String]) -> Result<RuntimeValue<'ctx>, String> {
    emit_math_classify(state, args, 2)
}

/// `isclose(a, b, *, rel_tol=1e-09, abs_tol=0.0)`, CPython's rule:
/// `a == b` (infinities equal only to themselves), else both finite and
/// `|a - b| <= max(rel_tol * max(|a|, |b|), abs_tol)`.
fn emit_math_isclose<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let positional = args.len() - names.len();
    let mut rel_tol = state.f64_type.const_float(1e-9);
    let mut abs_tol = state.f64_type.const_float(0.0);
    for (name, value) in names.iter().zip(&args[positional..]) {
        let number = emit_numpy_numeric_operand(state, *value)?;
        if name == "rel_tol" { rel_tol = number; } else { abs_tol = number; }
    }
    let a = emit_numpy_numeric_operand(state, args[0])?;
    let b = emit_numpy_numeric_operand(state, args[1])?;
    let out = state.builder.build_call(state.rt.get("pyib_math_isclose"),
        &[a.into(), b.into(), rel_tol.into(), abs_tol.into()], "math_isclose")
        .map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("pyib_math_isclose returned void")?.into_float_value();
    Ok(RuntimeValue::new(out, tag_const(state, TAG_BOOL)))
}

fn emit_math_pow<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let function = match state.module.get_function("llvm.pow.f64") {
        Some(function) => function,
        None => state.module.add_function(
            "llvm.pow.f64",
            state
                .f64_type
                .fn_type(&[state.f64_type.into(), state.f64_type.into()], false),
            None,
        ),
    };
    let left = emit_numpy_numeric_operand(state, args[0])?;
    let right = emit_numpy_numeric_operand(state, args[1])?;
    let out = state
        .builder
        .build_call(
            function,
            &[
                left.into(),
                right.into(),
            ],
            "math_pow",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "llvm.pow.f64 returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(out, tag_const(state, TAG_FLOAT)))
}

/// `math.floor` / `math.ceil`, which answer an **int** in Python 3 rather than
/// the float their C counterparts give. The rounding is the intrinsic's; only
/// the tag is this function's contribution, and it is the contribution that
/// needed `TAG_INT` to exist.
fn emit_math_rounding<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    intrinsic: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let rounded = emit_libm_unary(state, args, intrinsic)?;
    Ok(RuntimeValue::new(rounded.payload(), tag_const(state, TAG_INT)))
}

fn emit_math_floor<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_math_rounding(state, args, "llvm.floor.f64")
}

fn emit_math_ceil<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_math_rounding(state, args, "llvm.ceil.f64")
}

/// `math.factorial`, in the runtime rather than as an intrinsic: it is a loop,
/// and it is the one member here that can leave the exact range. It traps there
/// rather than handing back a double that has quietly stopped counting, which
/// is the same bargain `emit_integer_range_check` makes for `*`.
fn emit_math_factorial<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let out = state
        .builder
        .build_call(
            state.rt.get("pyib_math_factorial"),
            &[args[0].runtime.payload().into()],
            "math_factorial",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_math_factorial returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(out, tag_const(state, TAG_INT)))
}

fn emit_capi_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_capi_call_impl(state, args, false)
}
fn emit_capi_numpy_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_capi_call_impl(state, args, true)
}
fn emit_capi_call_impl<'ctx>(
    state: &mut CompilerState<'ctx>, args: &[StackValueInfo<'ctx>], numpy: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let tag_slot = entry_alloca(state, state.i32_type, "capi_tag")?;
    let mut params: Vec<BasicMetadataValueEnum<'ctx>> = Vec::new();
    for arg in args {
        params.push(arg.runtime.payload().into());
        params.push(arg.runtime.tag().into());
    }
    if numpy && args.len() == 3 {
        params.push(state.f64_type.const_float(0.0).into());
        params.push(state.i32_type.const_int(TAG_NONE, false).into());
    }
    params.push(tag_slot.into());
    let symbol = if numpy && args.len() == 5 { "pyib_capi_call_numpy_typed" }
    else if numpy { "pyib_capi_call_numpy" } else if args.len() == 4 {
        "pyib_capi_call_keywords"
    } else {
        "pyib_capi_call"
    };
    let value = state
        .builder
        .build_call(state.rt.get(symbol), &params, "capi_call")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_capi_call returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "capi_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(value, tag))
}
