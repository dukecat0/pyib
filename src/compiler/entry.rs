use super::*;

pub(crate) fn scan_list_dict_usage(units: &[CodeUnit]) -> (bool, bool) {
    let mut uses_list = false;
    let mut uses_dict = false;
    for unit in units {
        // A `*args` parameter arrives as a tuple, which lives in the list
        // tables -- so a program whose only sequence is a vararg still needs
        // them. Without this the tables stay dummy globals and packing the
        // tuple writes through them.
        if unit.vararg_name.is_some() {
            uses_list = true;
        }
        for instr in &unit.instructions {
            match instr.opname.as_str() {
                // UNPACK_EX collects the starred targets into a fresh list, so
                // it needs the tables even when the program builds no other
                // sequence.
                "BUILD_LIST" | "LIST_EXTEND" | "BUILD_TUPLE" | "UNPACK_SEQUENCE"
                | "UNPACK_EX" => uses_list = true,
                "BUILD_MAP" | "BUILD_CONST_KEY_MAP" => uses_dict = true,
                "LOAD_CONST" if instr.argval.is_array() => uses_list = true,
                // A stdlib member reached by its bare name: `from os.path
                // import normpath` then `normpath(p)`. The registry says which
                // tables it needs, so a name that is also an ordinary local
                // only ever turns on a table that goes unused.
                "LOAD_NAME" | "LOAD_GLOBAL" | "IMPORT_FROM" => {
                    let name = instr.argrepr.trim();
                    match name {
                        "list" | "tuple" | "reversed" | "sum" | "min" | "max" => uses_list = true,
                        "dict" => uses_dict = true,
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
                        // `split` builds a list and `join` consumes one. Both
                        // are string methods here; the `os.path` functions of
                        // the same names are the registry's business below.
                        "split" | "join" => uses_list = true,
                        // `.keys()`/`.values()`/`.items()` build a fresh list
                        // (`.items()` a list of tuples), regardless of whether
                        // the program otherwise ever builds one.
                        "keys" | "values" | "items" => uses_list = true,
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
    (uses_list, uses_dict)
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

/// What a successful compile produced.
pub struct Compiled {
    pub llvm_ir: String,
    /// The `PYIB_EMIT_IR` report, when it was asked for. Produced here rather
    /// than by the caller because it must describe the units the compile
    /// actually used -- pruned, and past the retry loop -- and be printed from
    /// the same `Program` codegen read.
    pub ir_report: Option<String>,
}

/// Why a compile attempt stopped.
enum CompileFailure {
    /// A module body would not lower. The module cannot exist, but the program
    /// may still work without it, so the caller retries with it removed.
    ModuleBody(String, String),
    Fatal(String),
}

pub fn compile_units_to_llvm_ir(units: &[CodeUnit], script_path: &Path) -> Result<Compiled, String> {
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
        match compile_once(units, script_path, &failed) {
            Ok(compiled) => return Ok(compiled),
            Err(CompileFailure::Fatal(message)) => return Err(message),
            Err(CompileFailure::ModuleBody(module, reason)) => {
                eprintln!("note: module '{module}' cannot be built ({reason}); importing it will exit(1)");
                failed.insert(module);
            }
        }
    }
}

fn compile_once(
    units: &[CodeUnit],
    _script_path: &Path,
    already_failed: &HashSet<String>,
) -> Result<Compiled, CompileFailure> {
    // Reported out of band so the body below can keep using `?` throughout.
    let mut module_failure = None;
    match compile_units_inner(units, already_failed, &mut module_failure) {
        Ok(compiled) => Ok(compiled),
        Err(message) => Err(match module_failure {
            Some((module, reason)) => CompileFailure::ModuleBody(module, reason),
            None => CompileFailure::Fatal(message),
        }),
    }
}

fn compile_units_inner(
    units: &[CodeUnit],
    already_failed: &HashSet<String>,
    module_failure: &mut Option<(String, String)>,
) -> Result<Compiled, String> {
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
    let call_position_loads = collect_call_position_loads(units);
    let (aliases, module_refs) = collect_import_aliases(units, &known_modules);
    let imported_names: HashSet<String> = aliases
        .keys()
        .chain(module_refs.keys())
        .cloned()
        .collect();
    let mut classes = collect_classes(units);
    resolve_class_bases(&mut classes, &aliases);
    // After the bases resolve, so a subclass's layout can inherit the
    // attributes its base's `__init__` sets.
    assign_attribute_slots(units, &mut classes);
    let uses_environ = units.iter().any(|unit| {
        unit.instructions.iter().any(|instr| {
            matches!(instr.opname.as_str(), "LOAD_ATTR" | "LOAD_METHOD")
                && matches!(
                    instr.argrepr.rsplit(' ').next().unwrap_or("").trim(),
                    // All three read the dict, so all three need it built.
                    "environ" | "getenv" | "expanduser"
                )
        })
    });
    let uses_paths = units.iter().any(|unit| {
        unit.instructions.iter().any(|instr| {
            matches!(instr.opname.as_str(), "LOAD_ATTR" | "LOAD_METHOD" | "LOAD_NAME" | "LOAD_GLOBAL")
                && instr.argrepr.rsplit(' ').next().unwrap_or("").trim() == "Path"
        })
    });
    // Scanned rather than read off `state.uses_argparse`, which only becomes
    // true once an `ArgumentParser(...)` has been *emitted* -- too late for a
    // decision the safepoint placement needs before the program is built.
    let uses_argparse_anywhere = units.iter().any(|unit| {
        unit.instructions.iter().any(|instr| {
            instr.argrepr.rsplit(' ').next().unwrap_or("").trim() == "ArgumentParser"
        })
    });
    let (mut uses_list, uses_dict) = scan_list_dict_usage(units);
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

    let context = Context::create();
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
    let (
        gen_kind_ptr,
        gen_state_ptr,
        gen_sp_ptr,
        gen_values_ptr,
        gen_tags_ptr,
        next_gen_id_ptr,
        gen_table_capacity_ptr,
    );
    if uses_generators {
        gen_kind_ptr = internal_global!(&module, ptr_type, "pyib_gen_kind");
        gen_state_ptr = internal_global!(&module, ptr_type, "pyib_gen_state");
        gen_sp_ptr = internal_global!(&module, ptr_type, "pyib_gen_sp");
        gen_values_ptr = internal_global!(&module, ptr_type, "pyib_gen_values");
        gen_tags_ptr = internal_global!(&module, ptr_type, "pyib_gen_tags");
        next_gen_id_ptr = internal_global!(&module, i32_type, "pyib_next_gen_id");
        gen_table_capacity_ptr = internal_global!(&module, i32_type, "pyib_gen_table_capacity");
    } else {
        let dummy = internal_global!(&module, ptr_type, "_");
        gen_kind_ptr = dummy;
        gen_state_ptr = dummy;
        gen_sp_ptr = dummy;
        gen_values_ptr = dummy;
        gen_tags_ptr = dummy;
        next_gen_id_ptr = dummy;
        gen_table_capacity_ptr = dummy;
    }

    let (
        object_class_ptr,
        object_attrs_ptr,
        next_object_id_ptr,
        object_table_capacity_ptr,
    );
    if !classes.is_empty() {
        object_class_ptr = internal_global!(&module, ptr_type, "pyib_object_class");
        object_attrs_ptr = internal_global!(&module, ptr_type, "pyib_object_attrs");
        next_object_id_ptr = internal_global!(&module, i32_type, "pyib_next_object_id");
        object_table_capacity_ptr =
            internal_global!(&module, i32_type, "pyib_object_table_capacity");
    } else {
        let dummy = internal_global!(&module, ptr_type, "_");
        object_class_ptr = dummy;
        object_attrs_ptr = dummy;
        next_object_id_ptr = dummy;
        object_table_capacity_ptr = dummy;
    }

    // Declarations against runtime/containers.c, for the same reason as the
    // list columns above.
    let dict_key_values_ptr = extern_global(&module, ptr_type, "pyib_dict_key_values");
    let dict_key_tags_ptr = extern_global(&module, ptr_type, "pyib_dict_key_tags");
    let dict_values_ptr = extern_global(&module, ptr_type, "pyib_dict_values");
    let dict_value_tags_ptr = extern_global(&module, ptr_type, "pyib_dict_value_tags");
    let dict_lengths_ptr = extern_global(&module, ptr_type, "pyib_dict_lengths");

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
    let exc_codes_ptr = shared_global!(&module, ptr_type, "pyib_exc_codes");
    let exc_messages_ptr = shared_global!(&module, ptr_type, "pyib_exc_messages");
    let exc_args_ptr = shared_global!(&module, ptr_type, "pyib_exc_args");
    let exc_causes_ptr = internal_global!(&module, ptr_type, "pyib_exc_causes");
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
    let parents_type = i32_type.array_type(exc_classes.len() as u32);
    let parents_global = module.add_global(parents_type, None, "pyib_exc_parents");
    parents_global.set_linkage(Linkage::Internal);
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
    let memcmp_fn = module.add_function(
        "memcmp",
        i32_type.fn_type(&[ptr_type.into(), ptr_type.into(), i32_type.into()], false),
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
    let getuid_fn = module.add_function("getuid", i32_type.fn_type(&[], false), None);
    // Whole-file reads, via stdio so the size comes from `ftell` rather than
    // `struct stat`. Offsets are `long`, hence i64.
    let i64_type = context.i64_type();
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
    let string_cmp_fn = rt.get("pyib_string_cmp");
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

    let (mut string_ids, mut string_values) = collect_string_constants(units);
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
    // Messages for the exceptions pyib raises itself. Every builtin operation
    // that raises checks `uses_exceptions` first and exits silently without it,
    // so in a program with no exception constructs none of these is reachable.
    // The empty string is seeded either way: it is the message an argument-less
    // exception carries, and other paths want it too.
    intern_string(&mut string_ids, &mut string_values, "");
    if uses_exceptions {
        for text in exception_message_texts() {
            intern_string(&mut string_ids, &mut string_values, text);
        }
    }
    let num_string_constants = string_values.len();

    let function_names: HashSet<String> = units
        .iter()
        .filter(|unit| !unit.is_module_body)
        .map(|unit| unit.name.clone())
        .collect();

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
        if generators.contains_key(&unit.name) {
            params.push(i32_type.into());
        } else {
            // One `(value, tag)` pair per positional parameter, plus one more
            // for the `*args` tuple when the function takes one.
            let pair_count = unit.arg_count + usize::from(unit.vararg_name.is_some());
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
    let function_defaults = collect_function_defaults(units);

    // Module-level variables live in globals so functions can read them; see
    // `collect_module_globals`.
    let module_globals: HashMap<String, (PointerValue, PointerValue)> =
        collect_module_globals(units, &function_names, &classes, &imported_names)
            .into_iter()
            .map(|name| {
                let ident = sanitize_ident(&name);
                let value = internal_global!(&module, f64_type, &format!("pyib_g_{ident}"));
                let tag = internal_global!(&module, i32_type, &format!("pyib_g_{ident}_tag"));
                (name, (value, tag))
            })
            .collect();

    check_import_shadowing(units, &aliases, &module_refs, &function_names, &classes)?;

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
    let symbols = crate::ir::Symbols::new(
        aliases.clone(),
        function_names.clone(),
        classes.keys().cloned().collect(),
        module_globals.keys().cloned().collect(),
        generators.keys().cloned().collect(),
        functions.keys().cloned().collect(),
    )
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
                seen.1 += usize::from(generators.contains_key(qualname));
            }
        }
        per_name
            .into_iter()
            .filter(|(_, (total, generators))| *total == *generators)
            .map(|(name, _)| name.to_owned())
            .collect()
    });

    let mut state = CompilerState {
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
        memcmp_fn,
        strlen_fn,
        mkdir_fn,
        access_fn,
        getuid_fn,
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
        string_cmp_fn,
        string_ptrs_ptr,
        string_lengths_ptr,
        num_string_constants,
        true_string_id,
        false_string_id,
        none_string_id,
        functions,
        function_names,
        function_params,
        function_varargs,
        function_defaults,
        function_return_tags,
        string_ids,
        string_values,
        uses_list,
        uses_dict,
        uses_paths,
        classes,
        attr_slot_tables: HashMap::new(),
        module_globals,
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
        gen_done_ptr,
        generators,
        call_position_loads,
        unavailable_modules,
        import_names,
        import_from_symbols,
        object_class_ptr,
        object_attrs_ptr,
        next_object_id_ptr,
        object_table_capacity_ptr,
        uses_exceptions,
        exc_type_ptr,
        exc_value_ptr,
        exc_current_ptr,
        exc_current_value_ptr,
        exc_codes_ptr,
        exc_messages_ptr,
        exc_args_ptr,
        exc_causes_ptr,
        next_exc_id_ptr,
        exc_table_capacity_ptr,
        new_exception_fn,
        exc_matches_fn,
        exc_parents_ptr,
        exc_classes,
        uses_argparse: false,
        // Three features keep ids somewhere the collector cannot read them: a
        // generator's frame is two buffers this module owns, `os.environ` is a
        // dict in an internal global rather than a named one, and an argparser
        // holds its strings in a compile-time registry. Any of them and no
        // safepoint is placed -- see `safepoint_blocks`.
        collector_safe: !uses_generators && !uses_environ && !uses_argparse_anywhere,
        argparse_defs: Vec::new(),
        next_argparse_id: 0,
        symbols,
    };

    emit_new_exception_function(&mut state)?;
    emit_exc_matches_function(&mut state)?;
    // pyib_string_eq, pyib_string_cmp, pyib_print_value and pyib_deep_equal
    // used to be emitted here. They are C now (runtime/strings.c, print.c,
    // equal.c), so there is nothing to build -- the declarations from
    // `declare_runtime` are all the module needs.

    // `PYIB_STRICT=1` restores the old behaviour, where any unit pyib cannot
    // lower fails the whole build.
    let strict_units = std::env::var_os("PYIB_STRICT").is_some();
    let mut stubbed: Vec<(String, String)> = Vec::new();

    // Stage 1's IR path, off unless asked for. Codegen from the IR has no tag
    // information to specialise with yet -- that is Stage 2 -- so it is not the
    // default; what it is for now is being *provably equivalent*, by running the
    // suite with and without it.
    let use_ir_codegen = std::env::var_os("PYIB_USE_IR").is_some();
    let emit_ir_report = std::env::var_os("PYIB_EMIT_IR").is_some();
    let mut ir_emitted = 0usize;
    // Why a unit that *lowered* was still not emitted -- the list to work down.
    // A unit the lowerer refused is already in `Program::refusals`.
    let mut ir_skipped: Vec<String> = Vec::new();

    // The whole-program lowering and its two interprocedural fixpoints, in one
    // place -- see `ir::Program`. Built for the report as well as for codegen,
    // and from the same units the compile uses: the report used to run over the
    // *unpruned* list and to skip parameter inference entirely, so it described
    // a different program from the one being built.
    //
    // `None` when neither is asked for, since the emitter path reads nothing
    // from it and lowering the program is not free.
    let ir_program = (use_ir_codegen || emit_ir_report)
        .then(|| crate::ir::Program::lower(&units, &state.symbols));

    // `degen` gives a generator locals the bytecode has no name for -- the
    // spills that carry the operand stack across a suspension, and three per
    // loop for its position. They are frame slots like any other local, so the
    // frame has to be big enough for them, and it is *allocated at the call
    // site*: whichever path emits the caller reads this table. Grown before the
    // loop below for that reason, and grown even when the body ends up on the
    // emitter's path, where a larger frame is only a larger frame -- every
    // offset in it is derived from this count.
    if let Some(program) = &ir_program {
        for (name, info) in state.generators.iter_mut() {
            if let Some(func) = program.func(name) {
                info.local_count = info.local_count.max(func.locals.len());
            }
        }
    }

    for unit in units {
        // A class body is only a recipe for building the class -- it assigns
        // __module__/__qualname__ and the methods. `collect_classes` already
        // read what matters, and its instructions (`LOAD_NAME __name__`) have no
        // native meaning, so it is never emitted.
        if state.classes.contains_key(&unit.name) {
            continue;
        }
        let spec = unit_specializations
            .get(&unit.name)
            .cloned()
            .unwrap_or_default();

        // The IR path, when this unit lowers, verifies and emits. Opt-in while
        // codegen has no tag information to work from -- see DESIGN.md, Stage 1
        // -- so the default build is unaffected and the two can be compared by
        // running the suite twice.
        if use_ir_codegen
            && try_emit_from_ir(
                &mut state,
                unit,
                &spec,
                ir_program.as_ref().expect("the IR path builds a Program"),
                &mut ir_skipped,
            )?
        {
            ir_emitted += 1;
            continue;
        }

        if let Err(reason) = emit_code_unit(&mut state, unit, spec) {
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

    if use_ir_codegen {
        let program = ir_program.as_ref().expect("the IR path builds a Program");
        eprintln!("ir: {ir_emitted} unit(s) emitted from the IR");
        // A unit that lowered but did not verify is a bug in the lowerer, not an
        // unsupported construct, so it is called out here rather than counted as
        // an ordinary refusal.
        for (name, reason) in program.refusals() {
            if let crate::ir::program::Refusal::Invalid(_) = reason {
                eprintln!("ir-skip: {name}: {reason}");
            }
        }
        for reason in &ir_skipped {
            eprintln!("ir-skip: {reason}");
        }
    }

    // Allocations that outlive the loop that made them, named at compile time.
    //
    // MEMORY.md's promise is *peak live data + garbage in the current region
    // chain*, and this is the residual: an allocation a loop cannot reclaim
    // grows with the iteration count, which is the program's own retention
    // rather than a compiler failure. A compiler that says where its output
    // will grow is worth having on its own, and it falls out of a pass the
    // reclamation needs anyway.
    //
    // Only when the IR was built, since that is what carries the analysis;
    // it becomes unconditional when the IR path is the default. Compiler
    // stderr is not part of what `run_compare.py` diffs -- that compares the
    // *program's* -- so this is free to be chatty.
    if let Some(program) = &ir_program {
        for (name, lowered) in program.units() {
            let crate::ir::program::Lowered::Ok { func, tags, .. } = lowered else {
                continue;
            };
            for site in crate::ir::escape::analyse(func, tags, program.receivers()) {
                if !site.grows() {
                    continue;
                }
                let offset = func
                    .block_offsets
                    .get(site.block.0 as usize)
                    .copied()
                    .unwrap_or(0);
                eprintln!(
                    "note: {} allocated in {name} (offset {offset}) escapes the enclosing loop\n      \
                     memory will grow with the iteration count",
                    site.what
                );
            }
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
        .add_function("main", state.i32_type.fn_type(&[], false), None);
    let entry = state.context.append_basic_block(main_fn, "entry");
    state.builder.position_at_end(entry);
    emit_string_table_init(&mut state)?;
    // Before any module body runs, so a collection at the first safepoint
    // already sees every root.
    emit_gc_init(&mut state)?;
    if uses_environ {
        emit_environ_init(&mut state)?;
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
    link_runtime_bitcode(&context, &state.module)?;
    optimize_module_for_output(&state.module)?;
    state
        .module
        .verify()
        .map_err(|msg| format!("LLVM verification failed after optimization: {msg}"))?;
    Ok(Compiled {
        llvm_ir: state.module.print_to_string().to_string(),
        // Printed from the `Program` the compile itself used, so the report and
        // codegen cannot describe different programs.
        ir_report: ir_program
            .filter(|_| emit_ir_report)
            .map(|program| {
                eprintln!(
                    "ir: {}/{} units lowered and verified",
                    program.lowered_count(),
                    // Units either path would emit. `units.len()` counted class
                    // bodies, which neither emits, so the ratio understated
                    // coverage by every class in the program.
                    program.emittable_count()
                );
                crate::ir::print::report(&program)
            }),
    })
}

/// Pull the runtime's bitcode into the generated module, if there is any.
///
/// This is the difference between the runtime being *linked to* and being *part
/// of* the program. An archive member is opaque to the optimiser: every call
/// into it is a call, and anything the program does not use survives to the
/// linker, where `--gc-sections` can drop whole functions but not the arms
/// inside one. Merged in here, before `default<O1>` and before clang's `-O2`
/// sees the result, `pyib_deep_equal` on two numbers inlines to a compare and
/// `pyib_print_value` folds to the single arm the caller's tag selects.
///
/// Everything the runtime defines is made internal first. That is what licenses
/// the dead-stripping: an external definition has to survive in case something
/// outside calls it, and after this link nothing is outside.
///
/// Returns `Ok(())` having done nothing when `build.rs` produced no bitcode, in
/// which case `main.rs` puts the archive on the clang command line instead. The
/// two paths must stay behaviourally identical -- they are the same C.
fn link_runtime_bitcode<'ctx>(context: &'ctx Context, module: &Module<'ctx>) -> Result<(), String> {
    if !crate::runtime::uses_bitcode() {
        return Ok(());
    }
    let paths = crate::runtime::bitcode_paths()
        .map_err(|err| format!("could not write out the runtime bitcode: {err}"))?;

    // Every runtime module goes in *before* anything is internalized. The two
    // steps cannot interleave: `print.c` calls `pyib_string_eq` and reads
    // `pyib_string_ptrs`, both defined in `strings.c`, and an internal symbol is
    // invisible to a later link -- so internalizing as we went left print.bc's
    // declarations permanently unresolved.
    let mut defined: Vec<String> = Vec::new();
    for path in paths {
        let buffer = MemoryBuffer::create_from_file(&path)
            .map_err(|msg| format!("failed to read {}: {msg}", path.display()))?;
        let runtime = Module::parse_bitcode_from_buffer(&buffer, context)
            .map_err(|msg| format!("failed to parse {}: {msg}", path.display()))?;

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

        module
            .link_in_module(runtime)
            .map_err(|msg| format!("failed to link {}: {msg}", path.display()))?;
    }

    for name in defined {
        if let Some(function) = module.get_function(&name) {
            function.set_linkage(Linkage::Internal);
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
/// can be moved independently and measured apart. Codon compiles at `-O3`; the
/// default here is `O1` because the module already arrives with the runtime
/// bitcode inlined into it and clang optimises the whole thing again afterwards,
/// so what this pass buys is mostly cleanup before that second pass.
fn module_opt_level() -> (String, OptimizationLevel) {
    let level = std::env::var("PYIB_MODULE_OPT").unwrap_or_else(|_| "1".to_owned());
    let machine = match level.as_str() {
        "0" => OptimizationLevel::None,
        "2" => OptimizationLevel::Default,
        "3" => OptimizationLevel::Aggressive,
        _ => OptimizationLevel::Less,
    };
    (format!("default<O{level}>"), machine)
}

pub(crate) fn optimize_module_for_output(module: &Module<'_>) -> Result<(), String> {
    if std::env::var_os("PYIB_NO_OPT").is_some() {
        return Ok(());
    }
    Target::initialize_all(&InitializationConfig::default());

    let (pipeline, machine_level) = module_opt_level();

    let target_triple = TargetMachine::get_default_triple();
    let target = Target::from_triple(&target_triple)
        .map_err(|msg| format!("failed to resolve LLVM target: {msg}"))?;
    let target_machine = target
        .create_target_machine(
            &target_triple,
            "generic",
            "",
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

pub(crate) fn emit_code_unit<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &CodeUnit,
    spec: SpecializationInfo,
) -> Result<(), String> {
    validate_supported_unit(unit)?;

    let function = *state
        .functions
        .get(&unit.name)
        .ok_or_else(|| format!("missing function for code unit {}", unit.name))?;

    let entry = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry);

    // A generator's frame has to survive between calls, so it lives on the
    // heap and is reached through the generator id this step was called with.
    // Everything downstream refers to the frame through these pointers and so
    // needs no changes; `push_value` GEPs an array type off `stack_ptr` either
    // way, and neither knows nor cares where the memory came from.
    let generator = state.generators.get(&unit.name).cloned();
    let stack_capacity = generator
        .as_ref()
        .map(|info| info.stack_size)
        .unwrap_or_else(|| unit.stack_size.max(1));
    let stack_length = u32::try_from(stack_capacity)
        .map_err(|_| format!("operand stack for {} is too large", unit.name))?;
    let stack_type = state.f64_type.array_type(stack_length);
    let tag_stack_type = state.i32_type.array_type(stack_length);
    let (stack_ptr, tag_stack_ptr, sp_ptr, gen_frame) = match &generator {
        Some(info) => {
            let id = function
                .get_nth_param(0)
                .ok_or_else(|| format!("generator {} has no id parameter", unit.name))?
                .into_int_value();
            let frame = emit_generator_frame(state, id)?;
            let stack_ptr = emit_frame_slot(
                state,
                frame.values,
                state.f64_type.into(),
                info.stack_base(),
                "gen_stack",
            )?;
            let tag_stack_ptr = emit_frame_slot(
                state,
                frame.tags,
                state.i32_type.into(),
                info.local_count,
                "gen_stack_tags",
            )?;
            let slots = GeneratorFrameSlots {
                values: frame.values,
                state_ptr: frame.state_ptr,
                iter_base: info.iter_base(),
                iter_index: info.iter_index.clone(),
            };
            (stack_ptr, tag_stack_ptr, frame.sp_ptr, Some(slots))
        }
        None => {
            let stack_ptr = state
                .builder
                .build_alloca(stack_type, "stack")
                .map_err(builder_error)?;
            let tag_stack_ptr = state
                .builder
                .build_alloca(tag_stack_type, "stack_tags")
                .map_err(builder_error)?;
            let sp_ptr = state
                .builder
                .build_alloca(state.i32_type, "sp")
                .map_err(builder_error)?;
            (stack_ptr, tag_stack_ptr, sp_ptr, None)
        }
    };
    let list_value_ptrs_ptr = state.list_value_ptrs_ptr;
    let list_tag_ptrs_ptr = state.list_tag_ptrs_ptr;
    let list_lengths_ptr = state.list_lengths_ptr;
    let dict_key_values_ptr = state.dict_key_values_ptr;
    let dict_key_tags_ptr = state.dict_key_tags_ptr;
    let dict_values_ptr = state.dict_values_ptr;
    let dict_value_tags_ptr = state.dict_value_tags_ptr;
    let dict_lengths_ptr = state.dict_lengths_ptr;
    let object_class_ptr = state.object_class_ptr;
    let object_attrs_ptr = state.object_attrs_ptr;
    let next_object_id_ptr = state.next_object_id_ptr;
    let object_table_capacity_ptr = state.object_table_capacity_ptr;
    // Not for a generator: its `sp` lives in the saved frame and is set once,
    // when the generator is built. Zeroing it here runs on every *resume* too,
    // which threw away the operand stack the suspension had preserved -- the
    // iterator marker a `for` loop keeps there came back as garbage, and the
    // element load faulted on a null buffer.
    if generator.is_none() {
        state
            .builder
            .build_store(sp_ptr, state.i32_type.const_zero())
            .map_err(builder_error)?;
    }

    // Names this unit reaches as module globals bind to the shared globals
    // rather than to fresh allocas. Always tagged: a global is visible to every
    // function, so no single unit's view of its type can justify unboxing it.
    let unit_global_names = collect_unit_global_names(unit);

    let mut local_reprs = HashMap::new();
    // A generator's locals live in its frame, at the `co_varnames` index, and
    // are always tagged: unboxing one would lose its type across a suspension.
    if let Some(info) = &generator {
        let frame = gen_frame
            .as_ref()
            .ok_or_else(|| format!("generator {} has no frame", unit.name))?;
        let tags = emit_generator_frame(
            state,
            function
                .get_nth_param(0)
                .ok_or_else(|| format!("generator {} has no id parameter", unit.name))?
                .into_int_value(),
        )?
        .tags;
        for (index, name) in unit.varnames.iter().enumerate() {
            let value = emit_frame_slot(
                state,
                frame.values,
                state.f64_type.into(),
                index,
                &format!("{}_slot", sanitize_ident(name)),
            )?;
            let tag = emit_frame_slot(
                state,
                tags,
                state.i32_type.into(),
                index,
                &format!("{}_tag_slot", sanitize_ident(name)),
            )?;
            local_reprs.insert(name.clone(), LocalRepr::Tagged { value, tag });
        }
        let _ = info;
    }
    for name in collect_variable_names(unit) {
        if local_reprs.contains_key(&name) {
            continue;
        }
        let ident = sanitize_ident(&name);
        if unit_global_names.contains(&name) {
            // Through the alias map, so `from m import LIMIT` binds the local
            // name to *m*'s global rather than looking for one of our own.
            let key = state.resolve_symbol(&unit.module, &name);
            if let Some((value, tag)) = state.module_globals.get(&key).copied() {
                local_reprs.insert(name, LocalRepr::Tagged { value, tag });
                continue;
            }
        }
        if spec.number_locals.contains(&name) {
            let value = state
                .builder
                .build_alloca(state.f64_type, &format!("{ident}_num"))
                .map_err(builder_error)?;
            state
                .builder
                .build_store(value, state.f64_type.const_float(0.0))
                .map_err(builder_error)?;
            local_reprs.insert(name, LocalRepr::Number { value });
        } else {
            let value = state
                .builder
                .build_alloca(state.f64_type, &format!("{ident}_ptr"))
                .map_err(builder_error)?;
            let tag = state
                .builder
                .build_alloca(state.i32_type, &format!("{ident}_tag_ptr"))
                .map_err(builder_error)?;
            state
                .builder
                .build_store(value, state.f64_type.const_float(0.0))
                .map_err(builder_error)?;
            state
                .builder
                .build_store(tag, tag_const(state, TAG_FLOAT))
                .map_err(builder_error)?;
            local_reprs.insert(name, LocalRepr::Tagged { value, tag });
        }
    }

    // A generator's arguments were stored into its frame when it was built, so
    // there is nothing to copy out of the parameter list -- there is no
    // parameter list, only the id.
    let fast_names = if generator.is_some() {
        BTreeMap::new()
    } else {
        collect_fast_index_names(unit)
    };
    // The `*args` tuple is the pair just past the positional ones. It is named
    // rather than indexed because its `co_varnames` slot sits after any
    // keyword-only parameters, which is not `arg_count`.
    let mut bound_params: Vec<(usize, &String)> = (0..unit.arg_count)
        .filter_map(|index| fast_names.get(&index).map(|name| (index, name)))
        .collect();
    if let Some(name) = &unit.vararg_name {
        if generator.is_none() {
            bound_params.push((unit.arg_count, name));
        }
    }
    for (index, name) in bound_params {
        {
            if let Some(repr) = local_reprs.get(name) {
                match repr {
                    LocalRepr::Number { value } => {
                        let value_arg = function
                            .get_nth_param((index * 2) as u32)
                            .ok_or_else(|| {
                                format!("missing value parameter {index} for {}", unit.name)
                            })?
                            .into_float_value();
                        state
                            .builder
                            .build_store(*value, value_arg)
                            .map_err(builder_error)?;
                    }
                    LocalRepr::Tagged { value, tag } => {
                        let value_arg = function
                            .get_nth_param((index * 2) as u32)
                            .ok_or_else(|| {
                                format!("missing value parameter {index} for {}", unit.name)
                            })?
                            .into_float_value();
                        let tag_arg = function
                            .get_nth_param((index * 2 + 1) as u32)
                            .ok_or_else(|| {
                                format!("missing tag parameter {index} for {}", unit.name)
                            })?
                            .into_int_value();
                        state
                            .builder
                            .build_store(*value, value_arg)
                            .map_err(builder_error)?;
                        state
                            .builder
                            .build_store(*tag, tag_arg)
                            .map_err(builder_error)?;
                    }
                }
            }
        }
    }

    if unit.instructions.is_empty() {
        let empty_unit = UnitState {
            stack_ptr,
            tag_stack_ptr,
            sp_ptr,
            stack_type,
            tag_stack_type,
            local_reprs,
            list_value_ptrs_ptr,
            list_tag_ptrs_ptr,
            list_lengths_ptr,
            dict_key_values_ptr,
            dict_key_tags_ptr,
            dict_values_ptr,
            dict_value_tags_ptr,
            dict_lengths_ptr,
            object_class_ptr,
            object_attrs_ptr,
            next_object_id_ptr,
            object_table_capacity_ptr,
            gen_frame: None,
            unit_name: unit.name.clone(),
            is_module_body: unit.is_module_body,
            module: unit.module.clone(),
            known_string_locals: HashMap::new(),
            known_tag_locals: HashMap::new(),
            known_argparser_id_locals: HashMap::new(),
            call_targets: Vec::new(),
            pending_kw_names: None,
            blocks: Vec::new(),
            offset_to_block: HashMap::new(),
            iter_successors: HashMap::new(),
            iterators: HashMap::new(),
            known_string_stack: Vec::new(),
            known_tag_stack: Vec::new(),
            known_argparser_id_stack: Vec::new(),
            range_for_iters: spec.range_for_iters.clone(),
            integer_ops: spec.integer_ops.clone(),
            slice_slots: HashMap::new(),
            next_slice_id: 0,
            none_stack: Vec::new(),
            known_slice_stack: Vec::new(),
            range_args: None,
            cleanup_runtime_on_return: false,
            exc_table: Vec::new(),
            exc_landing_pads: HashMap::new(),
            exc_handler_info: HashMap::new(),
        };
        emit_unit_return(state, &empty_unit, none_value(state))?;
        return Ok(());
    }

    let mut leaders = build_cfg_leaders(&unit.instructions, &unit.exception_table);
    // Every offset the entry switch can jump to has to start a block, or it
    // would land mid-block and the values defined above it in that block would
    // not dominate their uses.
    leaders.extend(generator_resume_targets(unit, &state.generators));
    let blocks = split_blocks(&unit.instructions, &leaders);
    let mut llvm_blocks = Vec::with_capacity(blocks.len());
    let mut offset_to_block = HashMap::new();
    for block in &blocks {
        let offset = block
            .first()
            .map(|instruction| instruction.offset)
            .unwrap_or(0);
        let bb = state
            .context
            .append_basic_block(function, &format!("b{offset}"));
        llvm_blocks.push(bb);
        offset_to_block.entry(offset).or_insert(bb);
    }

    let first_offset = unit
        .instructions
        .first()
        .map(|instruction| instruction.offset)
        .ok_or_else(|| format!("code unit {} has no instructions", unit.name))?;
    let first_bb = *offset_to_block
        .get(&first_offset)
        .ok_or_else(|| format!("missing first basic block for offset {first_offset}"))?;
    // A generator re-enters where it left off. Every resume offset is a block
    // leader (see `generator_resume_targets`), so the switch lands at the top
    // of a block and no value defined earlier in one has to dominate it --
    // which is exactly why the frame had to leave the allocas.
    if let (Some(info), Some(frame)) = (&generator, &gen_frame) {
        let resume = state
            .builder
            .build_load(state.i32_type, frame.state_ptr, "gen_resume")
            .map_err(builder_error)?
            .into_int_value();
        let mut cases = Vec::with_capacity(info.resume_offsets.len());
        for (index, offset) in info.resume_offsets.iter().enumerate() {
            let block = *offset_to_block.get(offset).ok_or_else(|| {
                format!("generator {} has no block at resume offset {offset}", unit.name)
            })?;
            cases.push((state.i32_type.const_int(index as u64, false), block));
        }
        let default = cases
            .first()
            .map(|(_, block)| *block)
            .unwrap_or(first_bb);
        state
            .builder
            .build_switch(resume, default, &cases)
            .map_err(builder_error)?;
    } else {
        state
            .builder
            .build_unconditional_branch(first_bb)
            .map_err(builder_error)?;
    }

    let mut unit_state = UnitState {
        gen_frame,
        stack_ptr,
        tag_stack_ptr,
        sp_ptr,
        stack_type,
        tag_stack_type,
        local_reprs,
        list_value_ptrs_ptr,
        list_tag_ptrs_ptr,
        list_lengths_ptr,
        dict_key_values_ptr,
        dict_key_tags_ptr,
        dict_values_ptr,
        dict_value_tags_ptr,
        dict_lengths_ptr,
        object_class_ptr: state.object_class_ptr,
        object_attrs_ptr: state.object_attrs_ptr,
        next_object_id_ptr: state.next_object_id_ptr,
        object_table_capacity_ptr: state.object_table_capacity_ptr,
        unit_name: unit.name.clone(),
        is_module_body: unit.is_module_body,
        module: unit.module.clone(),
        known_string_locals: HashMap::new(),
        // Seeded rather than empty, because a *parameter* is never stored
        // through `emit_store_local` -- the prologue below writes the incoming
        // argument straight into the slot, so nothing else ever records what
        // kind of number it holds. An unboxed parameter then read back as
        // TAG_FLOAT, and `infer_parameter_types` made that reachable for the
        // first time: `def show(n): print(n)` called only with ints printed
        // `0.0`. These are the tags the lattice proved hold for the whole unit,
        // which is exactly what is true on entry.
        known_tag_locals: spec.stable_tag_locals.clone(),
        known_argparser_id_locals: HashMap::new(),
        call_targets: Vec::new(),
        pending_kw_names: None,
        blocks: llvm_blocks,
        offset_to_block,
        iter_successors: collect_iter_successors(&unit.instructions),
        iterators: HashMap::new(),
        known_string_stack: Vec::new(),
        known_tag_stack: Vec::new(),
        known_argparser_id_stack: Vec::new(),
        range_for_iters: spec.range_for_iters,
        integer_ops: spec.integer_ops,
        slice_slots: HashMap::new(),
        next_slice_id: 0,
        none_stack: Vec::new(),
        known_slice_stack: Vec::new(),
        range_args: None,
        cleanup_runtime_on_return: false,
        exc_table: unit.exception_table.clone(),
        exc_landing_pads: HashMap::new(),
        exc_handler_info: HashMap::new(),
    };

    build_exc_handler_maps(state, &mut unit_state, function);
    let jump_targets = collect_jump_targets(&unit.instructions, &unit.exception_table);
    let stable_tag_locals = spec.stable_tag_locals;

    for (block_index, block) in blocks.iter().enumerate() {
        let bb = unit_state.blocks[block_index];
        let next_bb = unit_state.blocks.get(block_index + 1).copied();
        state.builder.position_at_end(bb);

        if let Some(offset) = block.first().map(|instruction| instruction.offset) {
            // Handler blocks are only entered through a landing pad, which
            // rebuilds the runtime stack. Force the shadow stacks to match.
            if let Some((depth, lasti)) = unit_state.exc_handler_info.get(&offset).copied() {
                reset_shadow_for_handler(&mut unit_state, depth, lasti);
            }
            // Blocks reachable by a jump may be entered with a local holding a
            // different value -- and a different *type* -- than the
            // straight-line predecessor left it (loop back-edges, branch
            // merges). Drop both kinds of stale tracking; the value and its tag
            // are reloaded from the local's slot instead.
            //
            // The tag map is the one that miscompiles rather than merely
            // deoptimising: `if flag: s = "ab"` / `else: s = 5` leaves the
            // else-branch's TAG_FLOAT in the map, so `s + s` after the merge
            // adds the string *ids* on the branch where `s` really is a string,
            // and `len(x)` picks the list path over a string and reads the
            // wrong table. Unboxed locals are unaffected: `LocalRepr::Number`
            // reports TAG_FLOAT from the representation itself, not from here.
            //
            // It resets to the unit-wide provable tags rather than to nothing.
            // Clearing outright also loses the names that never change type,
            // and for those the tag is not an optimisation: attribute and
            // method dispatch is resolved at compile time, so a dict that had
            // simply been through a loop stopped answering `.get()` at all.
            if jump_targets.contains(&offset) {
                unit_state.known_string_locals.clear();
                unit_state.known_tag_locals = stable_tag_locals.clone();
                unit_state.known_argparser_id_locals.clear();
            }
        }

        for instruction in block {
            if block_has_terminator(state) {
                break;
            }
            emit_instruction(state, &mut unit_state, instruction, next_bb)?;
        }

        if !block_has_terminator(state) {
            if let Some(next_bb) = next_bb {
                state
                    .builder
                    .build_unconditional_branch(next_bb)
                    .map_err(builder_error)?;
            } else {
                // Falling off the end of a function yields None, as in CPython.
                emit_unit_return(state, &unit_state, none_value(state))?;
            }
        }
    }

    emit_landing_pads(state, &unit_state)?;

    Ok(())
}
