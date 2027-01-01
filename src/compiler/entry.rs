use super::*;

pub(crate) fn scan_list_dict_usage(units: &[CodeUnit]) -> (bool, bool, bool) {
    let mut uses_list = false;
    let mut uses_dict = false;
    let mut uses_set = false;
    for unit in units {
        // A `*args` parameter arrives as a tuple, which lives in the list
        // tables -- so a program whose only sequence is a vararg still needs
        // them. Without this the tables stay dummy globals and packing the
        // tuple writes through them.
        if unit.vararg_name.is_some() {
            uses_list = true;
        }
        if unit.kwarg_name.is_some() {
            uses_dict = true;
        }
        for instr in &unit.instructions {
            match instr.opname.as_str() {
                // UNPACK_EX collects the starred targets into a fresh list, so
                // it needs the tables even when the program builds no other
                // sequence.
                "BUILD_LIST" | "LIST_EXTEND" | "BUILD_TUPLE" | "UNPACK_SEQUENCE"
                | "UNPACK_EX" => uses_list = true,
                "BUILD_MAP" | "BUILD_CONST_KEY_MAP" => uses_dict = true,
                // Every way a set enters a program: a literal, a comprehension
                // (which builds an empty one and adds to it), and the two
                // constructors below.
                "BUILD_SET" | "SET_ADD" | "SET_UPDATE" => uses_set = true,
                "STORE_NAME" if instr.argrepr.trim() == "$pyib$metaclass$" => {
                    uses_list = true;
                    uses_dict = true;
                }
                "LOAD_CONST" if instr.argval.is_array() => uses_list = true,
                // A bytes constant lives in the list tables.
                "LOAD_CONST" | "RETURN_CONST" if instr.argval.get("__pyib_bytes__").is_some() => {
                    uses_list = true
                }
                // A stdlib member reached by its bare name: `from os.path
                // import normpath` then `normpath(p)`. The registry says which
                // tables it needs, so a name that is also an ordinary local
                // only ever turns on a table that goes unused.
                "LOAD_NAME" | "LOAD_GLOBAL" | "IMPORT_FROM" => {
                    let name = instr.argrepr.trim();
                    match name {
                        "list" | "tuple" | "reversed" | "sum" | "min" | "max" => uses_list = true,
                        // The P2 builtins that build or walk a list: `sorted`
                        // copies, `enumerate`/`zip` build lists of tuples,
                        // `divmod` builds a tuple, and `any`/`all` walk one.
                        "sorted" | "enumerate" | "zip" | "any" | "all" | "divmod" => {
                            uses_list = true
                        }
                        // `dict(pairs)` walks its argument as a list.
                        "dict" => {
                            uses_dict = true;
                            uses_list = true
                        }
                        "globals" => uses_dict = true,
                        "set" | "frozenset" => uses_set = true,
                        "bytes" => uses_list = true,
                        _ => {}
                    }
                    let (lists, dicts) = stdlib_member_needs(name);
                    uses_list |= lists;
                    uses_dict |= dicts;
                }
                "LOAD_ATTR" | "LOAD_METHOD" => {
                    // A method-style load renders as `NULL|self + name`, so take
                    // the last token rather than the whole argrepr.
                    let name = instr
                        .argrepr
                        .rsplit(' ')
                        .next()
                        .unwrap_or(&instr.argrepr)
                        .trim();
                    match name {
                        "append" | "pop" | "count" | "index" | "sort" | "reverse" => {
                            uses_list = true
                        }
                        // `split`/`rsplit`/`splitlines` build a list (and
                        // `partition`/`rpartition` a tuple, which lives in the
                        // same tables); `join` consumes one. All are string
                        // methods here; the `os.path` functions of the same
                        // names are the registry's business below.
                        "split" | "join" | "partition" | "rpartition" | "splitlines"
                        | "rsplit" => uses_list = true,
                        // `.keys()`/`.values()`/`.items()` build a fresh list
                        // (`.items()` a list of tuples), regardless of whether
                        // the program otherwise ever builds one.
                        "keys" | "values" | "items" => uses_list = true,
                        "__abstractmethods__" => {
                            uses_list = true;
                            uses_set = true;
                        }
                        "__prepare__" | "$pyib$metaclass$" => {
                            uses_list = true;
                            uses_dict = true;
                        }
                        // An array's `.shape` is a *tuple*, built on the spot
                        // out of the same tables. Without this a program whose
                        // only sequence is a shape gets dummy list tables, and
                        // `a.shape[0]` refuses with "list subscript on non-list
                        // value" -- which is what it did.
                        "shape" | "read_bytes" | "encode" | "decode" => uses_list = true,
                        _ => {}
                    }
                    // `os.environ` and everything reading it need the dict
                    // tables; `os.path.normpath`, `os.path.splitext` and
                    // `pathlib.Path` need the list tables. Each says so in the
                    // registry rather than here.
                    let (lists, dicts) = stdlib_member_needs(name);
                    uses_list |= lists;
                    uses_dict |= dicts;
                }
                "BUILD_SLICE" | "BINARY_SLICE" => uses_list = true,
                _ => {}
            }
        }
    }
    (uses_list, uses_dict, uses_set)
}

macro_rules! internal_global {
    ($module:expr, $ty:expr, $name:expr) => {{
        let gv = $module.add_global($ty, None, $name);
        gv.set_linkage(Linkage::Internal);
        gv.set_initializer(&$ty.const_zero());
        gv.as_pointer_value()
    }};
}

/// A table the linked runtime reads. Same storage as `internal_global!`, but
/// external so the `extern` declarations in `runtime/pyib_rt.h` bind to it --
/// the reverse of the string table, which the runtime defines and this module
/// declares. Allocation and growth stay in the emitter, so the definition
/// belongs here; `print.c` and `equal.c` only ever read.
///
/// These are defined even in a program that builds no lists or dicts. The
/// runtime is compiled once and names every table, so the linker has to resolve
/// each one; the arm that would read it is simply unreachable, because the
/// corresponding tag cannot occur.
macro_rules! shared_global {
    ($module:expr, $ty:expr, $name:expr) => {{
        let gv = $module.add_global($ty, None, $name);
        gv.set_linkage(Linkage::External);
        gv.set_initializer(&$ty.const_zero());
        gv.as_pointer_value()
    }};
}

/// The LLVM pointer type for a module-owned column, read from the single
/// `crate::runtime_api::COLUMNS` table -- so the emitter and the runtime header
/// cannot disagree about a column's element width the way they did in 53cfd2d.
fn column_ptr_type<'ctx>(context: &'ctx Context, name: &str) -> PointerType<'ctx> {
    let column = crate::runtime_api::COLUMNS
        .iter()
        .find(|column| column.name == name)
        .unwrap_or_else(|| panic!("module-owned column {name} is not in COLUMNS"));
    assert_eq!(
        column.shape,
        crate::runtime_api::Shape::Pointer,
        "{name} is an Array column: it is emitted whole, not as a pointer to rows",
    );
    match column.elem {
        crate::runtime_api::Elem::F64 | crate::runtime_api::Elem::I32 => {
            context.ptr_type(AddressSpace::default())
        }
        crate::runtime_api::Elem::ConstStr => {
            panic!("{name} holds string constants, which are never a pointer column")
        }
    }
}

struct Emitted<'ctx> {
    module: Module<'ctx>,
    ir_report: Option<String>,
}

/// Why a compile attempt stopped.
enum CompileFailure {
    /// A module body would not lower. The module cannot exist, but the program
    /// may still work without it, so the caller retries with it removed.
    ModuleBody(String, String),
    Fatal(String),
}

#[derive(Clone, Debug, Default)]
pub(crate) struct SandboxConfig {
    pub(crate) enabled: bool,
    pub(crate) no_exec: bool,
    pub(crate) allow_read: Vec<String>,
    pub(crate) allow_write: Vec<String>,
}

pub(crate) fn compile<'ctx>(
    context: &'ctx crate::backend::CompilationContext,
    units: &[CodeUnit],
    // What the source frontend derived, when it was the frontend. `None` on the
    // bytecode path, where every one of these facts is a scan over opcodes.
    source: Option<&crate::frontend::SourceProgram>,
    runtime: crate::runtime::Linkage,
    // Building an executable, rather than running in the JIT: the module
    // pipeline then runs at O2, and clang only generates code (aot.rs).
    executable: bool,
    // Install the OS-level sandbox before user module bodies run.
    sandbox: &SandboxConfig,
) -> Result<crate::backend::Compiled<'ctx>, String> {
    let options = CompilerOptions::from_env(executable, sandbox);
    // A module body that will not lower is not necessarily fatal: the module
    // may only be imported from a branch the program never takes.
    // `platformdirs/android.py` is the case in point -- it decorates with
    // `@lru_cache(maxsize=1)`, which pyib does not model, and it is reached
    // only when `$ANDROID_DATA` says the machine is a phone. Dropping it and
    // trying again turns "cannot compile this program" into "cannot compile
    // this module", and every import of it into a trap.
    //
    // Each retry removes at least one module, so this terminates.
    let mut failed: HashSet<String> = HashSet::new();
    loop {
        match compile_once(context.llvm(), units, source, &failed, runtime, &options) {
            Ok(emitted) => {
                return Ok(crate::backend::Compiled::new(
                    context,
                    emitted.module,
                    runtime,
                    emitted.ir_report,
                ));
            }
            Err(CompileFailure::Fatal(message)) => return Err(message),
            Err(CompileFailure::ModuleBody(module, reason)) => {
                eprintln!("note: module '{module}' cannot be built ({reason}); importing it will exit(1)");
                failed.insert(module);
            }
        }
    }
}

fn compile_once<'ctx>(
    context: &'ctx Context,
    units: &[CodeUnit],
    source: Option<&crate::frontend::SourceProgram>,
    already_failed: &HashSet<String>,
    runtime: crate::runtime::Linkage,
    options: &CompilerOptions,
) -> Result<Emitted<'ctx>, CompileFailure> {
    // Reported out of band so the body below can keep using `?` throughout.
    let mut module_failure = None;
    match compile_units_inner(
        context,
        units,
        source,
        already_failed,
        &mut module_failure,
        runtime,
        options,
    ) {
        Ok(compiled) => Ok(compiled),
        Err(message) => Err(match module_failure {
            Some((module, reason)) => CompileFailure::ModuleBody(module, reason),
            None => CompileFailure::Fatal(message),
        }),
    }
}

fn compile_units_inner<'ctx>(
    context: &'ctx Context,
    units: &[CodeUnit],
    source: Option<&crate::frontend::SourceProgram>,
    already_failed: &HashSet<String>,
    module_failure: &mut Option<(String, String)>,
    runtime: crate::runtime::Linkage,
    options: &CompilerOptions,
) -> Result<Emitted<'ctx>, String> {
    // Compiled modules plus the natively provided ones, so both kinds resolve
    // through the same import machinery.
    let mut known_modules: HashSet<String> =
        units.iter().map(|unit| unit.module.clone()).collect();
    known_modules.extend(builtin_module_names().into_iter().map(str::to_owned));

    // The import bindings are needed twice: once to work out what
    // `sys.platform` and `TYPE_CHECKING` are, so the dead arms can go, and
    // again afterwards because the bindings a dead arm made must not survive
    // it. Everything downstream sees only the pruned units.
    let mut units = units.to_vec();
    // A name defined twice in one scope leaves one definition, and it is the
    // last: `class C` with two `def v` ends up with the second, exactly as
    // rebinding a module-level name does. The bridge hands over both, because
    // both are code objects in `co_consts`.
    //
    // Keeping both was two bugs. `infer_function_return_tags` alternated
    // between their answers and never terminated -- a silent spin, fixed in
    // `analysis.rs`. Past that, both units claimed one LLVM function and only
    // one body was emitted, so the module failed verification with "Global is
    // external, but doesn't have external or weak linkage". `@property` plus
    // `@x.setter` is the shape that produces it, which is why real code hits it.
    {
        let mut last: HashMap<String, usize> = HashMap::new();
        for (position, unit) in units.iter().enumerate() {
            last.insert(unit.name.clone(), position);
        }
        let mut position = 0;
        units.retain(|unit| {
            let keep = last.get(&unit.name) == Some(&position);
            position += 1;
            keep
        });
    }
    let (branch_aliases, branch_module_refs) = collect_import_aliases(&units, &known_modules);
    prune_dead_code(&mut units, &branch_aliases, &branch_module_refs);
    prune_unused_modules(&mut units);
    // A module that is gone must stop being importable, or an import left in
    // reachable code would silently resolve to nothing.
    let known_modules: HashSet<String> = units
        .iter()
        .map(|unit| unit.module.clone())
        .chain(builtin_module_names().into_iter().map(str::to_owned))
        .collect();
    let unavailable_modules =
        resolve_unavailable_modules(&mut units, &known_modules, already_failed)?;
    let units = &units[..];

    let import_names = collect_import_names(units);
    let import_from_symbols = collect_import_from_symbols(units);
    let (aliases, module_refs) = collect_import_aliases(units, &known_modules);
    let imported_names: HashSet<String> = aliases
        .keys()
        .chain(module_refs.keys())
        .cloned()
        .collect();
    let declarations = super::declarations::Declarations::from_frontend(units, source, &imported_names);
    let mut classes = declarations.classes.clone();
    let runtime_class_bindings = crate::ir::lower::runtime_class_bindings(units);
    // Attribute names are static in this frontend. Reserve ordinary namespace
    // entries for class stores, without treating instance fields as methods in
    // attribute-type inference. Python protocol slots need separate callbacks.
    let runtime_method_names: HashSet<String> = units.iter().flat_map(|unit| &unit.instructions)
        .filter(|instruction| instruction.opname == "STORE_ATTR")
        .filter_map(extract_name)
        .filter(|name| !name.starts_with("__") && !name.starts_with("$pyib$"))
        .collect();
    resolve_class_bases(&mut classes, &aliases, &module_refs);
    // Recognized builtin aliases need the specific unsupported-base refusal,
    // not the generic runtime-binding diagnostic below (e.g. Text = str).
    check_builtin_subclassing(units, &mut classes)?;
    for (name, info) in &classes {
        if let Some(base) = info.bases.iter().find(|base|
            runtime_class_bindings.contains(*base) || declarations.globals.contains(*base)) {
            return Err(format!("class '{name}' inherits from runtime class binding '{base}'; dynamic bases are not supported"));
        }
    }
    check_class_mros(&classes)?;
    // After the bases resolve, so a subclass's layout can inherit the
    // attributes its base's `__init__` sets.
    assign_attribute_slots(units, &mut classes);
    check_enum_subclassing(&classes)?;
    check_thread_local_classes(&mut classes)?;
    // The other two attribute hooks are not modelled: a class defining one
    // would compile with Python's default behaviour in its place.
    for (name, info) in &classes {
        for hook in ["__getattribute__", "__delattr__"] {
            if info.methods.contains_key(hook) {
                return Err(format!("class '{name}' defines {hook}, which is not supported"));
            }
        }
    }
    check_enum_dynamic_hooks(&classes)?;
    for name in &runtime_class_bindings {
        let info = &classes[name];
        if !info.native_str && !info.native_local && info.enum_kind.is_none()
            && info.bases.iter().any(|base| !classes.contains_key(base) && !base.ends_with(":object")) {
            return Err(format!("decorated class '{name}' requires statically known native bases"));
        }
        if mro_over(&classes, name).iter().any(|base| {
            let info = &classes[base];
            ["__new__", "__init_subclass__", "__mro_entries__"].iter().any(|member|
                info.methods.contains_key(*member) || info.unsupported.contains(*member))
        }) {
            return Err(format!("decorated class '{name}' uses unsupported class-creation hooks"));
        }
    }
    let uses_environ = units.iter().any(|unit| {
        unit.instructions.iter().any(|instr| {
            matches!(instr.opname.as_str(), "LOAD_ATTR" | "LOAD_METHOD")
                && matches!(
                    instr.argrepr.rsplit(' ').next().unwrap_or("").trim(),
                    // Each reads the dict, so each needs it built.
                    "environ" | "environb" | "getenv" | "getenvb" | "expanduser"
                )
        })
    });
    let uses_paths = units.iter().any(|unit| {
        unit.instructions.iter().any(|instr| {
            matches!(instr.opname.as_str(), "LOAD_ATTR" | "LOAD_METHOD" | "LOAD_NAME" | "LOAD_GLOBAL")
                && instr.argrepr.rsplit(' ').next().unwrap_or("").trim() == "Path"
        })
    });
    let uses_tk = units.iter().any(|unit| {
        unit.instructions.iter().any(|instr| {
            instr.opname == "IMPORT_NAME" && extract_name(instr).is_some_and(|name| name.contains("tkinter"))
                || matches!(instr.opname.as_str(), "IMPORT_FROM")
                    && unit.instructions.iter().any(|other| {
                        other.opname == "IMPORT_NAME"
                            && extract_name(other).is_some_and(|n| n.contains("tkinter"))
                    })
        })
    }) || import_names.values().any(|name| name.contains("tkinter"))
        || module_refs.values().any(|name| name.contains("tkinter"))
        || aliases.values().any(|name| name.contains("tkinter"));
    // Readline callbacks (completer, hooks) need the same kind of table of
    // function pointers Tk's trampolines read -- `runtime/readline.c` keeps
    // its own, so a readline program never touches the Tcl stub that traps on
    // a machine built without Tcl headers.
    let uses_readline = units.iter().any(|unit| {
        unit.instructions.iter().any(|instr| {
            instr.opname == "IMPORT_NAME"
                && extract_name(instr).is_some_and(|name| name.contains("readline"))
        })
    }) || import_names.values().any(|name| name.contains("readline"))
        || module_refs.values().any(|name| name.contains("readline"))
        || aliases.values().any(|name| name.contains("readline"));
    let uses_thread_spawn = units.iter().any(|unit| {
        unit.instructions.iter().any(|instr| {
            matches!(
                instr.opname.as_str(),
                "IMPORT_FROM" | "LOAD_ATTR" | "LOAD_METHOD" | "LOAD_GLOBAL" | "LOAD_NAME"
            ) && extract_name(instr).as_deref() == Some("start_new_thread")
        })
    }) || import_names.values().any(|name| name == "start_new_thread")
        || aliases.values().any(|name| name == "start_new_thread");
    let (mut uses_list, uses_dict, uses_set) = declarations.capabilities;
    // A source unit has no opcodes for the scan above to read, so the frontend
    // answers the same question from the HIR it walked.
    // Attribute storage has its own tables, so a class no longer implies a dict.
    // This used to force `uses_dict` on, because an instance kept its attributes
    // in one; a program that defines a class and never writes a dict literal now
    // carries no dict machinery at all.
    //
    // What `uses_dict` still gates is real dict work: `d[k]` in `calls.rs`, and
    // the teardown. A class-only program does none of it -- `emit_attr_slot`
    // reaches an attribute by slot and never calls `pyib_dict_find`.
    // Every exception carries an args tuple, which lives in the list tables --
    // so a program that only raises still needs them.
    if uses_exceptions(units) {
        uses_list = true;
    }

    let module = context.create_module("pyib");
    let builder = context.create_builder();
    let f64_type = context.f64_type();
    let i32_type = context.i32_type();
    let ptr_type = context.ptr_type(AddressSpace::default());
    let stack_type = f64_type.array_type(STACK_DEPTH);
    let tag_stack_type = i32_type.array_type(STACK_DEPTH);

    // The list table lives in the runtime now (runtime/containers.c), like the
    // string table -- so these are declarations, and the linker binds them to
    // the C definitions. `uses_list` no longer gates them at all: allocation
    // moved out, and a program that builds no lists never calls the function
    // that would grow them. It still gates the emitted code paths, which is
    // where it earns its keep.
    let list_value_ptrs_ptr = extern_global(&module, ptr_type, "pyib_list_value_ptrs");
    let list_tag_ptrs_ptr = extern_global(&module, ptr_type, "pyib_list_tag_ptrs");
    let list_lengths_ptr = extern_global(&module, ptr_type, "pyib_list_lengths");

    // One entry per live generator: which function it belongs to, where to
    // resume, its stack pointer, and the two heap buffers holding its frame.
    let generators = collect_generators(units);
    let uses_generators = !generators.is_empty();
    let gen_done_ptr = internal_global!(&module, i32_type, "pyib_gen_done");
    // What the current step is delivering to the suspension it resumes: the
    // argument of `send()`, and `None` for `next()`. One pair for the whole
    // program, written by the step and read by the resume block it lands in --
    // see `Inst::SentValue`.
    let gen_sent_value_ptr = internal_global!(&module, f64_type, "pyib_gen_sent_value");
    let gen_sent_tag_ptr = internal_global!(&module, i32_type, "pyib_gen_sent_tag");
    let (
        gen_kind_ptr,
        gen_state_ptr,
        gen_sp_ptr,
        gen_values_ptr,
        gen_tags_ptr,
        gen_generation_ptr,
        gen_done_flags_ptr,
        next_gen_id_ptr,
        gen_table_capacity_ptr,
        gen_free_head_ptr,
    );
    if uses_generators {
        gen_kind_ptr = internal_global!(&module, ptr_type, "pyib_gen_kind");
        gen_state_ptr = internal_global!(&module, ptr_type, "pyib_gen_state");
        gen_sp_ptr = internal_global!(&module, ptr_type, "pyib_gen_sp");
        gen_values_ptr = internal_global!(&module, ptr_type, "pyib_gen_values");
        gen_tags_ptr = internal_global!(&module, ptr_type, "pyib_gen_tags");
        // The two columns that make a row reusable: what generation it is on,
        // and whether it currently holds a frame at all.
        gen_generation_ptr = internal_global!(&module, ptr_type, "pyib_gen_generation");
        gen_done_flags_ptr = internal_global!(&module, ptr_type, "pyib_gen_done_flags");
        next_gen_id_ptr = internal_global!(&module, i32_type, "pyib_next_gen_id");
        gen_table_capacity_ptr = internal_global!(&module, i32_type, "pyib_gen_table_capacity");
        // Zero means the list is empty, so the head is stored biased by one.
        gen_free_head_ptr = internal_global!(&module, i32_type, "pyib_gen_free_head");
    } else {
        let dummy = internal_global!(&module, ptr_type, "_");
        gen_kind_ptr = dummy;
        gen_state_ptr = dummy;
        gen_sp_ptr = dummy;
        gen_values_ptr = dummy;
        gen_tags_ptr = dummy;
        gen_generation_ptr = dummy;
        gen_done_flags_ptr = dummy;
        next_gen_id_ptr = dummy;
        gen_table_capacity_ptr = dummy;
        gen_free_head_ptr = dummy;
    }

    // The collector's trigger. Declared unconditionally: it is the runtime's
    // own counter, and only a program with generators in it ever bumps it from
    // here.
    let gc_allocated_ptr = extern_global(&module, i32_type, "pyib_gc_allocated");
    // The count that counter is measured against, so a loop header can ask
    // whether a safepoint is due without calling into the runtime to find out.
    let gc_threshold_ptr = extern_global(&module, i32_type, "pyib_gc_threshold");

    // The closure a call is being made through, written by the call site and
    // read by the callee's `COPY_FREE_VARS` before it does anything else.
    //
    // A global rather than an extra parameter, and the reason it is safe is the
    // ordering: the callee copies it into its own frame at entry, so a call it
    // makes later may overwrite the global without disturbing the cells it is
    // already holding. Recursion is the same argument -- each activation has
    // taken its copy before the next writes.
    let current_closure_ptr = internal_global!(&module, f64_type, "pyib_current_closure");

    // Declarations against runtime/containers.c, like the list and dict columns
    // above. These were `internal_global!`s that emitted code minted rows in
    // itself, which is what made the object table the last one whose ids only
    // went up -- a row had nowhere to go when an instance died. Allocation is
    // `pyib_object_new` now, and these two are read-only from here: the class
    // for method dispatch, the attrs id to reach the slots.
    //
    // Unconditional, unlike the internal globals they replace. A declaration
    // nothing references costs nothing in the module, so a program with no
    // classes needs no dummy to point the unused fields at.
    let object_class_ptr = extern_global(&module, ptr_type, "pyib_object_class");
    let object_attrs_ptr = extern_global(&module, ptr_type, "pyib_object_attrs");

    // Declarations against runtime/containers.c, for the same reason as the
    // list columns above.
    let dict_key_values_ptr = extern_global(&module, ptr_type, "pyib_dict_key_values");
    let dict_key_tags_ptr = extern_global(&module, ptr_type, "pyib_dict_key_tags");
    let dict_values_ptr = extern_global(&module, ptr_type, "pyib_dict_values");
    let dict_value_tags_ptr = extern_global(&module, ptr_type, "pyib_dict_value_tags");
    let dict_lengths_ptr = extern_global(&module, ptr_type, "pyib_dict_lengths");

    // Declarations against runtime/containers.c, for the same reason as the
    // list columns above: the range table lives there, and a program that never
    // builds a range never calls the function that would grow it. Unconditional,
    // like the object table's -- a declaration nothing references costs nothing.
    let range_starts_ptr = extern_global(&module, ptr_type, "pyib_range_starts");
    let range_ends_ptr = extern_global(&module, ptr_type, "pyib_range_ends");
    let range_steps_ptr = extern_global(&module, ptr_type, "pyib_range_steps");

    // Attribute storage, same arrangement: defined in runtime/containers.c and
    // named here. An instance used to keep its attributes in a dict, which meant
    // building a key column, hashing every name and laying out a probe table at
    // every construction -- none of which an attribute access ever read, because
    // the slot is fixed at compile time.
    let slot_values_ptr = extern_global(&module, ptr_type, "pyib_slot_values");
    let slot_tags_ptr = extern_global(&module, ptr_type, "pyib_slot_tags");

    let floor_fn = module.add_function(
        "llvm.floor.f64",
        f64_type.fn_type(&[f64_type.into()], false),
        None,
    );
    let printf_fn = module.add_function("printf", i32_type.fn_type(&[ptr_type.into()], true), None);
    let malloc_fn =
        module.add_function("malloc", ptr_type.fn_type(&[i32_type.into()], false), None);
    let realloc_fn = module.add_function(
        "realloc",
        ptr_type.fn_type(&[ptr_type.into(), i32_type.into()], false),
        None,
    );
    let free_fn = module.add_function(
        "free",
        context.void_type().fn_type(&[ptr_type.into()], false),
        None,
    );
    let exit_fn = module.add_function(
        "exit",
        context.void_type().fn_type(&[i32_type.into()], false),
        None,
    );

    let uses_exceptions = uses_exceptions(units);
    let exc_type_ptr = internal_global!(&module, i32_type, "pyib_exc_type");
    let exc_value_ptr = internal_global!(&module, i32_type, "pyib_exc_value");
    let exc_current_ptr = internal_global!(&module, i32_type, "pyib_exc_current");
    let exc_current_value_ptr = internal_global!(&module, i32_type, "pyib_exc_current_value");
    // Exception instances, in the id-table shape lists and dicts use: four
    // parallel columns grown together, starting empty.
    // The three the runtime printer reads are shared; causes stay internal.
    let exc_codes_ptr = shared_global!(&module, column_ptr_type(&context, "pyib_exc_codes"), "pyib_exc_codes");
    let exc_messages_ptr =
        shared_global!(&module, column_ptr_type(&context, "pyib_exc_messages"), "pyib_exc_messages");
    let exc_args_ptr = shared_global!(&module, column_ptr_type(&context, "pyib_exc_args"), "pyib_exc_args");
    let exc_objects_ptr =
        shared_global!(&module, column_ptr_type(&context, "pyib_exc_objects"), "pyib_exc_objects");
    let exc_causes_ptr =
        internal_global!(&module, column_ptr_type(&context, "pyib_exc_causes"), "pyib_exc_causes");
    // The generation column is *shared*: `pyib_exc_index` in runtime/pyib_rt.h
    // checks an id against it, the way it checks every other table's. The link
    // column and the free head stay internal -- only this module and the
    // collector touch them, and the collector is handed their addresses.
    let exc_gens_ptr =
        shared_global!(&module, column_ptr_type(&context, "pyib_exc_gens"), "pyib_exc_gens");
    let exc_links_ptr =
        internal_global!(&module, column_ptr_type(&context, "pyib_exc_links"), "pyib_exc_links");
    let exc_free_head_ptr = internal_global!(&module, i32_type, "pyib_exc_free_head");
    let next_exc_id_ptr = shared_global!(&module, i32_type, "pyib_next_exc_id");
    let exc_table_capacity_ptr = internal_global!(&module, i32_type, "pyib_exc_table_capacity");
    let new_exception_fn = module.add_function(
        "pyib_new_exception",
        i32_type.fn_type(&[i32_type.into(), f64_type.into(), f64_type.into()], false),
        None,
    );
    new_exception_fn.set_linkage(Linkage::Internal);
    let exc_matches_fn = module.add_function(
        "pyib_exc_matches",
        context
            .bool_type()
            .fn_type(&[i32_type.into(), i32_type.into()], false),
        None,
    );
    exc_matches_fn.set_linkage(Linkage::Internal);
    // The class hierarchy is fixed at compile time, so the parent chain
    // `pyib_exc_matches` walks is a constant.
    let exc_classes = collect_exception_classes(&classes)?;
    if let Some(name) = runtime_class_bindings.iter().find(|name| exc_classes.custom.contains_key(*name)) {
        return Err(format!("decorators on exception class '{name}' are not supported"));
    }
    let parents_type = i32_type.array_type(exc_classes.len() as u32);
    let parents_global = module.add_global(parents_type, None, "pyib_exc_parents");
    parents_global.set_linkage(Linkage::External);
    parents_global.set_constant(true);
    let parent_values: Vec<_> = exc_classes
        .parents
        .iter()
        .map(|parent| i32_type.const_int(*parent, false))
        .collect();
    parents_global.set_initializer(&i32_type.const_array(&parent_values));
    let exc_parents_ptr = parents_global.as_pointer_value();

    // Class names by code, for the runtime printer's `repr()`. This is the one
    // thing in `pyib_print_value` that could not simply move to C: the table is
    // program-specific, because a user-defined subclass gets a code appended
    // after the builtins. The emitted printer switched over the codes with a
    // string constant per arm; `runtime/print.c` indexes this instead.
    let class_name_ptrs: Vec<_> = exc_classes
        .names
        .iter()
        .enumerate()
        .map(|(code, name)| {
            let text = context.const_string(name.as_bytes(), true);
            let global =
                module.add_global(text.get_type(), None, &format!("pyib_exc_class_name_{code}"));
            global.set_linkage(Linkage::Internal);
            global.set_constant(true);
            global.set_initializer(&text);
            global.as_pointer_value()
        })
        .collect();
    let class_names_global = module.add_global(
        ptr_type.array_type(class_name_ptrs.len() as u32),
        None,
        "pyib_exc_class_names",
    );
    class_names_global.set_linkage(Linkage::External);
    class_names_global.set_constant(true);
    class_names_global.set_initializer(&ptr_type.const_array(&class_name_ptrs));
    let class_count_global = module.add_global(i32_type, None, "pyib_exc_class_count");
    class_count_global.set_linkage(Linkage::External);
    class_count_global.set_constant(true);
    class_count_global.set_initializer(&i32_type.const_int(class_name_ptrs.len() as u64, false));

    // The user-class hierarchy, for `isinstance` -- the counterpart of the
    // exception table above, and the one thing `pyib_class_is` needs that is
    // a compile-time fact: which class a class descends from. Class indices
    // are `ClassInfo::index` -- the same numbering a `TAG_CLASS` value's
    // payload and the object table's class column use -- so the runtime walks
    // this with the numbers it already holds.
    //
    // Flattened with -1 terminators and an offset per class, because the
    // bases are direct bases only; `pyib_class_is` walks the chain
    // transitively, which is CPython's MRO answer for a grandchild.
    let user_class_count = classes.len();
    if user_class_count as u64 >= crate::ir::builtin_types::BuiltinType::BASE {
        return Err("too many native user classes".to_owned());
    }
    let mut class_bases_offsets: Vec<u64> = vec![0; user_class_count];
    let mut class_bases_flat: Vec<u64> = Vec::new();
    for info in classes.values() {
        class_bases_offsets[info.index as usize] = class_bases_flat.len() as u64;
        for base in &info.bases {
            // A base that never resolved to a live class (an unavailable
            // module) is dropped: it cannot be the class an instance of this
            // one is being tested against.
            if let Some(base_info) = classes.get(base) {
                class_bases_flat.push(base_info.index);
            }
        }
        class_bases_flat.push(!0); // -1
    }
    let user_class_count_global = module.add_global(i32_type, None, "pyib_user_class_count");
    user_class_count_global.set_linkage(Linkage::External);
    user_class_count_global.set_constant(true);
    user_class_count_global
        .set_initializer(&i32_type.const_int(user_class_count as u64, false));
    let class_bases_offsets_global = module.add_global(
        i32_type.array_type(user_class_count as u32),
        None,
        "pyib_user_class_bases_offsets",
    );
    class_bases_offsets_global.set_linkage(Linkage::External);
    class_bases_offsets_global.set_constant(true);
    class_bases_offsets_global.set_initializer(&i32_type.const_array(
        &class_bases_offsets
            .iter()
            .map(|offset| i32_type.const_int(*offset, false))
            .collect::<Vec<_>>(),
    ));
    let class_bases_global = module.add_global(
        i32_type.array_type(class_bases_flat.len() as u32),
        None,
        "pyib_user_class_bases",
    );
    class_bases_global.set_linkage(Linkage::External);
    class_bases_global.set_constant(true);
    class_bases_global.set_initializer(&i32_type.const_array(
        &class_bases_flat
            .iter()
            .map(|base| i32_type.const_int(*base, false))
            .collect::<Vec<_>>(),
    ));

    let snprintf_fn = module.add_function(
        "snprintf",
        i32_type.fn_type(&[ptr_type.into(), i32_type.into(), ptr_type.into()], true),
        None,
    );
    let memcpy_fn = module.add_function(
        "memcpy",
        ptr_type.fn_type(&[ptr_type.into(), ptr_type.into(), i32_type.into()], false),
        None,
    );
    let strlen_fn = module.add_function(
        "strlen",
        i32_type.fn_type(&[ptr_type.into()], false),
        None,
    );
    // The filesystem, kept to the two calls whose interface is a path and an
    // int: no `struct stat`, whose layout pyib would have to assume.
    let mkdir_fn = module.add_function(
        "mkdir",
        i32_type.fn_type(&[ptr_type.into(), i32_type.into()], false),
        None,
    );
    let access_fn = module.add_function(
        "access",
        i32_type.fn_type(&[ptr_type.into(), i32_type.into()], false),
        None,
    );
    // Whole-file reads, via stdio so the size comes from `ftell` rather than
    // `struct stat`. Offsets are `long`, hence i64.
    let i64_type = context.i64_type();
    let getuid_fn = module.add_function("getuid", i32_type.fn_type(&[], false), None);
    let getpid_fn = module.add_function("getpid", i32_type.fn_type(&[], false), None);
    let getppid_fn = module.add_function("getppid", i32_type.fn_type(&[], false), None);
    let getgid_fn = module.add_function("getgid", i32_type.fn_type(&[], false), None);
    let getegid_fn = module.add_function("getegid", i32_type.fn_type(&[], false), None);
    let geteuid_fn = module.add_function("geteuid", i32_type.fn_type(&[], false), None);
    let chdir_fn = module.add_function("chdir", i32_type.fn_type(&[ptr_type.into()], false), None);
    let getpriority_fn = module.add_function("getpriority", i32_type.fn_type(&[i32_type.into(), i32_type.into()], false), None);
    let setpriority_fn = module.add_function("setpriority", i32_type.fn_type(&[i32_type.into(), i32_type.into(), i32_type.into()], false), None);
    let rmdir_fn = module.add_function("rmdir", i32_type.fn_type(&[ptr_type.into()], false), None);
    let unlink_fn = module.add_function("unlink", i32_type.fn_type(&[ptr_type.into()], false), None);
    let rename_fn = module.add_function(
        "rename",
        i32_type.fn_type(&[ptr_type.into(), ptr_type.into()], false),
        None,
    );
    let chmod_fn = module.add_function(
        "chmod",
        i32_type.fn_type(&[ptr_type.into(), i32_type.into()], false),
        None,
    );
    let symlink_fn = module.add_function(
        "symlink",
        i32_type.fn_type(&[ptr_type.into(), ptr_type.into()], false),
        None,
    );
    let readlink_fn = module.add_function(
        "readlink",
        i64_type.fn_type(&[ptr_type.into(), ptr_type.into(), i64_type.into()], false),
        None,
    );
    let link_fn = module.add_function(
        "link",
        i32_type.fn_type(&[ptr_type.into(), ptr_type.into()], false),
        None,
    );
    // `char *getcwd(char *buf, size_t size)`; the size is `size_t`, hence i64.
    let getcwd_fn = module.add_function(
        "getcwd",
        ptr_type.fn_type(&[ptr_type.into(), i64_type.into()], false),
        None,
    );
    let fopen_fn = module.add_function(
        "fopen",
        ptr_type.fn_type(&[ptr_type.into(), ptr_type.into()], false),
        None,
    );
    let fseek_fn = module.add_function(
        "fseek",
        i32_type.fn_type(&[ptr_type.into(), i64_type.into(), i32_type.into()], false),
        None,
    );
    let ftell_fn = module.add_function("ftell", i64_type.fn_type(&[ptr_type.into()], false), None);
    let fread_fn = module.add_function(
        "fread",
        i64_type.fn_type(
            &[
                ptr_type.into(),
                i64_type.into(),
                i64_type.into(),
                ptr_type.into(),
            ],
            false,
        ),
        None,
    );
    let fclose_fn = module.add_function("fclose", i32_type.fn_type(&[ptr_type.into()], false), None);
    // libc's `char **environ`, the process environment. External, so it links
    // against the real one rather than getting an internal copy.
    let environ_ptr = module
        .add_global(ptr_type, None, "environ")
        .as_pointer_value();
    // Dict id of `os.environ`, filled in by `emit_environ_init` before any
    // module body runs.
    let env_dict_ptr = internal_global!(&module, i32_type, "pyib_env_dict");
    // Everything in `runtime/`, declared from the one signature table in
    // `crate::runtime_api`. These are external, so they resolve against
    // libpyib_rt.a at link time instead of being built out of builder calls.
    let rt = declare_runtime(&context, &module);
    // Content equality and three-way lexicographic ordering. Every `==`, `in`,
    // `.count`, `.index`, and dict key probe reaches one of these, and the
    // sequence scans call them from inside a loop, so they stay functions
    // rather than being inlined -- now C ones.
    let string_eq_fn = rt.get("pyib_string_eq");
    // Rendering a value and comparing two structurally both have to recurse
    // into container elements at *runtime*, because an element's tag is not
    // known while emitting. They used to be self-calling functions built here;
    // they are runtime/print.c and runtime/equal.c now, and the id tables they
    // read are declared extern there against the definitions below.
    let print_value_fn = rt.get("pyib_print_value");
    let deep_equal_fn = rt.get("pyib_deep_equal");
    // The string table is defined in the runtime, not here: generated code and
    // the C share one table, so a string built by either side is visible to
    // both. Paths that have not moved yet still append to it inline, which is
    // why the growth policy is duplicated in runtime/strings.c.
    let string_ptrs_ptr = extern_global(&module, ptr_type, "pyib_string_ptrs");
    let string_lengths_ptr = extern_global(&module, ptr_type, "pyib_string_lengths");

    let (mut string_ids, mut string_values) = (declarations.string_ids.clone(), declarations.strings.clone());
    // Same reason as `uses_list` above: `collect_string_constants` reads
    // `LOAD_CONST`, and a source unit's constants are in its IR instead. They
    // are interned first so a program compiled either way lays the table out in
    // source order.
    // Module names, for the `__name__` loads the lowerer turns into constants:
    // a bytecode unit's `LOAD_GLOBAL __name__` never appears as a `LOAD_CONST`,
    // so nothing above would have interned the text the constant carries.
    let module_names: HashSet<String> = units.iter().map(|unit| unit.module.clone()).collect();
    for module in &module_names {
        intern_string(&mut string_ids, &mut string_values, module);
    }
    for name in runtime_class_bindings.iter().chain(&crate::ir::lower::deleted_globals(units)) {
        let bare = name.rsplit(':').next().unwrap_or(name);
        intern_string(&mut string_ids, &mut string_values, &format!("name '{bare}' is not defined"));
    }
    // The UnboundLocalError of each checked local read (`CheckBound` on
    // `$local:name`) and of each `del` of a local, which checks the same way;
    // raised with a message interned like the NameError above.
    for unit in units {
        for instruction in &unit.instructions {
            if instruction.argrepr == crate::ir::lower::UNBOUND_CHECK || instruction.opname == "DELETE_FAST" {
                if let Some(name) = extract_name(instruction) {
                    let message = crate::ir::lower::unbound_local_message(&name);
                    intern_string(&mut string_ids, &mut string_values, &message);
                }
            }
        }
    }
    // With a `__setattr__` override, `obj.x = v` lowers to the call
    // `obj.__setattr__("x", v)`, whose name is a string constant the bytecode
    // never held (`lower_attribute_store`).
    if classes.values().any(|info| info.methods.contains_key("__setattr__")) {
        for unit in units {
            for instruction in &unit.instructions {
                if instruction.opname == "STORE_ATTR" {
                    if let Some(name) = extract_name(instruction) {
                        intern_string(&mut string_ids, &mut string_values, &name);
                    }
                }
            }
        }
    }
    if !runtime_method_names.is_empty() {
        for message in ["method cannot bind these arguments", "object has no such attribute"] {
            intern_string(&mut string_ids, &mut string_values, message);
        }
    }
    // Reserve stable ids for the strings the runtime `str()`/f-string conversions
    // need for booleans and None.
    let true_string_id = intern_string(&mut string_ids, &mut string_values, "True");
    let false_string_id = intern_string(&mut string_ids, &mut string_values, "False");
    let none_string_id = intern_string(&mut string_ids, &mut string_values, "None");
    // Builtin constants are ordinary interned strings; the table is frozen once
    // unit compilation starts, so they have to be reserved here -- but only the
    // ones this program could name. Seeding the whole registry meant a program
    // with no strings in it still carried `string.hexdigits` and `os.devnull`.
    let referenced = referenced_names(units);
    for text in builtin_constant_texts(&referenced) {
        intern_string(&mut string_ids, &mut string_values, text);
    }
    // `a.dtype` is a string in pyib, and the three it can be are chosen by a
    // runtime select over interned ids -- so they have to be in the table
    // before it freezes. Gated on the name being mentioned, for the same reason
    // the builtin constants above are: a program that never asks for a dtype
    // should not carry three strings for one.
    if referenced.contains("dtype") {
        for text in ["float64", "int64", "bool", "float16", "int8", "float32"] {
            intern_string(&mut string_ids, &mut string_values, text);
        }
    }
    // Messages for the exceptions pyib raises itself. Every builtin operation
    // that raises checks `uses_exceptions` first and exits silently without it,
    // so in a program with no exception constructs none of these is reachable.
    // The empty string is seeded either way: it is the message an argument-less
    // exception carries, and other paths want it too.
    intern_string(&mut string_ids, &mut string_values, "");
    intern_string(&mut string_ids, &mut string_values, "unhashable type");
    if uses_generators {
        intern_string(&mut string_ids, &mut string_values, "generator raised StopIteration");
    }
    if classes.values().any(|info| info.native_tuple_fields.is_some()) {
        intern_string(&mut string_ids, &mut string_values, "__repr__ returned non-string");
        intern_string(&mut string_ids, &mut string_values, "__str__ returned non-string");
        intern_string(&mut string_ids, &mut string_values, "__bool__ should return bool");
    }
    for (class_name, info) in &classes {
        if let Some(missing) = info.abstract_methods.as_ref().filter(|m| !m.is_empty()) {
            let short = class_name.rsplit(&[':', '.'][..]).next().unwrap_or(class_name);
            let noun = if missing.len() == 1 { "method" } else { "methods" };
            let quoted: Vec<String> = missing.iter().map(|n| format!("'{n}'")).collect();
            let message = format!(
                "Can't instantiate abstract class {short} without an implementation for abstract {noun} {}",
                quoted.join(", ")
            );
            intern_string(&mut string_ids, &mut string_values, &message);
        }
    }
    if classes.values().any(|info| info.native_local) {
        intern_string(&mut string_ids, &mut string_values, "__init__() should return None");
    }
    // What an instance of a class defining neither `__str__` nor `__repr__`
    // renders as. Reserved here because the table is frozen before any unit is
    // compiled, and the dispatch function in `dunder.rs` is emitted after that.
    if !classes.is_empty() {
        intern_string(&mut string_ids, &mut string_values, "<object>");
    }
    // Class-level constants that are strings must be interned before the table
    // freezes, exactly as module-level string constants are. Without this
    // `string_id` at `C.NAME`'s load site would fail with "missing from string
    // table". This is Stage 0 of `DESIGN.md#enums`.
    for info in classes.values() {
        for value in info.class_consts.values() {
            if let JsonValue::String(text) = value {
                if !text.starts_with("<code object ") {
                    intern_string(&mut string_ids, &mut string_values, text);
                }
            }
        }
    }
    // Enum member names and string values (Stage 1) — same reason, and also
    // so `Color.RED.name` can be loaded as a string id without a second table.
    // `enum_all_names` (Stage 2) covers aliases too, in class-body order.
    for info in classes.values() {
        if info.enum_kind.is_some() {
            for m in &info.enum_members {
                intern_string(&mut string_ids, &mut string_values, &m.name);
                if let JsonValue::String(text) = &m.value {
                    intern_string(&mut string_ids, &mut string_values, text);
                }
            }
            for (alias, _) in &info.enum_all_names {
                intern_string(&mut string_ids, &mut string_values, alias);
            }
        }
    }
    // The no-argument native str constructor returns the shared empty string,
    // including when its type value arrives indirectly and no literal uses it.
    intern_string(&mut string_ids, &mut string_values, "");
    if uses_exceptions {
        for text in exception_message_texts() {
            intern_string(&mut string_ids, &mut string_values, text);
        }
    }
    // An argparse option's *dest* is derived from its flag at the
    // `add_argument` site (`--count` -> `count`) and is never written out, so
    // it is missing from the table above. The flags themselves are string
    // constants, already interned; derive and intern their dests here, before
    // the table freezes. Gated on the parser class being referenced, matching
    // how `builtin_constant_texts` is. Over-including is harmless (a few bytes);
    // under-including fails the compile with "missing from string table".
    if referenced.contains("ArgumentParser") {
        let dests: Vec<String> = string_values
            .iter()
            .filter(|text| text.starts_with('-'))
            .map(|text| super::builtins::argparse::dest_from_flag(text))
            .collect();
        for dest in dests {
            intern_string(&mut string_ids, &mut string_values, &dest);
        }
    }
    let num_string_constants = string_values.len();

    let function_names = declarations.function_names.clone();

    // User functions return `{payload, tag}`. A bare double forced the caller to
    // guess the tag from static inference, which collapses to a single tag and
    // therefore miscompiles any function returning different types on different
    // paths (`return "yes"` on one branch, `return None` on another).
    let tagged_type = context.struct_type(&[f64_type.into(), i32_type.into()], false);

    let mut functions = HashMap::new();
    for unit in units {
        // Class bodies are never emitted (see the compile loop below), so
        // declaring them would leave an internal function with no body, which
        // fails module verification.
        if classes.contains_key(&unit.name) {
            continue;
        }
        // Each module body becomes its own initialiser; `main` runs them in the
        // order the bridge emitted them, which is imports-first.
        let function_name = if unit.is_module_body {
            format!("py_module_{}", sanitize_ident(&unit.module))
        } else {
            format!("py_fn_{}", sanitize_ident(&unit.name))
        };
        // A generator step takes only the generator id: its arguments were
        // stored into the frame when the generator was built, and each call
        // resumes rather than starts.
        let mut params: Vec<inkwell::types::BasicMetadataTypeEnum> = Vec::new();
        let signature = declarations.signatures.iter().find(|s| s.name == unit.name);
        if generators.contains_key(&unit.name) {
            params.push(i32_type.into());
        } else {
            // One `(value, tag)` pair per positional parameter, plus one more
            // for the `*args` tuple and one for the `**kwargs` dict when the
            // function takes them.
            let pair_count = signature.map_or(unit.arg_count, |s| s.parameters.len())
                + usize::from(unit.vararg_name.is_some())
                + usize::from(unit.kwarg_name.is_some());
            for _ in 0..pair_count {
                params.push(f64_type.into());
                params.push(i32_type.into());
            }
        }
        let function =
            module.add_function(&function_name, tagged_type.fn_type(&params, false), None);
        function.set_linkage(Linkage::Internal);
        functions.insert(unit.name.clone(), function);
    }

    if !functions.contains_key(MAIN_MODULE_BODY) {
        let function = module.add_function("py_main", tagged_type.fn_type(&[], false), None);
        function.set_linkage(Linkage::Internal);
        functions.insert(MAIN_MODULE_BODY.to_owned(), function);
    }

    // The payload of a `TAG_FUNCTION` value: a dense index per plain function,
    // in sorted order so the emitted switch is deterministic. A module body has
    // no value form. Generators passed to method decorators also get an index;
    // emit_direct_call creates their frames instead of calling their step ABI.
    let mut callable_function_names: Vec<String> = units
        .iter()
        .filter(|unit| !unit.is_module_body)
        .filter(|unit| {
            !generators.contains_key(&unit.name)
                || unit.method_decorator_global.is_some()
                || !unit.freevars.is_empty()
        })
        .filter(|unit| !classes.contains_key(&unit.name))
        .map(|unit| unit.name.clone())
        .collect();
    callable_function_names.sort();
    callable_function_names.dedup();
    let function_indices: HashMap<String, u64> = callable_function_names
        .into_iter()
        .enumerate()
        .map(|(index, name)| (name, index as u64))
        .collect();

    // Module bodies in dependency order: imported modules first, main last.
    let module_bodies: Vec<String> = units
        .iter()
        .filter(|unit| unit.is_module_body)
        .map(|unit| unit.name.clone())
        .collect();

    let function_params: HashMap<String, Vec<String>> = units
        .iter()
        .map(|unit| {
            (
                unit.name.clone(),
                unit.varnames
                    .iter()
                    .take(unit.arg_count)
                    .cloned()
                    .collect::<Vec<_>>(),
            )
        })
        .collect();
    let function_varargs: HashMap<String, String> = units
        .iter()
        .filter_map(|unit| {
            unit.vararg_name
                .clone()
                .map(|name| (unit.name.clone(), name))
        })
        .collect();
    let function_kwargs: HashMap<String, String> = units
        .iter()
        .filter_map(|unit| {
            unit.kwarg_name
                .clone()
                .map(|name| (unit.name.clone(), name))
        })
        .collect();
    let function_defaults = declarations.defaults.clone();
    for unit in units {
        if let Some(error) = &unit.method_default_error { return Err(format!("function '{}': {error}", unit.name)); }
    }
    let function_method_defaults = units.iter().filter(|u| !u.method_default_globals.is_empty())
        .map(|u| (u.name.clone(), u.method_default_globals.iter()
            .map(|(parameter, global)| (parameter.clone(), qualify(&u.module, global))).collect())).collect();
    let function_method_decorators: HashMap<String, String> = units.iter().filter_map(|u|
        u.method_decorator_global.as_ref().map(|name| (u.name.clone(), qualify(&u.module, name)))).collect();
    let function_positional_counts = units.iter().map(|u| (u.name.clone(), u.positional_count)).collect();
    let function_posonly_counts = units.iter().map(|u| (u.name.clone(), u.posonly_count)).collect();
    let mut default_names: Vec<_> = units.iter().filter(|u| !u.is_module_body && !classes.contains_key(&u.name))
        .map(|u| u.name.clone()).collect();
    default_names.sort();
    default_names.dedup();
    let default_indices: HashMap<_, _> = default_names.into_iter().enumerate().map(|(i, name)| (name, i as u64)).collect();

    // The function-defaults table, one payload slot per plain function. A slot
    // is written by the `def` that carries defaults and read by any call that
    // omits one of them; it is registered with the collector below so the tuple
    // it names is marked for the life of the program. Zero-length only when the
    // program defines no callable functions, in which case nothing reads it.
    let fn_defaults_type = f64_type.array_type(default_indices.len().max(1) as u32);
    let fn_defaults_global = module.add_global(fn_defaults_type, None, "pyib_fn_defaults");
    fn_defaults_global.set_linkage(Linkage::Internal);
    fn_defaults_global.set_initializer(&fn_defaults_type.const_zero());
    let fn_defaults_ptr = fn_defaults_global.as_pointer_value();

    // Module-level variables live in globals so functions can read them; see
    // `collect_module_globals`. A class bound at run time, or a name some
    // `del` unbinds, starts unset: its reads check for that.
    let deleted_globals = crate::ir::lower::deleted_globals(units);
    let module_globals: HashMap<String, (PointerValue, PointerValue)> =
        declarations.globals.iter().cloned()
            // `collect_module_globals` reads `STORE_NAME` and `STORE_GLOBAL`,
            // which a source unit does not carry; the frontend collected the
            // same set of qualified names while resolving scopes.
            .map(|name| {
                let ident = sanitize_ident(&name);
                let value = internal_global!(&module, f64_type, &format!("pyib_g_{ident}"));
                let tag = internal_global!(&module, i32_type, &format!("pyib_g_{ident}_tag"));
                if runtime_class_bindings.contains(&name) || deleted_globals.contains(&name) {
                    module.get_global(&format!("pyib_g_{ident}_tag")).unwrap()
                        .set_initializer(&i32_type.const_int(TAG_UNSET, false));
                }
                (name, (value, tag))
            })
            .collect();

    check_import_shadowing(units, &aliases, &module_refs, &function_names, &classes)?;
    check_property_setters(units, &classes)?;

    let mut function_return_tags = infer_function_return_tags(units);
    // Calling a generator function yields a generator, whatever the `return`s
    // inside its body say. Recording that here is what keeps the tag on a
    // generator stored in a variable: the specializer reads these tags, and
    // without one the tag is lost at the first block boundary and the loop
    // driving it would read the generator id as a list.
    for name in generators.keys() {
        function_return_tags.insert(name.clone(), Some(TAG_GENERATOR));
    }
    // What each function's parameters are actually called with. Without this
    // every parameter is `Top`, and every operation on one is a runtime
    // dispatch -- see `infer_parameter_types`.
    let parameter_types = infer_parameter_types(
        units,
        &function_names,
        &function_return_tags,
        &crate::ir::Symbols::new(
            aliases.clone(),
            function_names.clone(),
            classes.keys().cloned().collect(),
            module_globals.keys().cloned().collect(),
            generators.keys().cloned().collect(),
            functions.keys().cloned().collect(),
        ),
    );
    let unit_specializations = analyze_units(
        units,
        &function_names,
        &function_return_tags,
        &parameter_types,
    );

    // Name resolution moves off the state and into a std-only struct, so the IR
    // pipeline below can resolve a callee without an LLVM context. The key sets
    // are what resolution reads; the emitter keeps the tables themselves,
    // because it reads their values.
    let enum_members: HashSet<String> = classes
        .values()
        .filter_map(|info| {
            info.enum_kind.is_some().then(|| {
                info.enum_members
                    .iter()
                    .map(|m| m.name.clone())
                    .chain(info.enum_all_names.iter().map(|(name, _)| name.clone()))
                    .collect::<Vec<_>>()
            })
        })
        .flatten()
        .collect();
    let symbols = crate::ir::Symbols::new(
        aliases.clone(),
        function_names.clone(),
        classes.keys().cloned().collect(),
        module_globals.keys().cloned().collect(),
        generators.keys().cloned().collect(),
        functions.keys().cloned().collect(),
    )
    .with_enum_members(enum_members)
    .with_deleted_globals(deleted_globals.clone())
    .with_opaque_methods(units.iter().filter(|u| u.method_decorator_global.is_some())
        .filter_map(|u| u.name.rsplit_once('.').map(|(_, name)| name.to_owned()))
        .chain(runtime_method_names.iter().cloned()).collect())
    // Which names are modules, and what a builtin module's members are. Kept
    // apart from the resolution tables above because they answer a different
    // question, and because the member shapes are derived from the registry
    // rather than from anything this compile discovered.
    .with_modules(
        module_refs.clone(),
        known_modules.clone(),
        member_shapes(),
    )
    // Which names are exception classes, so the lowerer can tell `except
    // ValueError` from a load of an ordinary global. The codes stay here: they
    // are assigned over the whole compile and only codegen reads them.
    .with_exceptions(
        builtin_exception_names(),
        exc_classes.custom.keys().cloned().collect(),
    )
    // Which method names always build a generator. The same predicate
    // `emit_dispatched_call` applies -- every implementation, or none -- and the
    // same reason: dispatch merges its branches into one value, so unless the
    // whole name agrees there is no tag to put back, and the loop driving the
    // result cannot tell a generator from a sequence.
    //
    // Own methods only, which is not a simplification: a class that inherits one
    // resolves to the *base's* qualname, so walking the bases would only count
    // the same implementation twice.
    .with_generator_methods({
        let mut per_name: HashMap<&str, (usize, usize)> = HashMap::new();
        for info in classes.values() {
            for (member, qualname) in &info.methods {
                let seen = per_name.entry(member.as_str()).or_insert((0, 0));
                seen.0 += 1;
                seen.1 += usize::from(generators.contains_key(qualname) && !function_method_decorators.contains_key(qualname)
                    && !runtime_method_names.contains(member));
            }
        }
        per_name
            .into_iter()
            .filter(|(_, (total, generators))| *total == *generators)
            .map(|(name, _)| name.to_owned())
            .collect()
    })
    // Every name a class body binds as something that is *not* an instance
    // attribute: a method, a property, a class-level constant, and the names a
    // class body bound in a way pyib does not model at all. `infer_attr_tags`
    // joins the stores to an attribute and answers a read with the result, and
    // a name in here can be produced by something other than a store -- so the
    // join would be a different answer rather than a narrower one.
    .with_class_members(
        classes
            .values()
            .flat_map(|info| {
                info.methods
                    .keys()
                    .chain(info.properties.keys())
                    .chain(info.class_consts.keys())
                    .chain(info.class_globals.keys())
                    .chain(info.unsupported.iter())
                    .cloned()
            })
            .collect(),
    )
    // The two decorators that change what a call binds first, by bare name.
    // See `Symbols::unbound_methods`.
    .with_unbound_methods(
        classes
            .values()
            .flat_map(|info| info.statics.iter().chain(info.classmethods.iter()).cloned())
            .collect(),
    )
    .with_properties(classes.values().flat_map(|info| info.properties.keys().cloned()).collect())
    .with_string_classes(classes.iter().filter(|(_, info)| info.native_str).map(|(name, _)| name.clone()).collect())
    .with_tuple_classes(classes.iter().filter(|(_, info)| info.tuple_base || info.native_tuple_fields.is_some()).map(|(name, _)| name.clone()).collect());

    let mut state = CompilerState {
        new_optimizations: options.new_optimizations,
        int_functions: HashMap::new(),
        context: &context,
        module,
        builder,
        f64_type,
        i32_type,
        stack_type,
        tag_stack_type,
        tagged_type,
        ptr_type,
        list_value_ptrs_ptr,
        list_tag_ptrs_ptr,
        list_lengths_ptr,
        dict_key_values_ptr,
        dict_key_tags_ptr,
        dict_values_ptr,
        dict_value_tags_ptr,
        dict_lengths_ptr,
        range_starts_ptr,
        range_ends_ptr,
        range_steps_ptr,
        slot_values_ptr,
        slot_tags_ptr,
        floor_fn,
        printf_fn,
        malloc_fn,
        realloc_fn,
        free_fn,
        exit_fn,
        snprintf_fn,
        memcpy_fn,
        strlen_fn,
        mkdir_fn,
        access_fn,
        getuid_fn,
        getpid_fn,
        getppid_fn,
        getgid_fn,
        getegid_fn,
        geteuid_fn,
        chdir_fn,
        getpriority_fn,
        setpriority_fn,
        rmdir_fn,
        unlink_fn,
        rename_fn,
        chmod_fn,
        symlink_fn,
        readlink_fn,
        link_fn,
        getcwd_fn,
        fopen_fn,
        fseek_fn,
        ftell_fn,
        fread_fn,
        fclose_fn,
        environ_ptr,
        env_dict_ptr,
        print_value_fn,
        deep_equal_fn,
        rt,
        string_eq_fn,
        string_ptrs_ptr,
        string_lengths_ptr,
        num_string_constants,
        true_string_id,
        false_string_id,
        none_string_id,
        functions,
        function_indices,
        function_params,
        function_positional_counts,
        function_posonly_counts,
        function_keyword_defaults: HashMap::new(),
        default_indices,
        function_method_defaults,
        function_method_decorators,
        runtime_class_bindings,
        runtime_method_names,
        runtime_method_slots: HashMap::new(),
        function_varargs,
        fn_defaults_ptr,
        function_kwargs,
        function_defaults,
        function_runtime_defaults: HashMap::new(),
        string_ids,
        string_values,
        uses_list,
        uses_dict,
        uses_set,
        uses_paths,
        classes,
        attr_slot_tables: HashMap::new(),
        class_const_value_tables: HashMap::new(),
        class_const_tag_tables: HashMap::new(),
        enum_member_name_tables: HashMap::new(),
        enum_member_value_tables: HashMap::new(),
        enum_member_tag_tables: HashMap::new(),
        module_globals,
        // Filled in below, once the whole-program tags say which globals only
        // ever hold a complex. It cannot be decided here: the answer comes from
        // `ir::Program`, which is lowered further down and needs `state.symbols`
        // to do it.
        complex_globals: HashMap::new(),
        aliases,
        module_refs,
        known_modules,
        gen_kind_ptr,
        gen_state_ptr,
        gen_sp_ptr,
        gen_values_ptr,
        gen_tags_ptr,
        next_gen_id_ptr,
        gen_table_capacity_ptr,
        gen_generation_ptr,
        gen_done_flags_ptr,
        gen_free_head_ptr,
        gc_allocated_ptr,
        gc_threshold_ptr,
        function_gc: false,
        slice_builtin: false,
        current_closure_ptr,
        gen_done_ptr,
        gen_sent_value_ptr,
        gen_sent_tag_ptr,
        generators,
        unavailable_modules,
        import_names,
        import_from_symbols,
        object_class_ptr,
        object_attrs_ptr,
        uses_exceptions,
        defer_propagation: false,
        uses_dynamic_attributes: uses_dynamic_attributes(units),
        uses_thread_spawn,
        pending_compare_join: None,
        outline_calls: false,
        outlined_calls: HashMap::new(),
        uses_collections: units.iter().any(|unit| {
            unit.instructions.iter().any(|instr| {
                instr.opname == "IMPORT_NAME" && instr.argval.as_str() == Some("collections")
            })
        }),
        exc_type_ptr,
        exc_value_ptr,
        exc_current_ptr,
        exc_current_value_ptr,
        exc_codes_ptr,
        exc_messages_ptr,
        exc_args_ptr,
        exc_objects_ptr,
        exc_causes_ptr,
        exc_gens_ptr,
        exc_links_ptr,
        exc_free_head_ptr,
        next_exc_id_ptr,
        exc_table_capacity_ptr,
        new_exception_fn,
        exc_matches_fn,
        exc_parents_ptr,
        exc_classes,
        argparse_defs: Vec::new(),
        argparse_infos: Vec::new(),
        next_argparse_id: 0,
        symbols,
    };

    emit_runtime_method_slots(&mut state)?;
    emit_new_exception_function(&mut state)?;
    emit_exc_matches_function(&mut state)?;
    // Emitted here, before `main`, because it *calls* the class methods and so
    // needs them declared -- which the loop above did -- while their bodies
    // come later in the compile loop. `None` when no class defines `__str__` or
    // `__repr__`, in which case nothing is registered and the runtime keeps its
    // own default.
    let object_text_dispatch = emit_object_text_function(&mut state)?;
    let exc_text_dispatch = emit_exception_text_function(&mut state)?;
    let tuple_text_dispatch = emit_tuple_protocol_function(&mut state, "__repr__")?;
    let tuple_str_dispatch = emit_tuple_protocol_function(&mut state, "__str__")?;
    let tuple_truth_dispatch = emit_tuple_protocol_function(&mut state, "__bool__")?;
    let object_eq_dispatch = emit_object_eq_function(&mut state)?;
    let object_hash_check = emit_object_hash_check_function(&mut state)?;
    let object_hash = emit_object_hash_function(&mut state)?;
    let object_index = emit_object_index_function(&mut state)?;
    emit_local_initializers(&mut state)?;
    // pyib_string_eq, pyib_string_cmp, pyib_print_value and pyib_deep_equal
    // used to be emitted here. They are C now (runtime/strings.c, print.c,
    // equal.c), so there is nothing to build -- the declarations from
    // `declare_runtime` are all the module needs.

    // `PYIB_STRICT=1` restores the old behaviour, where any unit pyib cannot
    // lower fails the whole build.
    let strict_units = std::env::var_os("PYIB_STRICT").is_some();
    let mut stubbed: Vec<(String, String)> = Vec::new();

    let emit_ir_report = options.emit_ir;

    // The whole-program lowering and its two interprocedural fixpoints, in one
    // place -- see `ir::Program`. Built once, from the same units the compile
    // uses, and read by every unit's emission below as well as by the report.
    let ir_timer = crate::telemetry::Span::new("ir_and_analyses");
    #[cfg(all(any(test, feature = "compact-ir"), target_os = "linux", target_pointer_width = "64"))]
    if crate::snapshot::ir_snapshot::capture_lowered(&units, &state.symbols, source.map(|s| &s.funcs)) {
        return Err(crate::snapshot::ir_snapshot::CAPTURED.into());
    }
    let mut ir_program = crate::ir::Program::lower_with_optimizations(
        &units,
        &state.symbols,
        source.map(|source| &source.funcs),
        options.new_optimizations,
    );
    let mut bound_builtin_methods = ir_program.rewrite_bound_builtin_methods();
    let unit_by_name: HashMap<&str, &CodeUnit> = units.iter().map(|u| (u.name.as_str(), u)).collect();
    let mut object_method_arities: HashMap<String, Option<usize>> = HashMap::new();
    for info in state.classes.values() {
        if info.native_tuple_fields.is_some() {
            continue;
        }
        for (mname, qualname) in &info.methods {
            if mname.starts_with("__") && mname.ends_with("__") {
                continue;
            }
            if info.statics.contains(mname)
                || info.classmethods.contains(mname)
                || info.properties.contains_key(mname)
            {
                object_method_arities.insert(mname.clone(), None);
                continue;
            }
            let Some(munit) = unit_by_name.get(qualname.as_str()) else {
                object_method_arities.insert(mname.clone(), None);
                continue;
            };
            if munit.is_generator
                || munit.vararg_name.is_some()
                || munit.kwarg_name.is_some()
                || munit.arg_count == 0
                || munit.arg_count != munit.positional_count
            {
                object_method_arities.insert(mname.clone(), None);
                continue;
            }
            let user_arity = munit.arg_count - 1;
            match object_method_arities.get(mname).copied() {
                None => { object_method_arities.insert(mname.clone(), Some(user_arity)); }
                Some(Some(prev)) if prev == user_arity => {}
                _ => { object_method_arities.insert(mname.clone(), None); }
            }
        }
    }
    let mut bound_object_map: HashMap<String, (usize, Option<String>)> = HashMap::new();
    for (mname, maybe_arity) in object_method_arities {
        let Some(arity) = maybe_arity else { continue };
        let shadowed = state.classes.values().any(|info| {
            info.attr_slots.contains(&mname)
                || info.class_consts.contains_key(&mname)
                || info.properties.contains_key(&mname)
        });
        if !shadowed {
            bound_object_map.insert(mname, (arity, None));
        }
    }
    let uses_dynamic_getattr = ir_program.units().any(|(_, lowered)| {
        let crate::ir::program::Lowered::Ok { func, .. } = lowered else { return false };
        func.blocks.iter().flat_map(|b| &b.insts).any(|i| {
            matches!(i, crate::ir::Inst::CallBuiltin { builtin: crate::ir::Builtin::GetAttr | crate::ir::Builtin::HasAttr, .. })
        })
    });
    bound_builtin_methods.extend(ir_program.rewrite_bound_object_methods(&bound_object_map, uses_dynamic_getattr));
    let mut next_fn_index = state.function_indices.len() as u64;
    let mut bound_method_units: Vec<CodeUnit> = Vec::with_capacity(bound_builtin_methods.len());
    for bm in &bound_builtin_methods {
        let mut params_ty: Vec<inkwell::types::BasicMetadataTypeEnum> = Vec::with_capacity(bm.arity * 2);
        let mut param_names: Vec<String> = Vec::with_capacity(bm.arity);
        for i in 0..bm.arity {
            params_ty.push(f64_type.into());
            params_ty.push(i32_type.into());
            param_names.push(format!("a{i}"));
        }
        let fn_name = format!("py_fn_{}", sanitize_ident(&bm.qualname));
        let llvm_fn = state.module.add_function(&fn_name, tagged_type.fn_type(&params_ty, false), None);
        llvm_fn.set_linkage(Linkage::Internal);
        state.functions.insert(bm.qualname.clone(), llvm_fn);
        state.function_indices.insert(bm.qualname.clone(), next_fn_index);
        next_fn_index += 1;
        state.function_params.insert(bm.qualname.clone(), param_names.clone());
        state.function_positional_counts.insert(bm.qualname.clone(), bm.arity);
        state.function_posonly_counts.insert(bm.qualname.clone(), 0);
        if bm.default_none {
            state.function_defaults.insert(bm.qualname.clone(), vec![serde_json::Value::Null]);
        }
        bound_method_units.push(CodeUnit {
            name: bm.qualname.clone(),
            module: "$bound".to_owned(),
            simple_name: bm.method_name.clone(),
            is_module_body: false,
            is_package: false,
            arg_count: bm.arity,
            positional_count: bm.arity,
            posonly_count: 0,
            method_default_globals: HashMap::new(),
            method_default_error: None,
            method_decorator_global: None,
            runtime_class_bindings: Vec::new(),
            vararg_name: None,
            kwarg_name: None,
            is_generator: false,
            stack_size: 16,
            varnames: param_names,
            freevars: Vec::new(),
            doc: None,
            instructions: Vec::new(),
            exception_table: Vec::new(),
        });
    }
    drop(ir_timer);
    let codegen_facts = CodegenFacts::new(&ir_program);
    state.function_gc = options.new_optimizations
        && ir_program.units().any(|(_, lowered)| {
            matches!(lowered, crate::ir::program::Lowered::Ok { func, tags, .. }
            if !func.is_module_body && !func.is_generator
                && crate::compiler::codegen::has_function_safepoints(func, tags))
        });
    state.slice_builtin = ir_program.units().any(|(_, lowered)| {
        matches!(lowered, crate::ir::program::Lowered::Ok { func, .. }
            if func.blocks.iter().flat_map(|block| &block.insts).any(|inst| matches!(inst,
                crate::ir::Inst::CallBuiltin { builtin: crate::ir::Builtin::Slice, .. })))
    });
    crate::telemetry::metadata(
        serde_json::json!({"analysis_rounds":ir_program.analysis.rounds,
        "converged":ir_program.analysis.converged, "runtime":format!("{runtime:?}"),
        "optimization":options.level, "no_optimization":options.no_opt, "new_optimizations":options.new_optimizations,
        "unit_passes":ir_program.analysis.unit_passes, "unit_caps":ir_program.analysis.unit_caps,
        "functions":declarations.signatures.len(), "target":TargetMachine::get_default_triple().as_str().to_string_lossy(),
        "cpu":TargetMachine::get_host_cpu_name().to_string_lossy()}));
    let emission_timer = crate::telemetry::Span::new("llvm_emission");

    // A global the whole program only ever stores a `complex` into gets a
    // second payload slot, and stops holding a row id at all: the value slot
    // becomes its real part and this new one its imaginary part.
    //
    // DESIGN.md#complex-values, *the carrier*. `z = z**2 + c` at module level computes its
    // parts in registers already and then mints a row purely to have something
    // to *store*, once per iteration; with two slots the store is two doubles
    // and the row is never built. The decision has to be the whole program's,
    // because it changes what a slot means: every load and store of the name,
    // in whatever unit, has to agree, and only the interprocedural join over
    // the stores knows that the name is a complex everywhere. A name joined to
    // anything else -- `Top`, or a number on one path -- is absent here and
    // keeps the one-slot representation.
    //
    // A name is only taken if every load of it in the whole program is one the
    // parts path can answer; `complex_parts_globals` is where that is decided
    // and why.
    //
    // Aliases need no thought: the key is the same `module:name` that
    // `module_globals` and `resolve_ir_name` agree on, so an imported name
    // resolves to the defining module's key and reads the same two slots.
    let complex_globals: HashMap<String, PointerValue> =
        crate::compiler::codegen::complex_parts_globals(&state, &ir_program)
            .into_iter()
            .filter(|key| !state.runtime_class_bindings.contains(key))
            // Method-default reads are made by the argument binder. Keep
            // their globals tagged even when no explicit IR load names them.
            .filter(|key| !state.function_method_defaults.values().any(|defaults| defaults.values().any(|name| name == key)))
            .map(|key| {
                let ident = sanitize_ident(&key);
                let slot = internal_global!(&state.module, f64_type, &format!("pyib_g_{ident}_im"));
                (key, slot)
            })
            .collect();
    state.complex_globals = complex_globals;

    // Which functions carry a *runtime* defaults tuple, and how many defaults
    // each built: the IR's `MakeFunction` names its defaults operand, and the
    // count is that tuple's `BuildSeq`. The constant-default case never loses
    // its compile-time record -- a call site prefers it, because a constant
    // binds without a table read -- so this only adds what the constant scan
    // could not see.
    for unit in units {
        if !unit.method_default_globals.is_empty() {
            let positional = unit.varnames.iter().take(unit.positional_count)
                .filter(|name| unit.method_default_globals.contains_key(*name)).count();
            state.function_runtime_defaults.insert(unit.name.clone(), positional);
            state.function_keyword_defaults.insert(unit.name.clone(), unit.varnames.iter().skip(unit.positional_count)
                .take(unit.arg_count - unit.positional_count).filter(|name| unit.method_default_globals.contains_key(*name)).cloned().collect());
        }
    }
    for (_, lowered) in ir_program.units() {
        let crate::ir::program::Lowered::Ok { func, .. } = lowered else {
            continue;
        };
        for block in &func.blocks {
            for inst in &block.insts {
                let crate::ir::Inst::MakeFunction { func: qualname, defaults, kwdefaults, .. } =
                    inst
                else {
                    continue;
                };
                if let Some(value) = kwdefaults {
                    let names = keyword_default_names(func, *value)?;
                    state.function_keyword_defaults.insert(qualname.clone(), names);
                }
                let Some(value) = defaults else { continue; };
                let count = func.blocks.iter().flat_map(|block| &block.insts).find_map(|other| {
                    match other {
                        crate::ir::Inst::BuildSeq { dst, items, tuple: true }
                            if dst == value =>
                        {
                            Some(items.len())
                        }
                        crate::ir::Inst::Const { dst, value: crate::ir::Const::Tuple(items) } if dst == value => Some(items.len()),
                        _ => None,
                    }
                });
                if let Some(count) = count {
                    state.function_runtime_defaults.insert(qualname.clone(), count);
                }
            }
        }
    }

    // `degen` gives a generator locals the bytecode has no name for -- the
    // spills that carry the operand stack across a suspension, and three per
    // loop for its position. They are frame slots like any other local, so the
    // frame has to be big enough for them, and it is *allocated at the call
    // site*: the caller reads this table. Grown before the loop below for that
    // reason, so every offset derived from this count is consistent.
    for (name, info) in state.generators.iter_mut() {
        if let Some(func) = ir_program.func(name) {
            info.local_count = info.local_count.max(func.locals.len());
            let binds_closure = func
                .blocks
                .iter()
                .flat_map(|b| &b.insts)
                .any(|i| matches!(i, crate::ir::Inst::BindClosure { .. }));
            if binds_closure {
                info.closure_slot = func.locals.iter().position(|l| l == ".closure");
            }
        }
    }

    // Retain the frontends' integer-offset facts for analysis consumers.
    // Checked emission no longer gates numeric safety on these facts: generic
    // code uses runtime tags, and native variants/regions guard all arithmetic.
    let source_units = source.map(|source| &source.funcs);
    let integer_ops = |name: &str| match source_units.is_some_and(|funcs| funcs.contains_key(name)) {
        true => ir_program.integer_ops(name),
        false => unit_specializations
            .get(name)
            .map(|spec| spec.integer_ops.clone())
            .unwrap_or_default(),
    };

    let tree_shake = std::env::var_os("PYIB_NO_TREE_SHAKE").map_or(true, |v| v != "1");
    let reachable = if tree_shake {
        compute_reachable_units(&state, units, &ir_program, &bound_method_units)
    } else {
        units
            .iter()
            .chain(bound_method_units.iter())
            .map(|u| u.name.clone())
            .collect()
    };
    if tree_shake {
        for unit in units {
            if unit.is_module_body || state.classes.contains_key(&unit.name) || reachable.contains(&unit.name) {
                continue;
            }
            state.function_indices.remove(&unit.name);
            state.generators.remove(&unit.name);
            if let Some(llvm_fn) = state.functions.remove(&unit.name) {
                // SAFETY: `llvm_fn` has no body yet and is unreachable from any
                // emitted module body, function, generator, or live class.
                unsafe { llvm_fn.delete(); }
            }
        }
        // Re-index remaining callable functions and generators densely (0..N)
        // in deterministic sorted order.
        let mut live_fn_names: Vec<String> = state.function_indices.keys().cloned().collect();
        live_fn_names.sort();
        state.function_indices.clear();
        for (idx, name) in live_fn_names.into_iter().enumerate() {
            state.function_indices.insert(name, idx as u64);
        }
        let mut live_gen_names: Vec<String> = state.generators.keys().cloned().collect();
        live_gen_names.sort();
        for (idx, name) in live_gen_names.into_iter().enumerate() {
            if let Some(info) = state.generators.get_mut(&name) {
                info.index = idx as u64;
            }
        }
    }

    // The native-integer variants. Declared before any body is emitted, because
    // a variant calls other variants -- a recursive one calls itself -- and
    // `plan` is a fixpoint for exactly that reason. Emitted immediately after,
    // so a call site in a tagged body can find the function it redirects to.
    let mut int_plan = int_specialize::plan(
        &ir_program,
        state.uses_exceptions,
        options.new_optimizations,
    );
    if tree_shake {
        int_plan.units.retain(|name| reachable.contains(name));
    }
    state.int_functions =
        int_specialize::declare(state.context, &state.module, &ir_program, &int_plan);
    for name in &int_plan.units {
        let (Some(func), Some(tags)) = (ir_program.func(name), ir_program.tags(name)) else {
            continue;
        };
        int_specialize::emit(&mut state, name, func, tags)?;
    }

    for unit in units {
        // A class body is only a recipe for building the class -- it assigns
        // __module__/__qualname__ and the methods. `collect_classes` already
        // read what matters, and its instructions (`LOAD_NAME __name__`) have no
        // native meaning, so it is never emitted.
        if state.classes.contains_key(&unit.name) {
            continue;
        }
        if !unit.is_module_body && !reachable.contains(&unit.name) {
            continue;
        }
        let mut spec = unit_specializations
            .get(&unit.name)
            .cloned()
            .unwrap_or_default();
        spec.integer_ops = integer_ops(&unit.name);

        // The IR is the only path. A unit that lowered is emitted from it; a
        // unit that refused -- the lowerer does not understand a construct, or
        // `can_emit` could not back its tags -- carries its reason here and
        // becomes a stub.
        match try_emit_from_ir(&mut state, unit, &spec, &ir_program, &codegen_facts)? {
            None => continue,
            Some(reason) => {
                // A module body is the program's setup, so a failure there is
                // fatal: stubbing it would skip the initialisation silently. Any
                // other unit becomes a stub that reports and exits if it is ever
                // called, which is what lets a real library compile -- they all
                // carry code for platforms and features the caller never reaches.
                if unit.is_module_body || strict_units {
                    // The script's own body is the program; there is nothing to
                    // fall back to. Any other module body can be dropped and the
                    // compile retried without it.
                    if unit.is_module_body && !strict_units && unit.module != "__main__" {
                        *module_failure = Some((unit.module.clone(), reason.clone()));
                    }
                    return Err(reason);
                }
                emit_unsupported_stub(&mut state, unit, &reason)?;
                stubbed.push((unit.name.clone(), reason));
            }
        }
    }
    for unit in &bound_method_units {
        let spec = SpecializationInfo::default();
        if let Some(reason) = try_emit_from_ir(&mut state, unit, &spec, &ir_program, &codegen_facts)? {
            return Err(format!("bound builtin method '{}': {reason}", unit.name));
        }
    }

    // Allocations that outlive the loop that made them, named at compile time.
    //
    // DESIGN.md#memory's promise is *peak live data + garbage in the current region
    // chain*, and this is the residual: an allocation a loop cannot reclaim
    // grows with the iteration count, which is the program's own retention
    // rather than a compiler failure. A compiler that says where its output
    // will grow is worth having on its own, and it falls out of a pass the
    // reclamation needs anyway.
    //
    // Compiler stderr is not part of what `run_compare.py` diffs -- that
    // compares the *program's* -- so this is free to be chatty.
    for (name, lowered) in ir_program.units() {
        if !reachable.contains(name) {
            continue;
        }
        let crate::ir::program::Lowered::Ok { func, tags, .. } = lowered else {
            continue;
        };
        // A complex the emitter carries as two registers is not an allocation,
        // so it is not a growth site either -- the escape pass reads the IR,
        // where the row is still there to be named. Asked with the same
        // function the emitter used, so the report cannot drift from it.
        let unboxed = crate::compiler::codegen::unboxed_complexes_in(
            &state,
            split_unit_name(name).0,
            func,
            tags,
        );
        // An exception this function's handlers hand back is not a growth site
        // either. Asked of the function rather than of the site, because what
        // reclaims one is the *handler* that catches it and the pass that
        // decides that names program points, not allocations: a function with a
        // releasing handler reclaims on the path a loop actually takes, and one
        // with none keeps the note. See `escape::handled_exceptions`.
        let releases_exceptions = !crate::ir::escape::handled_exceptions(
            func,
            tags,
            ir_program.receivers(),
            ir_program.keeps_exceptions(),
        )
        .is_empty();
        for site in crate::ir::escape::analyse(func, tags, ir_program.receivers()) {
            if !site.grows() || unboxed.contains(&site.value) {
                continue;
            }
            if releases_exceptions && site.what == "exception" {
                continue;
            }
            let offset = func
                .block_offsets
                .get(site.block.0 as usize)
                .copied()
                .unwrap_or(0);
            eprintln!(
                "note: {} allocated in {name} (offset {offset}) escapes the enclosing loop\n      \
                 requires a collection safepoint to avoid memory growth",
                site.what
            );
        }
    }

    if !stubbed.is_empty() {
        // Worth saying out loud: the binary is only correct for as long as
        // nothing calls one of these.
        eprintln!(
            "note: {} function(s) could not be lowered and will exit(1) if called:",
            stubbed.len()
        );
        for (name, reason) in &stubbed {
            eprintln!("  {name}: {reason}");
        }
    }

    let main_fn = state
        .module
        .add_function(
            "main",
            state
                .i32_type
                .fn_type(
                    &[
                        state.i32_type.into(),
                        state.ptr_type.into(),
                    ],
                    false,
                ),
            None,
        );
    let entry = state.context.append_basic_block(main_fn, "entry");
    state.builder.position_at_end(entry);
    // Hand the runtime the process's argument vector before anything else can
    // run, so `sys.argv` builds its list from the real `main`'s `argc`/`argv`.
    // Both globals are runtime-owned (runtime/process.c), so the collector
    // never needs to see them: they are set once and never change.
    let needs_runtime_guard = state.classes.values().any(|info| info.native_local);
    if uses_thread_spawn {
        state.builder.build_call(state.rt.get("pyib_exec_set_tls_mode"), &[], "").map_err(builder_error)?;
    }
    if needs_runtime_guard {
        state.builder.build_call(state.rt.get("pyib_runtime_enter"), &[], "").map_err(builder_error)?;
    }
    let argc = main_fn
        .get_nth_param(0)
        .ok_or_else(|| "main missing argc".to_owned())?
        .into_int_value();
    let argv = main_fn
        .get_nth_param(1)
        .ok_or_else(|| "main missing argv".to_owned())?
        .into_pointer_value();
    let argv_ptr_type = state.ptr_type;
    state
        .builder
        .build_store(extern_global(&state.module, state.i32_type, "pyib_argc"), argc)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(extern_global(&state.module, argv_ptr_type, "pyib_argv"), argv)
        .map_err(builder_error)?;
    emit_string_table_init(&mut state)?;
    // `PYIB_FAST_MATH=1` at compile time lets float64 np.exp use the
    // platform's vector exp (within one ulp of libm, not bit-equal). Decided
    // here, once, rather than read from the environment at run time, so a
    // built program's numerics cannot change under it. Only a program that
    // already reaches the array runtime is told; nothing else links it in.
    let fast_math = std::env::var("PYIB_FAST_MATH").is_ok_and(|value| value == "1");
    let uses_arrays = state.module.get_functions().any(|function| {
        let name = function.get_name().to_string_lossy();
        name.starts_with("pyib_numpy_") || name.starts_with("pyib_array_")
    });
    if fast_math && uses_arrays {
        state.builder.build_call(state.rt.get("pyib_numpy_set_fast_math"),
            &[state.context.bool_type().const_int(1, false).into()], "").map_err(builder_error)?;
    }
    if state.uses_exceptions {
        state.builder.build_call(state.rt.get("pyib_register_exception_state"),
            &[state.exc_type_ptr.into()], "").map_err(builder_error)?;
    }
    // How an instance renders, handed to the printer before anything can print
    // one. Emitted as a function rather than decided at each `print`, because
    // `print([a, b])` renders its elements inside runtime/print.c -- see
    // src/compiler/dunder.rs.
    for (dispatch, register) in [
        (object_text_dispatch, "pyib_register_object_text"),
        (exc_text_dispatch, "pyib_register_exception_text"),
        (tuple_text_dispatch, "pyib_register_tuple_text"),
        (tuple_str_dispatch, "pyib_register_tuple_str"),
        (tuple_truth_dispatch, "pyib_register_tuple_truth"),
        (object_eq_dispatch, "pyib_register_object_eq"),
        (object_hash_check, "pyib_register_object_hash_check"),
        (object_hash, "pyib_register_object_hash"),
        (object_index, "pyib_register_object_index"),
    ] {
        let Some(dispatch) = dispatch else {
            continue;
        };
        state
            .builder
            .build_call(
                state.rt.get(register),
                &[dispatch.as_global_value().as_pointer_value().into()],
                "",
            )
            .map_err(builder_error)?;
    }
    state
        .builder
        .build_call(state.rt.get("pyib_clear_object_methods"), &[], "")
        .map_err(builder_error)?;
    if uses_dynamic_getattr && !bound_object_map.is_empty() {
        let mut classes_ordered: Vec<(u64, String)> = state
            .classes
            .iter()
            .filter(|(_, info)| info.native_tuple_fields.is_none())
            .map(|(name, info)| (info.index, name.clone()))
            .collect();
        classes_ordered.sort_by_key(|(idx, _)| *idx);
        let mut method_names: Vec<&String> = bound_object_map.keys().collect();
        method_names.sort();
        for (class_index, class_name) in classes_ordered {
            for mname in &method_names {
                if state.resolve_member(&class_name, mname, false).is_none() {
                    continue;
                }
                let qualname = format!("$bound:Object:{mname}");
                let Some(&thunk_index) = state.function_indices.get(&qualname) else {
                    continue;
                };
                let name_ptr = state
                    .builder
                    .build_global_string_ptr(mname, "obj_method_name")
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_call(
                        state.rt.get("pyib_register_object_method"),
                        &[
                            i32_type.const_int(class_index, false).into(),
                            name_ptr.as_pointer_value().into(),
                            i32_type.const_int(mname.len() as u64, false).into(),
                            i32_type.const_int(thunk_index, false).into(),
                        ],
                        "",
                    )
                    .map_err(builder_error)?;
            }
        }
    }
    // Each class's module and name, for the protocol's messages and an
    // instance's default repr (runtime/protocol.c).
    let mut class_rows: Vec<(u64, String)> =
        state.classes.iter().map(|(qual, info)| (info.index, qual.clone())).collect();
    class_rows.sort();
    for (index, qual) in class_rows {
        let (module, name) = qual.split_once(':').unwrap_or(("__main__", qual.as_str()));
        let module_ptr = state
            .builder
            .build_global_string_ptr(module, "class_module_text")
            .map_err(builder_error)?
            .as_pointer_value();
        let name_ptr = state
            .builder
            .build_global_string_ptr(name, "class_name_text")
            .map_err(builder_error)?
            .as_pointer_value();
        state
            .builder
            .build_call(
                state.rt.get("pyib_register_class_name"),
                &[state.i32_type.const_int(index, false).into(), module_ptr.into(), name_ptr.into()],
                "",
            )
            .map_err(builder_error)?;
        if let Some(doc) = units.iter().find(|u| u.name == qual).and_then(|u| u.doc.as_deref()) {
            let doc_ptr = state
                .builder
                .build_global_string_ptr(doc, "class_doc_text")
                .map_err(builder_error)?
                .as_pointer_value();
            state
                .builder
                .build_call(
                    state.rt.get("pyib_register_class_doc"),
                    &[state.i32_type.const_int(index, false).into(), doc_ptr.into()],
                    "",
                )
                .map_err(builder_error)?;
        }
    }
    // Each function's, generator's and user exception class's name, for the
    // repr of a value whose kind has no text of its own (`<function f at
    // 0x...>`; `pyib_opaque_repr` in runtime/protocol.c). Table 0 is keyed by
    // function index, 1 by generator kind, 2 by exception class code.
    let mut callable_rows: Vec<(u64, u64, String)> = Vec::new();
    let mut callable_meta_rows: Vec<(u64, String, String, String, Option<String>)> = Vec::new();
    let unit_docs: HashMap<&str, Option<&str>> = units
        .iter()
        .map(|u| (u.name.as_str(), u.doc.as_deref()))
        .collect();
    for (unit_name, index) in &state.function_indices {
        let (module, qual) = unit_name.split_once(':').unwrap_or(("__main__", unit_name.as_str()));
        let display = display_qualname(qual);
        let simple = display.rsplit('.').next().unwrap_or(&display).to_owned();
        let doc = unit_docs.get(unit_name.as_str()).copied().flatten().map(str::to_owned);
        callable_meta_rows.push((*index, module.to_owned(), simple, display.clone(), doc));
        callable_rows.push((0, *index, display));
    }
    for (unit_name, info) in &state.generators {
        let qual = unit_name.split_once(':').map_or(unit_name.as_str(), |(_, qual)| qual);
        callable_rows.push((1, info.index, display_qualname(qual)));
    }
    for (name, code) in &state.exc_classes.custom {
        let (module, qual) = name.split_once(':').unwrap_or(("__main__", name.as_str()));
        callable_rows.push((2, *code, format!("{module}.{qual}")));
    }
    callable_rows.sort();
    for (table, index, text) in callable_rows {
        let text_ptr = state
            .builder
            .build_global_string_ptr(&text, "callable_name_text")
            .map_err(builder_error)?
            .as_pointer_value();
        state
            .builder
            .build_call(
                state.rt.get("pyib_register_callable_name"),
                &[
                    state.i32_type.const_int(table, false).into(),
                    state.i32_type.const_int(index, false).into(),
                    text_ptr.into(),
                ],
                "",
            )
            .map_err(builder_error)?;
    }
    callable_meta_rows.sort_by_key(|(index, _, _, _, _)| *index);
    for (index, module, name, qualname, doc) in callable_meta_rows {
        let mod_ptr = state.builder.build_global_string_ptr(&module, "fn_mod").map_err(builder_error)?.as_pointer_value();
        let name_ptr = state.builder.build_global_string_ptr(&name, "fn_name").map_err(builder_error)?.as_pointer_value();
        let qual_ptr = state.builder.build_global_string_ptr(&qualname, "fn_qual").map_err(builder_error)?.as_pointer_value();
        let doc_ptr = match doc {
            Some(ref text) => state.builder.build_global_string_ptr(text, "fn_doc").map_err(builder_error)?.as_pointer_value(),
            None => state.ptr_type.const_null(),
        };
        state
            .builder
            .build_call(
                state.rt.get("pyib_register_callable_meta"),
                &[
                    state.i32_type.const_int(index, false).into(),
                    mod_ptr.into(),
                    name_ptr.into(),
                    qual_ptr.into(),
                    doc_ptr.into(),
                ],
                "",
            )
            .map_err(builder_error)?;
    }
    // Each class's attribute slot names and `__dict__` order, for attributes
    // named at run time (`getattr`/`setattr`/`hasattr`/`__dict__`).
    if uses_dynamic_attributes(units)
        || state.classes.values().any(|info| info.dict_base || info.list_base || info.slot_restricted)
    {
        let mut rows: Vec<(u64, String)> =
            state.classes.iter().map(|(qual, info)| (info.index, qual.clone())).collect();
        rows.sort();
        let ptr_type = state.context.ptr_type(inkwell::AddressSpace::default());
        for (index, qual) in rows {
            let slots = state.classes[&qual].attr_slots.clone();
            let mut names = Vec::with_capacity(slots.len());
            for slot in &slots {
                names.push(
                    state.builder.build_global_string_ptr(slot, "slot_name_text").map_err(builder_error)?.as_pointer_value(),
                );
            }
            let order = dict_order(units, &state.classes, &qual, &slots);
            let names_array = ptr_type.const_array(&names);
            let names_global = state.module.add_global(names_array.get_type(), None, "pyib_slot_names");
            names_global.set_linkage(Linkage::Internal);
            names_global.set_constant(true);
            names_global.set_initializer(&names_array);
            let order_values: Vec<_> = order.iter().map(|at| state.i32_type.const_int(*at as u64, false)).collect();
            let order_array = state.i32_type.const_array(&order_values);
            let order_global = state.module.add_global(order_array.get_type(), None, "pyib_slot_order");
            order_global.set_linkage(Linkage::Internal);
            order_global.set_constant(true);
            order_global.set_initializer(&order_array);
            state
                .builder
                .build_call(
                    state.rt.get("pyib_register_class_slots"),
                    &[
                        state.i32_type.const_int(index, false).into(),
                        state.i32_type.const_int(slots.len() as u64, false).into(),
                        names_global.as_pointer_value().into(),
                        order_global.as_pointer_value().into(),
                    ],
                    "",
                )
                .map_err(builder_error)?;
        }
    }
    // Before any module body runs, so a collection at the first safepoint
    // already sees every root.
    emit_gc_init(&mut state, uses_environ)?;
    if uses_environ {
        emit_environ_init(&mut state)?;
    }
    // Enum member tables (DESIGN.md#enums Stage 2): handed to the runtime printer so a
    // member read out of a list — its payload no longer a compile-time
    // constant — still renders as `Color.RED`. The same constants `.name` and
    // `.value` read; registration only publishes their addresses. Registered
    // before any module body runs, like the object-text dispatch above.
    let mut enum_classes: Vec<String> = state
        .classes
        .iter()
        .filter(|(_, info)| info.enum_kind.is_some())
        .map(|(name, _)| name.clone())
        .collect();
    enum_classes.sort();
    for qual in enum_classes {
        let (names_ptr, values_ptr, tags_ptr) = emit_enum_member_tables(&mut state, &qual)?;
        let info = &state.classes[&qual];
        let simple = qual.rsplit(':').next().unwrap_or(&qual);
        // 0=Enum, 1=IntEnum, 2=StrEnum, 3=Flag, 4=IntFlag -- the runtime
        // printer reads it to decide whether str() renders `Color.RED` or the
        // member's value (DESIGN.md#enums Stage 3).
        let kind_code = match info.enum_kind.as_ref().unwrap() {
            EnumKind::Plain => 0,
            EnumKind::Int => 1,
            EnumKind::Str => 2,
            EnumKind::Flag => 3,
            EnumKind::IntFlag => 4,
        };
        let text_ptr = state
            .builder
            .build_global_string_ptr(simple, "enum_class_text")
            .map_err(builder_error)?
            .as_pointer_value();
        state
            .builder
            .build_call(
                state.rt.get("pyib_register_enum"),
                &[
                    state.i32_type.const_int(info.index, false).into(),
                    text_ptr.into(),
                    state
                        .i32_type
                        .const_int(info.enum_members.len() as u64, false)
                        .into(),
                    names_ptr.into(),
                    values_ptr.into(),
                    tags_ptr.into(),
                    state.i32_type.const_int(kind_code, false).into(),
                ],
                "register_enum",
            )
            .map_err(builder_error)?;
    }
    // Stage 3 callbacks: Button(command=func) needs the function's address so a
    // Tcl button press can call it without going through CallValue's per-site
    // switch. The table is the same one CallValue would have used, so a plain
    // function already works; a closure is the list whose first element is the
    // index and whose cells the callee will read via pyib_current_closure.
    // DESIGN.md#tkinter.
    // Only emit when the program actually uses tkinter; otherwise a build
    // without Tcl headers would trap every program at startup via the stub
    // `pyib_register_callback` (see runtime/tcl.c !HAVE_TCL).
    if uses_tk {
        let uses_traces = units.iter().any(|unit| unit.instructions.iter().any(|instruction| {
            matches!(instruction.opname.as_str(), "LOAD_ATTR" | "LOAD_METHOD")
                && extract_name(instruction).as_deref() == Some("trace_add")
        }));
        if uses_traces && !state.function_indices.is_empty() {
            let dispatch = emit_tcl_trace_dispatch(&mut state)?;
            state.builder.build_call(state.rt.get("pyib_register_trace_dispatch"),
                &[dispatch.as_global_value().as_pointer_value().into()], "")
                .map_err(builder_error)?;
        }

        for (qualname, idx) in &state.function_indices {
        if state.generators.contains_key(qualname) { continue; }
        if let Some(func) = state.functions.get(qualname) {
            let ptr = func.as_global_value().as_pointer_value();
            state
                .builder
                .build_call(
                    state.rt.get("pyib_register_callback"),
                    &[
                        state.i32_type.const_int(*idx, false).into(),
                        ptr.into(),
                    ],
                    "",
                )
                .map_err(builder_error)?;
        }
        }
    }
    // The readline table, for the same reason: a completer or hook is called
    // from inside readline's C stack, which cannot go through CallValue's
    // per-site switch. Registered whenever the module is imported rather than
    // when a callback is provably set -- the analysis to prove the latter is
    // worth more than the 2048-pointer store loop it would save.
    if uses_readline {
        for (qualname, idx) in &state.function_indices {
            if state.generators.contains_key(qualname) { continue; }
            if let Some(func) = state.functions.get(qualname) {
                let ptr = func.as_global_value().as_pointer_value();
                state
                    .builder
                    .build_call(
                        state.rt.get("pyib_rl_register_callback"),
                        &[
                            state.i32_type.const_int(*idx, false).into(),
                            ptr.into(),
                        ],
                        "",
                    )
                    .map_err(builder_error)?;
            }
        }
    }
    // Install the OS-level sandbox (`--safe`, `--no-exec`, `--allow-read`,
    // `--allow-write`, or `PYIB_SAFE=1`) after runtime initialization and
    // before any Python module body executes.
    if options.sandbox.enabled {
        let emit_path_list = |state: &mut CompilerState<'ctx>,
                              paths: &[String],
                              prefix: &str|
         -> Result<(inkwell::values::PointerValue<'ctx>, inkwell::values::IntValue<'ctx>), String> {
            let ptr_type = state.context.ptr_type(inkwell::AddressSpace::default());
            if paths.is_empty() {
                return Ok((ptr_type.const_null(), state.i32_type.const_zero()));
            }
            let mut ptrs = Vec::with_capacity(paths.len());
            for path in paths {
                ptrs.push(
                    state
                        .builder
                        .build_global_string_ptr(path, &format!("{prefix}_path"))
                        .map_err(builder_error)?
                        .as_pointer_value(),
                );
            }
            let array = ptr_type.const_array(&ptrs);
            let global = state.module.add_global(array.get_type(), None, prefix);
            global.set_linkage(Linkage::Internal);
            global.set_constant(true);
            global.set_initializer(&array);
            Ok((
                global.as_pointer_value(),
                state.i32_type.const_int(paths.len() as u64, false),
            ))
        };
        let (read_ptr, read_len) =
            emit_path_list(&mut state, &options.sandbox.allow_read, "pyib_sandbox_allow_read")?;
        let (write_ptr, write_len) =
            emit_path_list(&mut state, &options.sandbox.allow_write, "pyib_sandbox_allow_write")?;
        state
            .builder
            .build_call(
                state.rt.get("pyib_sandbox_enable"),
                &[
                    state
                        .i32_type
                        .const_int(u64::from(options.sandbox.no_exec), false)
                        .into(),
                    read_ptr.into(),
                    read_len.into(),
                    write_ptr.into(),
                    write_len.into(),
                ],
                "",
            )
            .map_err(builder_error)?;
    }
    if uses_thread_spawn {
        let dispatch = emit_thread_dispatch(&mut state)?;
        state
            .builder
            .build_call(
                state.rt.get("pyib_thread_register_dispatch"),
                &[dispatch.as_global_value().as_pointer_value().into()],
                "",
            )
            .map_err(builder_error)?;
    }
    // Run every module body, imports before the module that imports them, so a
    // name is initialised before any importer can read it.
    for body in &module_bodies {
        let initialiser = *state
            .functions
            .get(body)
            .ok_or_else(|| format!("missing module body '{body}'"))?;
        state
            .builder
            .build_call(initialiser, &[], "module_init")
            .map_err(builder_error)?;
        // A module body that raises must not let later bodies run.
        if state.uses_exceptions {
            emit_uncaught_report(&mut state, main_fn)?;
        }
    }
    if state.classes.values().any(|info| info.native_local) {
        state.builder.build_call(state.rt.get("pyib_local_thread_clear"), &[], "").map_err(builder_error)?;
    }
    if needs_runtime_guard {
        state.builder.build_call(state.rt.get("pyib_runtime_leave"), &[], "").map_err(builder_error)?;
    }
    if state.uses_thread_spawn {
        state.builder.build_call(state.rt.get("pyib_thread_wait_all"), &[], "")
            .map_err(builder_error)?;
    }
    // No Python values escape main. Release remaining integer limbs before
    // an in-process JIT module (and its runtime globals) can be unloaded.
    state.builder.build_call(state.rt.get("pyib_bigint_shutdown"), &[], "")
        .map_err(builder_error)?;
    state
        .builder
        .build_return(Some(&state.i32_type.const_zero()))
        .map_err(builder_error)?;

    state
        .module
        .verify()
        .map_err(|msg| format!("LLVM verification failed: {msg}"))?;
    // Before the optimiser, so the runtime is optimized as part of the program
    // rather than beside it.
    drop(emission_timer);
    { let _timer = crate::telemetry::Span::new("runtime_bitcode_link");
      link_runtime_bitcode(context, &state.module, runtime)?; }
    { let _timer = crate::telemetry::Span::new("llvm_optimization");
      optimize_module_with_options(&state.module, options)?; }
    state
        .module
        .verify()
        .map_err(|msg| format!("LLVM verification failed after optimization: {msg}"))?;
    Ok(Emitted {
        module: state.module,
        // Printed from the `Program` the compile itself used, so the report and
        // codegen cannot describe different programs.
        ir_report: emit_ir_report.then(|| {
            eprintln!(
                "ir: {}/{} units lowered and verified",
                ir_program.lowered_count(),
                // `units.len()` counts class bodies, which neither path emits,
                // so the ratio understates coverage by every class in the
                // program.
                ir_program.emittable_count()
            );
            crate::ir::print::report(&ir_program)
        }),
    })
}

/// Pull the runtime's bitcode into the generated module, if there is any.
///
/// This is the difference between the runtime being *linked to* and being *part
/// of* the program. An archive member is opaque to the optimiser: every call
/// into it is a call, and anything the program does not use survives to the
/// linker, where `--gc-sections` can drop whole functions but not the arms
/// inside one. Merged in here, before the module pipeline sees the result,
/// `pyib_deep_equal` on two numbers inlines to a compare and `pyib_print_value`
/// folds to the single arm the caller's tag selects.
///
/// Everything the runtime defines is made internal first. That is what licenses
/// the dead-stripping: an external definition has to survive in case something
/// outside calls it, and after this link nothing is outside.
///
/// Returns `Ok(())` having done nothing when the caller selected the archive,
/// which the executable or JIT linker then loads instead. The
/// two paths must stay behaviourally identical -- they are the same C.
fn link_runtime_bitcode<'ctx>(
    context: &'ctx Context,
    module: &Module<'ctx>,
    linkage: crate::runtime::Linkage,
) -> Result<(), String> {
    use inkwell::attributes::AttributeLoc;

    if linkage == crate::runtime::Linkage::Archive {
        return Ok(());
    }
    // Every runtime module goes in *before* anything is internalized. The two
    // steps cannot interleave: `print.c` calls `pyib_string_eq` and reads
    // `pyib_string_ptrs`, both defined in `strings.c`, and an internal symbol is
    // invisible to a later link -- so internalizing as we went left print.bc's
    // declarations permanently unresolved.
    //
    // They are gathered into one module of their own first, and that module
    // is linked into the program once. Each link scans the *destination*
    // module's types, so linking the runtime's modules one by one into the
    // program scanned the whole program once per runtime module: 2.2 s of
    // the MLP example's build, most of it repeated work.
    let combined = context.create_module("pyib-runtime");
    let mut defined: Vec<String> = Vec::new();
    for (index, bytes) in crate::runtime::bitcode_modules().iter().enumerate() {
        // SAFETY: these bytes are embedded for the process lifetime. Bitcode
        // does not require a NUL terminator; preserve its exact byte length.
        // Inkwell's slice helpers require a terminator and subtract one byte,
        // which previously made an in-memory load look like invalid bitcode.
        let buffer = unsafe {
            MemoryBuffer::new(
                inkwell::llvm_sys::core::LLVMCreateMemoryBufferWithMemoryRange(
                    bytes.as_ptr().cast(),
                    bytes.len(),
                    c"pyib-runtime".as_ptr(),
                    0,
                ),
            )
        };
        let runtime = Module::parse_bitcode_from_buffer(&buffer, context)
            .map_err(|msg| format!("failed to parse embedded runtime module {index}: {msg}"))?;

        // Collected before the link, because afterwards there is no telling
        // which definitions came from where.
        defined.extend(
            runtime
                .get_functions()
                .filter(|function| function.count_basic_blocks() > 0)
                .map(|function| function.get_name().to_string_lossy().into_owned())
                .chain(
                    runtime
                        .get_globals()
                        .filter(|global| global.get_initializer().is_some())
                        .map(|global| global.get_name().to_string_lossy().into_owned()),
                ),
        );

        combined
            .link_in_module(runtime)
            .map_err(|msg| format!("failed to link embedded runtime module {index}: {msg}"))?;
    }
    module
        .link_in_module(combined)
        .map_err(|msg| format!("failed to link the embedded runtime: {msg}"))?;

    // Two things happen to every runtime definition here, and the second is
    // easy to miss.
    //
    // INTERNAL, which is what licenses the dead-stripping: after this link
    // nothing is outside.
    //
    // AND THE TARGET ATTRIBUTES COME OFF. `build.rs` compiles the runtime with
    // a plain `-O2`, so every function in the bitcode carries
    // `"target-cpu"="x86-64"` and a `"target-features"` naming the 2003
    // baseline. LLVM's per-function target attributes *win over* the target
    // machine, so those two strings quietly overrule both the host
    // `TargetMachine` that `optimize_module_for_output` builds and the
    // `-march=native` that `main.rs` puts on the clang link -- for the runtime
    // half of every compiled program, which is most of the code in it.
    // Removing them lets each function inherit whatever the compile is actually
    // targeting, which is never narrower than the baseline they named.
    //
    // Measured in DESIGN.md#performance finding 21: a byte scan 182.3 ns -> 125.0, a
    // compare-and-count scan over doubles 0.281 ns an element -> 0.148, and 19
    // of 28 runtime primitives faster instead of 5.
    for name in defined {
        if let Some(function) = module.get_function(&name) {
            function.set_linkage(Linkage::Internal);
            function.remove_string_attribute(AttributeLoc::Function, "target-cpu");
            function.remove_string_attribute(AttributeLoc::Function, "target-features");
        } else if let Some(global) = module.get_global(&name) {
            global.set_linkage(Linkage::Internal);
        }
    }

    // The module now carries the triple and data layout the runtime bitcode was
    // built with, which is left alone deliberately -- it is accurate, and the
    // one thing here that would be wrong to guess at. `main.rs` passes
    // -Wno-override-module for the mismatch it causes; see the note there.
    Ok(())
}

/// Run LLVM's optimiser over the emitted module.
///
/// `PYIB_NO_OPT=1` skips it, which is what makes the `.ll` readable when a
/// generated program misbehaves: at `O1` every internal function is inlined
/// into `main` and the blocks are reordered, so the IR no longer resembles the
/// bytecode it came from and a fault cannot be traced back to the opcode that
/// emitted it. The binary is slower but behaves the same, which is the point --
/// a bug that survives the optimiser being turned off is a bug in what pyib
/// emitted, not in what LLVM did with it.
/// The pass pipeline to run over the emitted module, and the matching code
/// generation level for the target machine the cost models come from.
///
/// `PYIB_MODULE_OPT` overrides the level -- `0`, `1`, `2` or `3` -- so the two
/// halves of pyib's optimisation (this pipeline, and the `-O` clang links with)
/// can be moved independently and measured apart. Codon compiles at `-O3`.
///
/// The default is `O2` for an executable and `O1` for the JIT.
///
/// An executable used to get `O1` here, then clang ran `-O2 -march=native`
/// over the same module. That second pass was where vectorization happened,
/// because LLVM's `O1` has no loop vectorizer. It also re-optimized everything
/// `O1` had already done, and it parsed the module back from text first. Now
/// the whole optimization happens here, once, at `O2` with the host target
/// machine, and clang only generates code (`codegen_only` in aot.rs). The
/// executables run at the same speed, and the MLP example builds in 12.2 s
/// instead of 17.3 s. See DESIGN.md#executable-build-time.
///
/// The JIT keeps `O1`: it has no second pass, and its launch time is the
/// point.
struct CompilerOptions { level: String, no_opt: bool, emit_ir: bool, new_optimizations: bool, sandbox: SandboxConfig }
impl CompilerOptions {
    fn from_env(executable: bool, sandbox: &SandboxConfig) -> Self {
        let default = if executable { "2" } else { "1" };
        let mut merged = sandbox.clone();
        if std::env::var("PYIB_SAFE").is_ok_and(|value| value == "1") {
            merged.enabled = true;
        }
        if std::env::var("PYIB_SAFE_NO_EXEC").is_ok_and(|value| value == "1") {
            merged.enabled = true;
            merged.no_exec = true;
        }
        Self { level: std::env::var("PYIB_MODULE_OPT").unwrap_or_else(|_| default.into()),
            no_opt: std::env::var_os("PYIB_NO_OPT").is_some(),
            emit_ir: std::env::var_os("PYIB_EMIT_IR").is_some(),
            new_optimizations: std::env::var_os("PYIB_DISABLE_NEW_OPTIMIZATIONS").is_none(),
            sandbox: merged }
    }
}
fn module_opt_level(level: &str) -> (String, OptimizationLevel) {
    let machine = match level {
        "0" => OptimizationLevel::None,
        "2" => OptimizationLevel::Default,
        "3" => OptimizationLevel::Aggressive,
        _ => OptimizationLevel::Less,
    };
    // `globaldce` first: the runtime is linked in whole and internalized, and
    // the pipeline's early function passes would otherwise simplify every
    // runtime function before anything deletes the ones the program never
    // reaches -- more than half of them for the MLP example, 0.5 s of its
    // build.
    (format!("globaldce,default<O{level}>"), machine)
}

fn optimize_module_with_options(module: &Module<'_>, options: &CompilerOptions) -> Result<(), String> {
    if options.no_opt {
        return Ok(());
    }
    Target::initialize_all(&InitializationConfig::default());

    let (pipeline, machine_level) = module_opt_level(&options.level);

    // The host CPU and its feature set, not "generic": every runtime function
    // linked in as bitcode is inlined into this module before the pipeline
    // runs, so this one target machine decides what the *whole* program's
    // backend may assume. Generic means baseline ISA -- no auto-vectorization
    // of string scans or container loops, no POPCNT/BMI. The same trade
    // stdlib.rs makes for `sys.platform` applies: a binary is for the machine
    // that built it, and `-mcpu=native` on the clang link (main.rs) agrees.
    // Measure against `benchmarks/bench_compare.py` before/after when touching the
    // pipeline; the level itself stays `PYIB_MODULE_OPT`.
    let cpu = TargetMachine::get_host_cpu_name().to_string_lossy().into_owned();
    let features = TargetMachine::get_host_cpu_features()
        .to_string_lossy()
        .into_owned();

    let target_triple = TargetMachine::get_default_triple();
    let target = Target::from_triple(&target_triple)
        .map_err(|msg| format!("failed to resolve LLVM target: {msg}"))?;
    let target_machine = target
        .create_target_machine(
            &target_triple,
            &cpu,
            &features,
            machine_level,
            RelocMode::PIC,
            CodeModel::Default,
        )
        .ok_or_else(|| "failed to create LLVM target machine".to_owned())?;

    module
        .run_passes(&pipeline, &target_machine, PassBuilderOptions::create())
        .map_err(|msg| format!("LLVM optimization failed: {msg}"))
}

/// Replace a unit pyib could not lower with a body that reports and exits.
///
/// One unsupported opcode used to fail the whole build, which is untenable for
/// a real library: every one of them carries branches for platforms and
/// features the caller never touches. `platformdirs` is typical -- eight
/// generator methods and a `with` block that `user_config_dir` never reaches.
///
/// The stub keeps the `{double, i32}` signature, so call sites are unchanged
/// and nothing else has to know. It is a loud failure, not a wrong answer: the
/// program is correct for as long as it does not call one, and says so on
/// stderr the moment it does.
///
/// Granularity is the whole unit, so this does *not* excuse an unsupported
/// construct sitting in a rarely-taken branch of a function that does get
/// called -- that still has to be implemented for real.
pub(crate) fn emit_unsupported_stub<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &CodeUnit,
    reason: &str,
) -> Result<(), String> {
    let function = *state
        .functions
        .get(&unit.name)
        .ok_or_else(|| format!("missing function for code unit {}", unit.name))?;

    // The failed attempt left partial blocks behind; they may reference values
    // defined in each other, so they come out last-first.
    for block in function.get_basic_blocks().into_iter().rev() {
        unsafe {
            block
                .delete()
                .map_err(|_| format!("could not discard partial body for {}", unit.name))?;
        }
    }

    let entry = state.context.append_basic_block(function, "unsupported");
    state.builder.position_at_end(entry);
    emit_trap(state, &format!("pyib: {} is not supported ({reason})", unit.name))
}

/// Write one line to stderr and exit(1), terminating the current block.
///
/// The emit loop stops at a terminated block, so anything the bytecode had
/// after this point is simply not lowered -- which is what lets a trap stand in
/// for an instruction mid-stream, not just for a whole function body.
pub(crate) fn emit_trap<'ctx>(
    state: &mut CompilerState<'ctx>,
    message: &str,
) -> Result<(), String> {
    let (msg_ptr, len) = intern_cstr_global(state, &format!("{message}\n"));
    let write_fn = state.module.get_function("write").unwrap_or_else(|| {
        state.module.add_function(
            "write",
            state.i32_type.fn_type(
                &[
                    state.i32_type.into(),
                    state.ptr_type.into(),
                    state.i32_type.into(),
                ],
                false,
            ),
            None,
        )
    });
    state
        .builder
        .build_call(
            write_fn,
            &[
                state.i32_type.const_int(2, false).into(),
                msg_ptr.into(),
                state.i32_type.const_int(len as u64, false).into(),
            ],
            "write_trap",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.exit_fn,
            &[state.i32_type.const_int(1, false).into()],
            "exit_trap",
        )
        .map_err(builder_error)?;
    state.builder.build_unreachable().map_err(builder_error)?;
    Ok(())
}

/// The order `__dict__` lists `class`'s slots in: CPython's insertion order as
/// far as the code shows it -- the attributes the `__init__` chain assigns, in
/// the order it assigns them, following `super().__init__` into the next class
/// of the MRO -- then every other slot in layout order.
fn dict_order(
    units: &[CodeUnit],
    classes: &HashMap<String, ClassInfo>,
    class: &str,
    slots: &[String],
) -> Vec<usize> {
    fn walk(units: &[CodeUnit], classes: &HashMap<String, ClassInfo>, mro: &[String], out: &mut Vec<String>, depth: usize) {
        if depth > 32 {
            return;
        }
        let Some(position) = mro
            .iter()
            .position(|name| classes.get(name).is_some_and(|info| info.methods.contains_key("__init__")))
        else {
            return;
        };
        let unit_name = format!("{}.__init__", mro[position]);
        let Some(unit) = units.iter().find(|unit| unit.name == unit_name) else {
            return;
        };
        for instruction in &unit.instructions {
            let last = instruction.argrepr.rsplit(' ').next().unwrap_or("").trim();
            match instruction.opname.as_str() {
                "STORE_ATTR" => {
                    if let Some(name) = extract_name(instruction) {
                        if !out.contains(&name) {
                            out.push(name);
                        }
                    }
                }
                "LOAD_SUPER_ATTR" | "LOAD_ATTR" | "LOAD_METHOD" if last == "__init__" => {
                    walk(units, classes, &mro[position + 1..], out, depth + 1);
                }
                _ => {}
            }
        }
    }
    let mro = mro_over(classes, class);
    let mut assigned = Vec::new();
    walk(units, classes, &mro, &mut assigned, 0);
    let mut order: Vec<usize> = assigned
        .iter()
        .filter_map(|name| slots.iter().position(|slot| slot == name))
        .collect();
    for index in 0..slots.len() {
        if !order.contains(&index) {
            order.push(index);
        }
    }
    order
}

/// A unit's qualified name as CPython's `__qualname__` shows it. Units for
/// anonymous code carry a suffix that keeps them apart -- `<genexpr>.2` from
/// the bytecode frontend, `<genexpr2>` from the source one -- which CPython's
/// repr has not.
fn display_qualname(qual: &str) -> String {
    let mut text = qual.to_owned();
    if let Some((head, tail)) = text.rsplit_once('.') {
        if !tail.is_empty() && tail.bytes().all(|b| b.is_ascii_digit()) && head.ends_with('>') {
            text = head.to_owned();
        }
    }
    if text.ends_with('>') {
        if let Some(open) = text.rfind('<') {
            let inner = &text[open + 1..text.len() - 1];
            let trimmed = inner.trim_end_matches(|c: char| c.is_ascii_digit());
            if trimmed.len() < inner.len() && !trimmed.is_empty() {
                text = format!("{}<{}>", &text[..open], trimmed);
            }
        }
    }
    text
}

/// Pre-LLVM whole-program reachability rooted at module initializers, class
/// methods, and decorated definitions. Standalone functions and generators that
/// are only ever bound by a static `def` (a no-op `StoreGlobal` with no
/// module-global storage) and never called or referenced as values are pruned
/// before LLVM IR emission.
fn compute_reachable_units(
    state: &CompilerState<'_>,
    units: &[CodeUnit],
    ir_program: &crate::ir::Program,
    bound_method_units: &[CodeUnit],
) -> HashSet<String> {
    let mut reachable: HashSet<String> = HashSet::new();
    let mut worklist: std::collections::VecDeque<String> = std::collections::VecDeque::new();
    let mark = |name: &str, reachable: &mut HashSet<String>, worklist: &mut std::collections::VecDeque<String>| {
        if reachable.insert(name.to_owned()) {
            worklist.push_back(name.to_owned());
        }
    };
    for unit in units {
        if unit.is_module_body || unit.method_decorator_global.is_some() {
            mark(&unit.name, &mut reachable, &mut worklist);
        }
    }
    // Keep all class methods, properties, accessors, and dunders alive so
    // whole-program object dispatch tables (`__str__`, `__eq__`, `__hash__`,
    // `getattr`, etc.) never reference a pruned LLVM function.
    for info in state.classes.values() {
        for q in info.methods.values() {
            mark(q, &mut reachable, &mut worklist);
        }
        for q in info.properties.values() {
            mark(q, &mut reachable, &mut worklist);
        }
    }
    // Any synthetic bound builtin method thunk is already reachable by
    // construction (it was synthesized only because a lowered unit referenced it),
    // but mark it explicitly in case its referencing unit is walked later.
    for unit in bound_method_units {
        mark(&unit.name, &mut reachable, &mut worklist);
    }

    while let Some(unit_name) = worklist.pop_front() {
        let Some(func) = ir_program.func(&unit_name) else {
            continue;
        };
        let module = unit_name.split_once(':').map_or("__main__", |(m, _)| m);
        // Determine which `MakeFunction` results actually escape beyond a
        // no-op `StoreGlobal` for a static `def` (a global with no storage).
        let mut live_values: HashSet<crate::ir::ValueId> = HashSet::new();
        for block in &func.blocks {
            for inst in &block.insts {
                if let crate::ir::Inst::StoreGlobal { name, val } = inst {
                    let key = state.resolve_symbol(module, name);
                    if !state.module_globals.contains_key(&key) {
                        continue;
                    }
                    live_values.insert(*val);
                    continue;
                }
                for u in inst.used_values() {
                    live_values.insert(u);
                }
            }
            for u in block.term.used_values() {
                live_values.insert(u);
            }
        }
        for block in &func.blocks {
            for inst in &block.insts {
                match inst {
                    crate::ir::Inst::CallStatic { func: target, .. }
                    | crate::ir::Inst::CallStar { callee: crate::ir::StarCallee::Static(target), .. }
                    | crate::ir::Inst::FunctionRef { func: target, .. }
                    | crate::ir::Inst::MakeClosure { func: target, .. }
                    | crate::ir::Inst::MakeGenerator { func: target, .. } => {
                        let resolved = state.resolve_symbol(module, target);
                        mark(&resolved, &mut reachable, &mut worklist);
                        mark(target, &mut reachable, &mut worklist);
                    }
                    crate::ir::Inst::MakeFunction { dst, func: target, .. } => {
                        if live_values.contains(dst) {
                            let resolved = state.resolve_symbol(module, target);
                            mark(&resolved, &mut reachable, &mut worklist);
                            mark(target, &mut reachable, &mut worklist);
                        }
                    }
                    _ => {}
                }
            }
        }
    }
    reachable
}
