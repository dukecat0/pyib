const STACK_DEPTH: u32 = 1024;
const TAG_NUMBER: u64 = 0;
const TAG_BOOL: u64 = 1;
const TAG_RANGE: u64 = 2;
const TAG_SLICE: u64 = 3;
const TAG_STRING: u64 = 4;
const TAG_LIST: u64 = 5;
const TAG_DICT: u64 = 6;
const TAG_TUPLE: u64 = 7;
const TAG_EXCEPTION: u64 = 8;
const TAG_EXC_CLASS: u64 = 9;
/// `None`. Carries a payload of 0.0, but the tag keeps it distinct from the
/// number 0 so it prints as `None`, tests falsy, and only compares equal to
/// itself.
const TAG_NONE: u64 = 10;
/// A class instance. Payload is an object id indexing `pyib_object_class` (the
/// instance's class) and `pyib_object_attrs` (a dict id holding its attributes).
const TAG_OBJECT: u64 = 11;
/// `pathlib.Path`. The payload is a string id, like TAG_STRING; the tag is what
/// makes `Path("/a") == "/a"` false and prints it as a path.
const TAG_PATH: u64 = 12;
/// Unit name of the compiled script's own module body.
const MAIN_MODULE_BODY: &str = "__main__:<module>";
const INITIAL_OBJECT_TABLE_CAPACITY: u64 = 256;

/// A class found in the bytecode. Classes are resolved entirely at compile time:
/// `LOAD_BUILD_CLASS` is not executed, its body is scanned instead.
#[derive(Clone, Debug, Default)]
struct ClassInfo {
    /// Runtime class id, stored per instance so method calls can dispatch.
    index: u64,
    /// Method name -> the qualname of the code unit implementing it. Own
    /// methods only; inherited ones are found by walking `bases`.
    methods: HashMap<String, String>,
    /// `@property` methods, keyed the same way. Read as attributes rather than
    /// called, so they are tracked separately from `methods`.
    properties: HashMap<String, String>,
    /// Base class names, in declaration order.
    bases: Vec<String>,
    /// Names the class body binds that are not plain methods: decorated
    /// definitions (`@property`, `@staticmethod`) and class-level variables.
    /// Accessing one must be a compile error -- treating it as an instance
    /// attribute would miss the attribute dict and read garbage.
    unsupported: HashSet<String>,
}
const INITIAL_LIST_TABLE_CAPACITY: u64 = 256;
const INITIAL_DICT_TABLE_CAPACITY: u64 = 256;
const INITIAL_STRING_TABLE_CAPACITY: u64 = 256;
const INITIAL_LIST_CAPACITY: u64 = 8;
const INITIAL_DICT_CAPACITY: u64 = 8;

#[derive(Clone, Debug)]
pub struct CodeUnit {
    /// `co_qualname`: `f`, `Greeter.hello`, `outer.<locals>.inner`. Unique
    /// within a module, unlike `co_name`.
    pub name: String,
    /// The module this unit came from: `__main__` for the compiled script,
    /// otherwise the imported module's name.
    pub module: String,
    /// Whether this unit is a module body (its `<module>` code object) rather
    /// than a function, method, or class body.
    pub is_module_body: bool,
    /// `co_name`. Only used where the bare method name matters.
    // `allow`, not removal: rustc 1.95's dead-code lint ICEs ("slice index
    // starts at N but ends at M") when it reports an unused field in an
    // `include!`d file, because the span it computes crosses the file boundary.
    // See the "convert include! files to real modules" item in TODO.md.
    #[allow(dead_code)]
    pub simple_name: String,
    pub arg_count: usize,
    pub varnames: Vec<String>,
    pub instructions: Vec<PyInstruction>,
    pub exception_table: Vec<ExceptionEntry>,
}

struct CompilerState<'ctx> {
    context: &'ctx Context,
    module: Module<'ctx>,
    builder: Builder<'ctx>,
    f64_type: FloatType<'ctx>,
    i32_type: IntType<'ctx>,
    stack_type: ArrayType<'ctx>,
    tag_stack_type: ArrayType<'ctx>,
    /// `{ double, i32 }` -- the payload/tag pair every user function returns.
    /// Returning the tag rather than inferring it statically is what lets a
    /// function return different types on different paths.
    tagged_type: StructType<'ctx>,
    ptr_type: PointerType<'ctx>,
    list_value_ptrs_ptr: PointerValue<'ctx>,
    list_tag_ptrs_ptr: PointerValue<'ctx>,
    list_lengths_ptr: PointerValue<'ctx>,
    list_capacities_ptr: PointerValue<'ctx>,
    next_list_id_ptr: PointerValue<'ctx>,
    list_table_capacity_ptr: PointerValue<'ctx>,
    dict_key_values_ptr: PointerValue<'ctx>,
    dict_key_tags_ptr: PointerValue<'ctx>,
    dict_values_ptr: PointerValue<'ctx>,
    dict_value_tags_ptr: PointerValue<'ctx>,
    dict_lengths_ptr: PointerValue<'ctx>,
    dict_capacities_ptr: PointerValue<'ctx>,
    next_dict_id_ptr: PointerValue<'ctx>,
    dict_table_capacity_ptr: PointerValue<'ctx>,
    floor_fn: FunctionValue<'ctx>,
    printf_fn: FunctionValue<'ctx>,
    malloc_fn: FunctionValue<'ctx>,
    realloc_fn: FunctionValue<'ctx>,
    free_fn: FunctionValue<'ctx>,
    exit_fn: FunctionValue<'ctx>,
    snprintf_fn: FunctionValue<'ctx>,
    memcpy_fn: FunctionValue<'ctx>,
    memcmp_fn: FunctionValue<'ctx>,
    strlen_fn: FunctionValue<'ctx>,
    /// libc's `char **environ`.
    environ_ptr: PointerValue<'ctx>,
    /// Dict id backing `os.environ`.
    env_dict_ptr: PointerValue<'ctx>,
    /// `(lhs_id, rhs_id) -> i1`: content equality for two heap string ids.
    string_eq_fn: FunctionValue<'ctx>,
    /// `(lhs_id, rhs_id) -> i32`: three-way lexicographic ordering, negative /
    /// zero / positive as `lhs` sorts before / equal to / after `rhs`.
    string_cmp_fn: FunctionValue<'ctx>,
    /// Recursive runtime printer: `(value, tag, repr) -> void`. Containers can
    /// nest to arbitrary depth and the element tag is only known at runtime, so
    /// element rendering has to recurse at *runtime* rather than during emission.
    print_value_fn: FunctionValue<'ctx>,
    string_ptrs_ptr: PointerValue<'ctx>,
    string_lengths_ptr: PointerValue<'ctx>,
    next_string_id_ptr: PointerValue<'ctx>,
    string_table_capacity_ptr: PointerValue<'ctx>,
    num_string_constants: usize,
    true_string_id: usize,
    false_string_id: usize,
    none_string_id: usize,
    functions: HashMap<String, FunctionValue<'ctx>>,
    function_names: HashSet<String>,
    /// Positional parameter names per function, in declaration order. Needed to
    /// bind keyword arguments, which arrive by name rather than by position.
    function_params: HashMap<String, Vec<String>>,
    /// Constant default values per function, aligned to the *last* parameters
    /// (Python fills defaults right to left). Collected from the `MAKE_FUNCTION`
    /// defaults tuple.
    function_defaults: HashMap<String, Vec<JsonValue>>,
    /// Per-function return tag when *every* return agrees on one, `None` when
    /// they disagree. Only a hint now that the tag travels at runtime: it lets
    /// call sites keep compile-time dispatch where the type is unambiguous.
    function_return_tags: HashMap<String, Option<u64>>,
    string_ids: HashMap<String, usize>,
    string_values: Vec<String>,
    uses_list: bool,
    uses_dict: bool,
    /// Whether the program can produce a `Path`, so an attribute load with an
    /// unknown tag has to consider one.
    uses_paths: bool,
    /// Classes by name, with their runtime ids and method tables.
    classes: HashMap<String, ClassInfo>,
    /// Module-level variables, as `(value, tag)` global pointers. Shared by the
    /// module body and every function that reads them.
    module_globals: HashMap<String, (PointerValue<'ctx>, PointerValue<'ctx>)>,
    /// `from m import f` bindings: `importer:f` -> `m:f`.
    aliases: HashMap<String, String>,
    /// `import m` bindings: `importer:m` -> the module name `m`.
    module_refs: HashMap<String, String>,
    /// Every module compiled into this binary.
    known_modules: HashSet<String>,
    /// Class id per object id.
    object_class_ptr: PointerValue<'ctx>,
    /// Attribute dict id per object id.
    object_attrs_ptr: PointerValue<'ctx>,
    next_object_id_ptr: PointerValue<'ctx>,
    object_table_capacity_ptr: PointerValue<'ctx>,
    uses_exceptions: bool,
    exc_type_ptr: PointerValue<'ctx>,
    exc_current_ptr: PointerValue<'ctx>,
}

enum LocalRepr<'ctx> {
    Number {
        value: PointerValue<'ctx>,
    },
    Tagged {
        value: PointerValue<'ctx>,
        tag: PointerValue<'ctx>,
    },
}

struct UnitState<'ctx> {
    stack_ptr: PointerValue<'ctx>,
    tag_stack_ptr: PointerValue<'ctx>,
    sp_ptr: PointerValue<'ctx>,
    local_reprs: HashMap<String, LocalRepr<'ctx>>,
    list_value_ptrs_ptr: PointerValue<'ctx>,
    list_tag_ptrs_ptr: PointerValue<'ctx>,
    list_lengths_ptr: PointerValue<'ctx>,
    list_capacities_ptr: PointerValue<'ctx>,
    next_list_id_ptr: PointerValue<'ctx>,
    list_table_capacity_ptr: PointerValue<'ctx>,
    dict_key_values_ptr: PointerValue<'ctx>,
    dict_key_tags_ptr: PointerValue<'ctx>,
    dict_values_ptr: PointerValue<'ctx>,
    dict_value_tags_ptr: PointerValue<'ctx>,
    dict_lengths_ptr: PointerValue<'ctx>,
    dict_capacities_ptr: PointerValue<'ctx>,
    next_dict_id_ptr: PointerValue<'ctx>,
    dict_table_capacity_ptr: PointerValue<'ctx>,
    object_class_ptr: PointerValue<'ctx>,
    object_attrs_ptr: PointerValue<'ctx>,
    next_object_id_ptr: PointerValue<'ctx>,
    object_table_capacity_ptr: PointerValue<'ctx>,
    known_string_locals: HashMap<String, usize>,
    known_tag_locals: HashMap<String, u64>,
    call_targets: Vec<CallTarget>,
    /// The module this unit belongs to. Bare names in the bytecode resolve
    /// against it, since every symbol is keyed `module:name`.
    module: String,
    /// Names set by `KW_NAMES`, naming the trailing arguments of the next
    /// `CALL`. Taken (and cleared) when that `CALL` is lowered.
    pending_kw_names: Option<Vec<String>>,
    blocks: Vec<BasicBlock<'ctx>>,
    offset_to_block: HashMap<usize, BasicBlock<'ctx>>,
    get_iter_to_for_iter: HashMap<usize, usize>,
    iterators: HashMap<usize, IteratorSlots<'ctx>>,
    known_string_stack: Vec<Option<usize>>,
    known_tag_stack: Vec<Option<u64>>,
    range_for_iters: HashSet<usize>,
    slice_slots: HashMap<u32, SliceSlots<'ctx>>,
    next_slice_id: u32,
    none_stack: Vec<bool>,
    known_slice_stack: Vec<Option<u32>>,
    range_args: Option<(FloatValue<'ctx>, FloatValue<'ctx>, FloatValue<'ctx>)>,
    cleanup_runtime_on_return: bool,
    exc_table: Vec<ExceptionEntry>,
    exc_landing_pads: HashMap<usize, BasicBlock<'ctx>>,
    exc_handler_info: HashMap<usize, (usize, bool)>,
}

impl<'ctx> CompilerState<'ctx> {
    /// The key a bare name refers to inside `module`.
    ///
    /// A definition in the module itself wins over an import of the same name,
    /// matching the common case where a `def` follows the import and rebinds it.
    /// pyib resolves names without tracking statement order, so the reverse
    /// ordering -- importing over an earlier local definition -- is not modelled.
    fn resolve_symbol(&self, module: &str, name: &str) -> String {
        let key = qualify(module, name);
        if self.function_names.contains(&key)
            || self.classes.contains_key(&key)
            || self.module_globals.contains_key(&key)
        {
            return key;
        }
        self.aliases.get(&key).cloned().unwrap_or(key)
    }

    fn uses_objects(&self) -> bool {
        !self.classes.is_empty()
    }

    /// Class names from `class` up through its bases, depth-first and
    /// left-to-right -- the order Python resolves attributes in for the simple
    /// hierarchies pyib supports. Cycles and repeats are skipped, so a diamond
    /// visits each class once.
    fn mro(&self, class: &str) -> Vec<String> {
        let mut order = Vec::new();
        let mut pending = vec![class.to_owned()];
        while let Some(name) = pending.pop() {
            if order.contains(&name) {
                continue;
            }
            let Some(info) = self.classes.get(&name) else {
                continue;
            };
            order.push(name);
            for base in info.bases.iter().rev() {
                pending.push(base.clone());
            }
        }
        order
    }

    /// The qualname implementing `member` for `class`, searching its MRO.
    /// `properties` selects `@property` members instead of plain methods.
    fn resolve_member(&self, class: &str, member: &str, properties: bool) -> Option<String> {
        self.mro(class).into_iter().find_map(|name| {
            let info = self.classes.get(&name)?;
            let table = if properties {
                &info.properties
            } else {
                &info.methods
            };
            table.get(member).cloned()
        })
    }

    /// Every (class id, implementation) pair for `member`, one per class that
    /// resolves it. This is what a call site dispatches over, so a subclass
    /// inheriting a method still finds it.
    fn member_implementations(&self, member: &str, properties: bool) -> Vec<(u64, String)> {
        let mut found: Vec<(u64, String)> = self
            .classes
            .iter()
            .filter_map(|(class_name, info)| {
                self.resolve_member(class_name, member, properties)
                    .map(|qualname| (info.index, qualname))
            })
            .collect();
        found.sort_by_key(|(index, _)| *index);
        found
    }

    /// Whether any class resolves `member` as a `@property`.
    fn is_property_name(&self, member: &str) -> bool {
        self.classes
            .keys()
            .any(|class_name| self.resolve_member(class_name, member, true).is_some())
    }

    /// Whether any class resolves `member` as a plain method.
    fn is_method_name(&self, member: &str) -> bool {
        self.classes
            .keys()
            .any(|class_name| self.resolve_member(class_name, member, false).is_some())
    }

    /// Whether `member` is bound by some class body in a way pyib cannot model,
    /// and is not resolvable as a method or property anywhere.
    fn unsupported_member(&self, member: &str) -> Option<String> {
        if self.is_method_name(member) || self.is_property_name(member) {
            return None;
        }
        self.classes
            .iter()
            .find(|(_, info)| info.unsupported.contains(member))
            .map(|(class_name, _)| class_name.clone())
    }
}

#[derive(Copy, Clone)]
struct RuntimeValue<'ctx> {
    value: FloatValue<'ctx>,
    tag: IntValue<'ctx>,
}

#[derive(Copy, Clone)]
struct StackValueInfo<'ctx> {
    runtime: RuntimeValue<'ctx>,
    known_string_id: Option<usize>,
    known_tag: Option<u64>,
}

#[derive(Copy, Clone)]
struct IteratorSlots<'ctx> {
    current_ptr: PointerValue<'ctx>,
    end_ptr: PointerValue<'ctx>,
    step_ptr: PointerValue<'ctx>,
}

#[derive(Copy, Clone)]
struct SliceSlots<'ctx> {
    start_val: PointerValue<'ctx>,
    start_tag: PointerValue<'ctx>,
    end_val: PointerValue<'ctx>,
    end_tag: PointerValue<'ctx>,
    step_val: PointerValue<'ctx>,
    step_tag: PointerValue<'ctx>,
    start_none: PointerValue<'ctx>,
    end_none: PointerValue<'ctx>,
    step_none: PointerValue<'ctx>,
}

#[derive(Clone, Debug, Default)]
struct SpecializationInfo {
    number_locals: HashSet<String>,
    range_for_iters: HashSet<usize>,
}

#[derive(Clone, Debug)]
enum CallTarget {
    Print,
    Range,
    Len,
    Sum,
    Min,
    Max,
    Abs,
    Int,
    Float,
    Str,
    Exit,
    Format,
    List,
    Tuple,
    Reversed,
    ListMethod(String),
    StringMethod(String),
    /// Calling a class name constructs an instance.
    Class(String),
    /// `obj.m(...)` on an instance; resolved to a concrete function by the
    /// receiver's class id at runtime.
    Method(String),
    /// The `LOAD_BUILD_CLASS` call itself, which is discarded.
    BuildClass,
    /// An imported module named in `mymod.thing`; the following `LOAD_ATTR`
    /// resolves the qualified symbol.
    ModuleRef(String),
    /// A natively provided function, keyed `module.member` (`os.path.join`).
    Builtin(String),
    DictMethod(String),
    UserFunction(String),
}
