use super::*;

pub(crate) const STACK_DEPTH: u32 = 1024;
/// A Python `float`. The payload is the double itself.
pub(crate) const TAG_FLOAT: u64 = 0;
pub(crate) const TAG_BOOL: u64 = 1;
pub(crate) const TAG_RANGE: u64 = 2;
pub(crate) const TAG_SLICE: u64 = 3;
pub(crate) const TAG_STRING: u64 = 4;
pub(crate) const TAG_LIST: u64 = 5;
pub(crate) const TAG_DICT: u64 = 6;
pub(crate) const TAG_TUPLE: u64 = 7;
pub(crate) const TAG_EXCEPTION: u64 = 8;
pub(crate) const TAG_EXC_CLASS: u64 = 9;
/// `None`. Carries a payload of 0.0, but the tag keeps it distinct from the
/// number 0 so it prints as `None`, tests falsy, and only compares equal to
/// itself.
pub(crate) const TAG_NONE: u64 = 10;
/// A class instance. Payload is an object id indexing `pyib_object_class` (the
/// instance's class) and `pyib_object_attrs` (the id of its attribute storage,
/// a row in `pyib_slot_values` / `pyib_slot_tags`).
pub(crate) const TAG_OBJECT: u64 = 11;
/// `pathlib.Path`. The payload is a string id, like TAG_STRING; the tag is what
/// makes `Path("/a") == "/a"` false and prints it as a path.
pub(crate) const TAG_PATH: u64 = 12;
/// A class held as a value. The payload is the class id `ClassInfo.index`
/// already assigns, which is the same id an instance stores, so calling one
/// dispatches to `__init__` exactly the way a method call dispatches on its
/// receiver. Classes are still resolved at compile time everywhere they are
/// named directly; this tag exists for the case where the class travels --
/// returned from a function, stored in a variable, and only then called.
pub(crate) const TAG_CLASS: u64 = 13;
/// An open file. The payload is the string id of its *contents*, read in full
/// by `Path.open()`, so `.read()` is a retag and `.close()` has nothing to do.
/// That makes a file a snapshot rather than a stream: incremental reads and
/// writing are not modelled, and a file changed between open and read is not
/// observed. It covers `with p.open() as f: f.read()`, which is the shape
/// config-reading code uses.
pub(crate) const TAG_FILE: u64 = 14;
/// A suspended generator. The payload is an id indexing the `pyib_gen_*`
/// tables: which generator function it belongs to, where in that function to
/// resume, and the heap frame holding its locals, operand stack, and loop
/// iterators.
pub(crate) const TAG_GENERATOR: u64 = 15;
/// `argparse.ArgumentParser`. The payload is an integer id indexing a
/// compile-time registry of argument definitions. The tag lets method calls
/// (`add_argument`, `parse_args`) dispatch to the argparse emitters rather
/// than falling through to a generic error.
pub(crate) const TAG_ARGPARSER: u64 = 16;
/// An attribute slot that has not been assigned yet.
///
/// Instance attributes get their slots laid out at compile time, so every slot
/// exists from construction (`pyib_slots_new`) before any `__init__` runs. That
/// means a slot existing does not imply the attribute has a value, which is what
/// this tag records: reading a slot still carrying it is the miss that was a
/// failed dict probe back when attributes lived in a dict. It never reaches the
/// printer or `pyib_deep_equal`, because the read traps first.
pub(crate) const TAG_UNSET: u64 = 17;
/// A Python `int`.
///
/// The payload is still a `double`, exactly as `TAG_FLOAT`'s is -- what the
/// split buys is not a different *storage* but a different *type*. With one
/// number tag, `42` and `42.0` were the same value and the printer could not
/// tell them apart, `/` could not answer a float where `//` answered an int,
/// and the 2^53 range check had to guess from a compile-time-only inference
/// whether the arithmetic in front of it was integral. All three are decided by
/// this tag now.
///
/// Sharing the payload representation is what keeps it cheap. A number is a
/// double whichever tag it wears, so mixed arithmetic needs no conversion, a
/// comparison is one `ucomisd`, and nothing has to be packed or unpacked to
/// move a value around. It also fixes the range at the double's: integers are
/// exact to 2^53 and `emit_integer_range_check` traps past it.
pub(crate) const TAG_INT: u64 = 18;

/// The NaN-box layout (DESIGN.md, *Values*).
///
/// `0xFFF8...` is a quiet NaN with the sign bit set, which no arithmetic pyib
/// performs produces on its own -- `canonical_number_bits` moves the one case
/// that could out of the way. It claims the top 13 bits, leaving 5 of tag and
/// 46 of payload: 32 tags against the 18 that exist, and 46 bits against the 32
/// an id ever needs.
pub(crate) const NAN_BOX_SIGNATURE: u64 = 0xFFF8_0000_0000_0000;
pub(crate) const NAN_BOX_TAG_SHIFT: u64 = 46;
pub(crate) const NAN_BOX_TAG_MASK: u64 = 0x1F;
pub(crate) const NAN_BOX_PAYLOAD_MASK: u64 = (1 << NAN_BOX_TAG_SHIFT) - 1;
/// Where a colliding NaN goes: quiet, sign bit clear, so it cannot be mistaken
/// for a tagged value and still prints as `nan`.
pub(crate) const CANONICAL_NAN: u64 = 0x7FF8_0000_0000_0000;
/// A compile-time description of one argument registered via
/// `parser.add_argument(...)`. The name is interned; the flag byte is `b'f'`
/// for flags (names starting with `-`) and `b'p'` for positional arguments.
#[derive(Clone, Debug)]
pub(crate) struct ArgparserDef {
    pub(crate) name_id: usize,
    pub(crate) kind: u8,
}

/// Frame slots reserved per `FOR_ITER` in a generator body, for the iterator's
/// current/end/step. A loop spanning a `yield` has to find its place again on
/// resume, so these cannot be allocas either.
pub(crate) const GEN_ITER_SLOTS: usize = 3;
pub(crate) const INITIAL_GEN_TABLE_CAPACITY: u64 = 64;

/// The parts of a generator's frame the emitters need while lowering its body.
#[derive(Clone)]
pub(crate) struct GeneratorFrameSlots<'ctx> {
    pub(crate) values: PointerValue<'ctx>,
    /// Where to record the resume index before returning from a `yield`.
    pub(crate) state_ptr: PointerValue<'ctx>,
    pub(crate) iter_base: usize,
    pub(crate) iter_index: HashMap<usize, usize>,
}

/// What a generator unit needs to build and re-enter its frame.
///
/// The frame is two heap buffers rather than allocas, because it has to
/// survive between calls. Laying it out here rather than at each use keeps the
/// offsets in one place:
///
/// ```text
/// values (f64):  [locals][iterator current/end/step, 3 per FOR_ITER][operand stack]
/// tags   (i32):  [locals]                                           [operand stack]
/// ```
#[derive(Clone, Debug)]
pub(crate) struct GeneratorInfo {
    /// Dense index used as the runtime `kind`, so a step call can dispatch to
    /// the right function.
    pub(crate) index: u64,
    pub(crate) local_count: usize,
    pub(crate) iter_count: usize,
    pub(crate) stack_size: usize,
    /// Bytecode offsets that a resume can land on, in the order the entry
    /// switch numbers them. Index 0 is the body start; the rest follow each
    /// `YIELD_VALUE`.
    pub(crate) resume_offsets: Vec<usize>,
    /// `YIELD_VALUE` offset -> the resume index to record before returning.
    pub(crate) yield_resume: HashMap<usize, usize>,
    /// `FOR_ITER` offset -> which set of iterator slots in the frame it uses.
    pub(crate) iter_index: HashMap<usize, usize>,
}

impl GeneratorInfo {
    /// Where the iterator slots start in the values buffer.
    pub(crate) fn iter_base(&self) -> usize {
        self.local_count
    }

    /// Where the operand stack starts in the values buffer.
    pub(crate) fn stack_base(&self) -> usize {
        self.local_count + self.iter_count * GEN_ITER_SLOTS
    }

    pub(crate) fn value_slots(&self) -> usize {
        self.stack_base() + self.stack_size
    }

    pub(crate) fn tag_slots(&self) -> usize {
        self.local_count + self.stack_size
    }
}
/// Unit name of the compiled script's own module body.
pub(crate) const MAIN_MODULE_BODY: &str = "__main__:<module>";
pub(crate) const INITIAL_OBJECT_TABLE_CAPACITY: u64 = 256;

/// The low bits of an id that name its table row, with the generation above
/// them masked off.
///
/// Must agree with `PYIB_ID_INDEX_MASK_LEGACY` in `runtime/pyib_rt.h`; the
/// `id_layout_matches_the_runtime_header` test in `src/runtime_api.rs` asserts
/// it, so a widened index on either side fails `cargo test` rather than
/// silently indexing a table by half an id.
pub(crate) const ID_INDEX_MASK: u64 = (1 << 24) - 1;

/// A class found in the bytecode. Classes are resolved entirely at compile time:
/// `LOAD_BUILD_CLASS` is not executed, its body is scanned instead.
#[derive(Clone, Debug, Default)]
pub(crate) struct ClassInfo {
    /// Runtime class id, stored per instance so method calls can dispatch.
    pub(crate) index: u64,
    /// Method name -> the qualname of the code unit implementing it. Own
    /// methods only; inherited ones are found by walking `bases`.
    pub(crate) methods: HashMap<String, String>,
    /// `@property` methods, keyed the same way. Read as attributes rather than
    /// called, so they are tracked separately from `methods`.
    pub(crate) properties: HashMap<String, String>,
    /// Base class names, in declaration order.
    pub(crate) bases: Vec<String>,
    /// Names the class body binds that are not plain methods: decorated
    /// definitions (`@property`, `@staticmethod`) and class-level variables.
    /// Accessing one must be a compile error -- treating it as an instance
    /// attribute would miss the slot table and read garbage.
    pub(crate) unsupported: HashSet<String>,
    /// This class's instance attributes, in slot order. Sorted, so the layout is
    /// stable across runs. See `assign_attribute_slots`.
    pub(crate) attr_slots: Vec<String>,
}

impl ClassInfo {
    /// Which slot holds `name` on an instance of this class, if it has one.
    pub(crate) fn attr_slot(&self, name: &str) -> Option<usize> {
        self.attr_slots.iter().position(|slot| slot == name)
    }
}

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
    /// Whether this unit's module is a package (it came from an `__init__.py`).
    /// A relative import counts the first dot as "the package I am in", which
    /// is the module itself for a package and its parent for a submodule.
    pub is_package: bool,
    /// `co_name`: the bare name, without the enclosing class or function.
    /// Carried through from the bridge but not read yet -- every lookup so far
    /// keys off the qualname in `name`.
    #[allow(dead_code)]
    pub simple_name: String,
    pub arg_count: usize,
    /// The `*args` parameter's name, when the function has one. It is not among
    /// the first `arg_count` varnames, so it needs naming separately; the call
    /// site packs whatever positional arguments are left over into a tuple and
    /// passes it as one extra parameter pair.
    pub vararg_name: Option<String>,
    /// Whether this unit is a generator. Calling it builds a generator instead
    /// of running the body.
    pub is_generator: bool,
    /// `co_stacksize`: how deep this unit's operand stack can get. Every unit
    /// uses it to size its operand stack.
    pub stack_size: usize,
    pub varnames: Vec<String>,
    pub instructions: Vec<PyInstruction>,
    pub exception_table: Vec<ExceptionEntry>,
}

pub(crate) struct CompilerState<'ctx> {
    pub(crate) context: &'ctx Context,
    pub(crate) module: Module<'ctx>,
    pub(crate) builder: Builder<'ctx>,
    pub(crate) f64_type: FloatType<'ctx>,
    pub(crate) i32_type: IntType<'ctx>,
    pub(crate) stack_type: ArrayType<'ctx>,
    pub(crate) tag_stack_type: ArrayType<'ctx>,
    /// `{ double, i32 }` -- the payload/tag pair every user function returns.
    /// Returning the tag rather than inferring it statically is what lets a
    /// function return different types on different paths.
    pub(crate) tagged_type: StructType<'ctx>,
    pub(crate) ptr_type: PointerType<'ctx>,
    pub(crate) list_value_ptrs_ptr: PointerValue<'ctx>,
    pub(crate) list_tag_ptrs_ptr: PointerValue<'ctx>,
    pub(crate) list_lengths_ptr: PointerValue<'ctx>,
    pub(crate) dict_key_values_ptr: PointerValue<'ctx>,
    pub(crate) dict_key_tags_ptr: PointerValue<'ctx>,
    pub(crate) dict_values_ptr: PointerValue<'ctx>,
    pub(crate) dict_value_tags_ptr: PointerValue<'ctx>,
    pub(crate) dict_lengths_ptr: PointerValue<'ctx>,
    /// An instance's attribute storage, indexed by the id in `pyib_object_attrs`
    /// and by a compile-time slot. On `CompilerState` only, not on `UnitState`:
    /// the two go through `objects.rs`, which has the whole state, and there is
    /// no reason to add a nineteenth duplicated field.
    pub(crate) slot_values_ptr: PointerValue<'ctx>,
    pub(crate) slot_tags_ptr: PointerValue<'ctx>,
    pub(crate) floor_fn: FunctionValue<'ctx>,
    pub(crate) printf_fn: FunctionValue<'ctx>,
    pub(crate) malloc_fn: FunctionValue<'ctx>,
    pub(crate) realloc_fn: FunctionValue<'ctx>,
    pub(crate) free_fn: FunctionValue<'ctx>,
    pub(crate) exit_fn: FunctionValue<'ctx>,
    pub(crate) snprintf_fn: FunctionValue<'ctx>,
    pub(crate) memcpy_fn: FunctionValue<'ctx>,
    pub(crate) memcmp_fn: FunctionValue<'ctx>,
    pub(crate) strlen_fn: FunctionValue<'ctx>,
    /// `mkdir(path, mode)` and `access(path, mode)`. Deliberately not `stat`:
    /// reading `struct stat` means depending on its layout, which is why
    /// `is_dir`/`is_file` are still absent while `exists` is not.
    pub(crate) mkdir_fn: FunctionValue<'ctx>,
    pub(crate) access_fn: FunctionValue<'ctx>,
    pub(crate) getuid_fn: FunctionValue<'ctx>,
    /// `getcwd(buf, size)`, behind `os.getcwd()` and `os.path.abspath`.
    pub(crate) getcwd_fn: FunctionValue<'ctx>,
    /// Whole-file reads. `Path.open()` slurps the file at open time and the
    /// resulting value *is* its contents, so these are the only stdio calls
    /// needed and no file handle outlives the call.
    pub(crate) fopen_fn: FunctionValue<'ctx>,
    pub(crate) fseek_fn: FunctionValue<'ctx>,
    pub(crate) ftell_fn: FunctionValue<'ctx>,
    pub(crate) fread_fn: FunctionValue<'ctx>,
    pub(crate) fclose_fn: FunctionValue<'ctx>,
    /// Generator tables, indexed by generator id. `kind` says which generator
    /// function the id belongs to, which is what lets a `for` loop over a
    /// generator whose origin is only known at runtime call the right one.
    pub(crate) gen_kind_ptr: PointerValue<'ctx>,
    pub(crate) gen_state_ptr: PointerValue<'ctx>,
    pub(crate) gen_sp_ptr: PointerValue<'ctx>,
    pub(crate) gen_values_ptr: PointerValue<'ctx>,
    pub(crate) gen_tags_ptr: PointerValue<'ctx>,
    pub(crate) next_gen_id_ptr: PointerValue<'ctx>,
    pub(crate) gen_table_capacity_ptr: PointerValue<'ctx>,
    /// Set by a generator step before returning: 1 when the generator is
    /// finished, so the value it returned is not an item. A global rather than
    /// a wider return type, matching how exceptions are signalled.
    pub(crate) gen_done_ptr: PointerValue<'ctx>,
    /// Generator units by name, with the frame layout each one needs.
    pub(crate) generators: HashMap<String, GeneratorInfo>,
    /// libc's `char **environ`.
    pub(crate) environ_ptr: PointerValue<'ctx>,
    /// Dict id backing `os.environ`.
    pub(crate) env_dict_ptr: PointerValue<'ctx>,
    /// Declarations for everything in `runtime/`, keyed by name. Call sites
    /// reach the linked C through this rather than through a field per
    /// function; the fields below survive only where a name is used often
    /// enough that the lookup would be noise.
    pub(crate) rt: RuntimeFns<'ctx>,
    /// `(lhs_id, rhs_id) -> i1`: content equality for two heap string ids.
    pub(crate) string_eq_fn: FunctionValue<'ctx>,
    /// `(lhs_id, rhs_id) -> i32`: three-way lexicographic ordering, negative /
    /// zero / positive as `lhs` sorts before / equal to / after `rhs`.
    pub(crate) string_cmp_fn: FunctionValue<'ctx>,
    /// Recursive runtime printer: `(value, tag, repr) -> void`. Containers can
    /// nest to arbitrary depth and the element tag is only known at runtime, so
    /// element rendering has to recurse at *runtime* rather than during emission.
    pub(crate) print_value_fn: FunctionValue<'ctx>,
    /// Recursive runtime equality: `(lhs, lhs_tag, rhs, rhs_tag) -> i1`. Like
    /// the printer, it has to recurse at *runtime*: `==` on two lists compares
    /// their elements, whose tags (and nesting depth) are only known then.
    pub(crate) deep_equal_fn: FunctionValue<'ctx>,
    pub(crate) string_ptrs_ptr: PointerValue<'ctx>,
    pub(crate) string_lengths_ptr: PointerValue<'ctx>,
    pub(crate) num_string_constants: usize,
    pub(crate) true_string_id: usize,
    pub(crate) false_string_id: usize,
    pub(crate) none_string_id: usize,
    /// Loads whose value is immediately called. See
    /// `collect_call_position_loads`.
    pub(crate) call_position_loads: HashSet<(String, usize)>,
    /// Modules pyib cannot build at all, so importing one traps at runtime
    /// rather than failing the compile. See `resolve_unavailable_modules`.
    pub(crate) unavailable_modules: HashSet<String>,
    /// Absolute module name per `IMPORT_NAME`, keyed by `(unit name, offset)`.
    /// See `collect_import_names`.
    pub(crate) import_names: HashMap<(String, usize), String>,
    /// Qualified symbol per `IMPORT_FROM`. See `collect_import_from_symbols`.
    pub(crate) import_from_symbols: HashMap<(String, usize), String>,
    pub(crate) functions: HashMap<String, FunctionValue<'ctx>>,
    pub(crate) function_names: HashSet<String>,
    /// Positional parameter names per function, in declaration order. Needed to
    /// bind keyword arguments, which arrive by name rather than by position.
    pub(crate) function_params: HashMap<String, Vec<String>>,
    /// Constant default values per function, aligned to the *last* parameters
    /// (Python fills defaults right to left). Collected from the `MAKE_FUNCTION`
    /// defaults tuple.
    /// The `*args` parameter name per function that has one. Its presence is
    /// what tells a call site to pack leftover positional arguments into a
    /// tuple instead of rejecting them.
    pub(crate) function_varargs: HashMap<String, String>,
    pub(crate) function_defaults: HashMap<String, Vec<JsonValue>>,
    /// Per-function return tag when *every* return agrees on one, `None` when
    /// they disagree. Only a hint now that the tag travels at runtime: it lets
    /// call sites keep compile-time dispatch where the type is unambiguous.
    pub(crate) function_return_tags: HashMap<String, Option<u64>>,
    pub(crate) string_ids: HashMap<String, usize>,
    pub(crate) string_values: Vec<String>,
    pub(crate) uses_list: bool,
    pub(crate) uses_dict: bool,
    /// Whether the program can produce a `Path`, so an attribute load with an
    /// unknown tag has to consider one.
    pub(crate) uses_paths: bool,
    /// Classes by name, with their runtime ids and method tables.
    pub(crate) classes: HashMap<String, ClassInfo>,
    /// Attribute name -> its slot-per-class lookup table, built on first use by
    /// `emit_attr_slot_table`. One constant `[class count x i32]` global per
    /// attribute name, so an access indexes it with the receiver's class id
    /// rather than searching for the name at run time.
    pub(crate) attr_slot_tables: HashMap<String, PointerValue<'ctx>>,
    /// Module-level variables, as `(value, tag)` global pointers. Shared by the
    /// module body and every function that reads them.
    pub(crate) module_globals: HashMap<String, (PointerValue<'ctx>, PointerValue<'ctx>)>,
    /// `from m import f` bindings: `importer:f` -> `m:f`.
    pub(crate) aliases: HashMap<String, String>,
    /// `import m` bindings: `importer:m` -> the module name `m`.
    pub(crate) module_refs: HashMap<String, String>,
    /// Every module compiled into this binary.
    pub(crate) known_modules: HashSet<String>,
    /// Class id per object id.
    pub(crate) object_class_ptr: PointerValue<'ctx>,
    /// Attribute storage id per object id -- a row in `pyib_slot_values`.
    pub(crate) object_attrs_ptr: PointerValue<'ctx>,
    pub(crate) next_object_id_ptr: PointerValue<'ctx>,
    pub(crate) object_table_capacity_ptr: PointerValue<'ctx>,
    pub(crate) uses_exceptions: bool,
    /// Class code of the exception in flight, or 0 when none is.
    pub(crate) exc_type_ptr: PointerValue<'ctx>,
    /// Instance id of the exception in flight. Read by the landing pad, which
    /// is what puts the *instance* (with its message and args) on the stack
    /// rather than a bare type code.
    pub(crate) exc_value_ptr: PointerValue<'ctx>,
    /// Class code of the exception currently being handled, for bare `raise`.
    pub(crate) exc_current_ptr: PointerValue<'ctx>,
    /// Instance id to go with `exc_current_ptr`.
    pub(crate) exc_current_value_ptr: PointerValue<'ctx>,
    /// Exception instances, in the same id-table shape lists and dicts use:
    /// class code, message string id, args tuple id, and `__cause__` instance
    /// id (`EXC_NO_CAUSE` when there is none).
    pub(crate) exc_codes_ptr: PointerValue<'ctx>,
    pub(crate) exc_messages_ptr: PointerValue<'ctx>,
    pub(crate) exc_args_ptr: PointerValue<'ctx>,
    pub(crate) exc_causes_ptr: PointerValue<'ctx>,
    pub(crate) next_exc_id_ptr: PointerValue<'ctx>,
    pub(crate) exc_table_capacity_ptr: PointerValue<'ctx>,
    /// `(code, message, args) -> id`: allocate an exception instance.
    pub(crate) new_exception_fn: FunctionValue<'ctx>,
    /// `(exc_code, cls_code) -> i1`: does a handler for `cls_code` catch it?
    /// Walks `exc_parents_ptr`, so it covers user-defined subclasses too.
    pub(crate) exc_matches_fn: FunctionValue<'ctx>,
    /// Constant `[i32]` of each exception class's parent code, indexed by code
    /// (0 = no parent). Custom classes are appended after the builtins.
    pub(crate) exc_parents_ptr: PointerValue<'ctx>,
    /// Every modelled exception class, indexed by code. See `ExceptionClasses`.
    pub(crate) exc_classes: ExceptionClasses,
    /// Whether the program uses `argparse.ArgumentParser`, so `LOAD_ATTR` on
    /// an unknown tag has to consider `add_argument` / `parse_args`.
    pub(crate) uses_argparse: bool,
    /// Whether every id this program can hold is reachable from a root the
    /// collector can enumerate, so a safepoint may be placed at all.
    ///
    /// Decided once, from the bytecode, rather than accumulated while emitting:
    /// a safepoint is placed before most of the program has been emitted, so a
    /// flag that only becomes true later would be read as false and the
    /// decision would depend on emission order. See `safepoint_blocks`.
    pub(crate) collector_safe: bool,
    /// Compile-time argument definitions per parser id, accumulated by
    /// `add_argument` calls and consumed by `parse_args`.
    pub(crate) argparse_defs: Vec<Vec<ArgparserDef>>,
    /// Next parser id to assign when `ArgumentParser(...)` is compiled.
    pub(crate) next_argparse_id: usize,
    /// Name resolution, shared with the IR pipeline. The tables above are still
    /// here because the emitter reads their *values*; this holds the key sets
    /// name resolution needs, and owns the resolution itself so the pipeline can
    /// run it without an LLVM context.
    pub(crate) symbols: crate::ir::Symbols,
}

pub(crate) enum LocalRepr<'ctx> {
    Number {
        value: PointerValue<'ctx>,
    },
    Tagged {
        value: PointerValue<'ctx>,
        tag: PointerValue<'ctx>,
    },
}

pub(crate) struct UnitState<'ctx> {
    pub(crate) stack_ptr: PointerValue<'ctx>,
    pub(crate) tag_stack_ptr: PointerValue<'ctx>,
    pub(crate) sp_ptr: PointerValue<'ctx>,
    pub(crate) stack_type: ArrayType<'ctx>,
    pub(crate) tag_stack_type: ArrayType<'ctx>,
    pub(crate) local_reprs: HashMap<String, LocalRepr<'ctx>>,
    pub(crate) list_value_ptrs_ptr: PointerValue<'ctx>,
    pub(crate) list_tag_ptrs_ptr: PointerValue<'ctx>,
    pub(crate) list_lengths_ptr: PointerValue<'ctx>,
    pub(crate) dict_key_values_ptr: PointerValue<'ctx>,
    pub(crate) dict_key_tags_ptr: PointerValue<'ctx>,
    pub(crate) dict_values_ptr: PointerValue<'ctx>,
    pub(crate) dict_value_tags_ptr: PointerValue<'ctx>,
    pub(crate) dict_lengths_ptr: PointerValue<'ctx>,
    pub(crate) object_class_ptr: PointerValue<'ctx>,
    pub(crate) object_attrs_ptr: PointerValue<'ctx>,
    pub(crate) next_object_id_ptr: PointerValue<'ctx>,
    pub(crate) object_table_capacity_ptr: PointerValue<'ctx>,
    pub(crate) known_string_locals: HashMap<String, usize>,
    pub(crate) known_tag_locals: HashMap<String, u64>,
    pub(crate) known_argparser_id_locals: HashMap<String, Option<usize>>,
    pub(crate) call_targets: Vec<CallTarget>,
    /// The module this unit belongs to. Bare names in the bytecode resolve
    /// against it, since every symbol is keyed `module:name`.
    pub(crate) module: String,
    /// This unit's qualified name, matching `CodeUnit::name`. Used to look up
    /// per-instruction facts the analysis passes worked out ahead of lowering,
    /// which offsets alone cannot key -- offsets restart in every code object.
    pub(crate) unit_name: String,
    /// Whether this unit is a module body. A module body always runs, so a
    /// failure inside one cannot be deferred to a runtime trap the way a
    /// function's can.
    pub(crate) is_module_body: bool,
    /// Present while lowering a generator body: its heap frame, and where the
    /// loop iterators live inside it.
    pub(crate) gen_frame: Option<GeneratorFrameSlots<'ctx>>,
    /// Names set by `KW_NAMES`, naming the trailing arguments of the next
    /// `CALL`. Taken (and cleared) when that `CALL` is lowered.
    pub(crate) pending_kw_names: Option<Vec<String>>,
    pub(crate) blocks: Vec<BasicBlock<'ctx>>,
    pub(crate) offset_to_block: HashMap<usize, BasicBlock<'ctx>>,
    /// Where an iterator is set up -> where it is stepped. See
    /// `collect_iter_successors`.
    pub(crate) iter_successors: HashMap<usize, usize>,
    /// Iterator position, keyed by the stepping offset (`FOR_ITER` or `SEND`).
    pub(crate) iterators: HashMap<usize, IteratorSlots<'ctx>>,
    pub(crate) known_string_stack: Vec<Option<usize>>,
    pub(crate) known_tag_stack: Vec<Option<u64>>,
    pub(crate) known_argparser_id_stack: Vec<Option<usize>>,
    pub(crate) range_for_iters: HashSet<usize>,
    /// See `SpecializationInfo::integer_ops`.
    pub(crate) integer_ops: HashSet<usize>,
    pub(crate) slice_slots: HashMap<u32, SliceSlots<'ctx>>,
    pub(crate) next_slice_id: u32,
    pub(crate) none_stack: Vec<bool>,
    pub(crate) known_slice_stack: Vec<Option<u32>>,
    pub(crate) range_args: Option<(FloatValue<'ctx>, FloatValue<'ctx>, FloatValue<'ctx>)>,
    pub(crate) cleanup_runtime_on_return: bool,
    pub(crate) exc_table: Vec<ExceptionEntry>,
    pub(crate) exc_landing_pads: HashMap<usize, BasicBlock<'ctx>>,
    pub(crate) exc_handler_info: HashMap<usize, (usize, bool)>,
}

impl<'ctx> CompilerState<'ctx> {
    /// The key a bare name refers to inside `module`.
    ///
    /// One implementation, in `ir::Symbols`, because the IR pipeline resolves
    /// the same names and cannot see a `CompilerState`.
    pub(crate) fn resolve_symbol(&self, module: &str, name: &str) -> String {
        self.symbols.resolve(module, name)
    }

    /// `resolve_symbol` for a key that is already qualified.
    pub(crate) fn resolve_symbol_key(&self, start: &str) -> String {
        self.symbols.resolve_key(start)
    }

    pub(crate) fn uses_objects(&self) -> bool {
        !self.classes.is_empty()
    }

    /// Class names from `class` up through its bases, depth-first and
    /// left-to-right -- the order Python resolves attributes in for the simple
    /// hierarchies pyib supports. Cycles and repeats are skipped, so a diamond
    /// visits each class once.
    pub(crate) fn mro(&self, class: &str) -> Vec<String> {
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
    pub(crate) fn resolve_member(&self, class: &str, member: &str, properties: bool) -> Option<String> {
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
    pub(crate) fn member_implementations(&self, member: &str, properties: bool) -> Vec<(u64, String)> {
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
    pub(crate) fn is_property_name(&self, member: &str) -> bool {
        self.classes
            .keys()
            .any(|class_name| self.resolve_member(class_name, member, true).is_some())
    }

    /// Whether any class resolves `member` as a plain method.
    pub(crate) fn is_method_name(&self, member: &str) -> bool {
        self.classes
            .keys()
            .any(|class_name| self.resolve_member(class_name, member, false).is_some())
    }

    /// Whether `member` is bound by some class body in a way pyib cannot model,
    /// and is not resolvable as a method or property anywhere.
    pub(crate) fn unsupported_member(&self, member: &str) -> Option<String> {
        if self.is_method_name(member) || self.is_property_name(member) {
            return None;
        }
        self.classes
            .iter()
            .find(|(_, info)| info.unsupported.contains(member))
            .map(|(class_name, _)| class_name.clone())
    }
}

/// One Python value, as codegen carries it.
///
/// The fields are private on purpose: this is the seam the NaN-boxed
/// representation goes in behind (DESIGN.md, *Stage 4*). Today it is the pair it
/// always was — an `f64` payload and a tag beside it — and tomorrow it is one
/// `i64` with the tag in the exponent bits. Nothing outside this file may take
/// it apart, so "how is a value represented" has exactly one answer and one
/// place to change it.
#[derive(Copy, Clone)]
pub(crate) struct RuntimeValue<'ctx> {
    value: FloatValue<'ctx>,
    tag: IntValue<'ctx>,
}

impl<'ctx> RuntimeValue<'ctx> {
    // `boxed`/`from_boxed` have no caller yet: the flip they are for has to
    // land whole (see DESIGN.md, *Stage 4*, step 2), and half of it measured
    // worse than none of it.
    pub(crate) fn new(value: FloatValue<'ctx>, tag: IntValue<'ctx>) -> Self {
        Self { value, tag }
    }

    /// The payload: a number, or the id of whatever the tag says this is.
    pub(crate) fn payload(&self) -> FloatValue<'ctx> {
        self.value
    }

    pub(crate) fn tag(&self) -> IntValue<'ctx> {
        self.tag
    }

    /// The NaN-boxed form: one `i64` carrying both halves.
    ///
    /// ```text
    /// double:  any bit pattern that is not the signature below
    /// tagged:  0xFFF8_0000_0000_0000 | (tag << 46) | payload46
    /// ```
    ///
    /// A number *is* its double, bit for bit, which is what keeps float
    /// arithmetic free. Everything else is an id, and every id pyib mints is an
    /// `i32`, so 46 bits is room to spare.
    ///
    /// Where the tag is a constant -- which is most places, because
    /// `tag_const` is how a tag is usually written -- this folds to no
    /// instructions at all in the number case and to a single `or` otherwise.
    #[allow(dead_code)]
    pub(crate) fn boxed(&self, state: &CompilerState<'ctx>) -> Result<IntValue<'ctx>, String> {
        let i64_type = state.context.i64_type();
        if let Some(tag) = self.tag.get_zero_extended_constant() {
            if tag == TAG_FLOAT {
                return canonical_number_bits(state, self.value);
            }
            let id = state
                .builder
                .build_float_to_unsigned_int(self.value, i64_type, "box_id")
                .map_err(builder_error)?;
            let header = i64_type.const_int(NAN_BOX_SIGNATURE | (tag << NAN_BOX_TAG_SHIFT), false);
            return state.builder.build_or(header, id, "box_tagged").map_err(builder_error);
        }

        // An unsettled tag: both arms, then a select. Branchless on purpose --
        // this sits on every push of a value whose tag only the runtime knows,
        // and a branch there would be a pipeline bubble per stack slot.
        let number = canonical_number_bits(state, self.value)?;
        let id = state
            .builder
            .build_float_to_unsigned_int(self.value, i64_type, "box_id")
            .map_err(builder_error)?;
        let tag_bits = state
            .builder
            .build_int_z_extend(self.tag, i64_type, "box_tag")
            .map_err(builder_error)?;
        let shifted = state
            .builder
            .build_left_shift(
                tag_bits,
                i64_type.const_int(NAN_BOX_TAG_SHIFT, false),
                "box_tag_shifted",
            )
            .map_err(builder_error)?;
        let header = state
            .builder
            .build_or(
                i64_type.const_int(NAN_BOX_SIGNATURE, false),
                shifted,
                "box_header",
            )
            .map_err(builder_error)?;
        let tagged = state.builder.build_or(header, id, "box_tagged").map_err(builder_error)?;
        let is_number = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                self.tag,
                state.i32_type.const_int(TAG_FLOAT, false),
                "box_is_number",
            )
            .map_err(builder_error)?;
        Ok(state
            .builder
            .build_select(is_number, number, tagged, "box_select")
            .map_err(builder_error)?
            .into_int_value())
    }

    /// The inverse where the tag is already proved: no select, no compare.
    ///
    /// Worth having rather than leaving to LLVM, because LLVM cannot know it.
    /// `fib` returns a number on every path and `function_return_tags` says so,
    /// but the callee's boxed `i64` is opaque at the call site, so the general
    /// unbox keeps a compare and two selects in the hot loop -- measured, that
    /// is the whole of the 15% a boxed ABI costs a recursive call. With the tag
    /// supplied this is a bitcast, which is free.
    #[allow(dead_code)]
    pub(crate) fn from_boxed_tagged(
        state: &CompilerState<'ctx>,
        bits: IntValue<'ctx>,
        tag: u64,
    ) -> Result<Self, String> {
        let value = if tag == TAG_FLOAT {
            state
                .builder
                .build_bit_cast(bits, state.f64_type, "unbox_known_double")
                .map_err(builder_error)?
                .into_float_value()
        } else {
            let i64_type = state.context.i64_type();
            let id_bits = state
                .builder
                .build_and(
                    bits,
                    i64_type.const_int(NAN_BOX_PAYLOAD_MASK, false),
                    "unbox_known_id_bits",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_unsigned_int_to_float(id_bits, state.f64_type, "unbox_known_id")
                .map_err(builder_error)?
        };
        Ok(Self::new(value, state.i32_type.const_int(tag, false)))
    }

    /// The inverse: recover the pair from the boxed form.
    ///
    /// Branchless for the same reason `boxed` is. Whether the bits are a number
    /// is one masked compare, and both halves are computed either way -- a
    /// `uitofp` and a bitcast are each a single instruction, and neither can
    /// fault on the other's bit pattern.
    #[allow(dead_code)]
    pub(crate) fn from_boxed(
        state: &CompilerState<'ctx>,
        bits: IntValue<'ctx>,
    ) -> Result<Self, String> {
        let i64_type = state.context.i64_type();
        let masked = state
            .builder
            .build_and(
                bits,
                i64_type.const_int(NAN_BOX_SIGNATURE, false),
                "unbox_masked",
            )
            .map_err(builder_error)?;
        let is_tagged = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                masked,
                i64_type.const_int(NAN_BOX_SIGNATURE, false),
                "unbox_is_tagged",
            )
            .map_err(builder_error)?;

        let as_double = state
            .builder
            .build_bit_cast(bits, state.f64_type, "unbox_double")
            .map_err(builder_error)?
            .into_float_value();
        let id_bits = state
            .builder
            .build_and(bits, i64_type.const_int(NAN_BOX_PAYLOAD_MASK, false), "unbox_id_bits")
            .map_err(builder_error)?;
        let as_id = state
            .builder
            .build_unsigned_int_to_float(id_bits, state.f64_type, "unbox_id")
            .map_err(builder_error)?;
        let value = state
            .builder
            .build_select(is_tagged, as_id, as_double, "unbox_value")
            .map_err(builder_error)?
            .into_float_value();

        let tag_bits = state
            .builder
            .build_right_shift(
                bits,
                i64_type.const_int(NAN_BOX_TAG_SHIFT, false),
                false,
                "unbox_tag_shifted",
            )
            .map_err(builder_error)?;
        let tag_masked = state
            .builder
            .build_and(tag_bits, i64_type.const_int(NAN_BOX_TAG_MASK, false), "unbox_tag_bits")
            .map_err(builder_error)?;
        let tag_narrow = state
            .builder
            .build_int_truncate(tag_masked, state.i32_type, "unbox_tag")
            .map_err(builder_error)?;
        let tag = state
            .builder
            .build_select(
                is_tagged,
                tag_narrow,
                state.i32_type.const_int(TAG_FLOAT, false),
                "unbox_tag_select",
            )
            .map_err(builder_error)?
            .into_int_value();
        Ok(Self::new(value, tag))
    }
}

/// A double's bits, with a NaN that would collide with the box signature moved
/// out of the way.
///
/// pyib can reach a NaN -- `1e308 * 10` is `inf` and `inf - inf` is `nan` -- and
/// a quiet NaN with the sign bit set has exactly the signature a tagged value
/// uses. Left alone it would come back out of the box as a string id or worse,
/// which is the quiet wrong answer this project refuses. One compare and a
/// select per boxed number buys the whole representation its soundness.
#[allow(dead_code)]
fn canonical_number_bits<'ctx>(
    state: &CompilerState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let i64_type = state.context.i64_type();
    let bits = state
        .builder
        .build_bit_cast(value, i64_type, "box_number_bits")
        .map_err(builder_error)?
        .into_int_value();
    let masked = state
        .builder
        .build_and(bits, i64_type.const_int(NAN_BOX_SIGNATURE, false), "box_nan_masked")
        .map_err(builder_error)?;
    let collides = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            masked,
            i64_type.const_int(NAN_BOX_SIGNATURE, false),
            "box_nan_collides",
        )
        .map_err(builder_error)?;
    Ok(state
        .builder
        .build_select(
            collides,
            i64_type.const_int(CANONICAL_NAN, false),
            bits,
            "box_number",
        )
        .map_err(builder_error)?
        .into_int_value())
}

#[derive(Copy, Clone)]
pub(crate) struct StackValueInfo<'ctx> {
    pub(crate) runtime: RuntimeValue<'ctx>,
    pub(crate) known_string_id: Option<usize>,
    pub(crate) known_tag: Option<u64>,
    pub(crate) known_argparser_id: Option<usize>,
}

#[derive(Copy, Clone)]
pub(crate) struct IteratorSlots<'ctx> {
    pub(crate) current_ptr: PointerValue<'ctx>,
    pub(crate) end_ptr: PointerValue<'ctx>,
    pub(crate) step_ptr: PointerValue<'ctx>,
}

#[derive(Copy, Clone)]
pub(crate) struct SliceSlots<'ctx> {
    pub(crate) start_val: PointerValue<'ctx>,
    pub(crate) start_tag: PointerValue<'ctx>,
    pub(crate) end_val: PointerValue<'ctx>,
    pub(crate) end_tag: PointerValue<'ctx>,
    pub(crate) step_val: PointerValue<'ctx>,
    pub(crate) step_tag: PointerValue<'ctx>,
    pub(crate) start_none: PointerValue<'ctx>,
    pub(crate) end_none: PointerValue<'ctx>,
    pub(crate) step_none: PointerValue<'ctx>,
}

#[derive(Clone, Debug, Default)]
pub(crate) struct SpecializationInfo {
    pub(crate) number_locals: HashSet<String>,
    /// Every user-function call this unit makes, with the argument types the
    /// abstract interpretation saw. Read only by `infer_parameter_types`, which
    /// is what turns them into the callee's parameter types.
    pub(crate) call_arguments: Vec<(String, Vec<crate::compiler::specialize::AbstractType>)>,
    /// Names holding one provable tag everywhere in the unit, so the emitter
    /// can keep dispatching on it across merge points where its own linear
    /// tracking has to give up.
    pub(crate) stable_tag_locals: HashMap<String, u64>,
    pub(crate) range_for_iters: HashSet<usize>,
    /// Offsets of arithmetic whose operands are both provably Python ints and
    /// whose result can leave the exactly-representable range. Only these get
    /// the 2^53 check -- see `emit_integer_range_check`.
    pub(crate) integer_ops: HashSet<usize>,
}

#[derive(Clone, Debug)]
pub(crate) enum CallTarget {
    Print,
    Range,
    Len,
    Bool,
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
    /// `count` or `index` on a receiver whose type is not known at compile time
    /// -- a parameter, or a value read out of a container. Both `str` and
    /// `list` define these, so the choice is made on the receiver's tag at
    /// runtime rather than guessed here.
    SharedMethod(String),
    /// A filesystem method on a `Path`. Unlike `.name`/`.parent`, which are
    /// attribute reads, these are calls and can take keyword arguments.
    PathMethod(String),
    /// `.read()` or `.close()` on an open file.
    FileMethod(String),
    /// The `__exit__` call a `with` block makes on the way out. `BEFORE_WITH`
    /// leaves it, and the call site is a bare `CALL 3` with nothing to resolve
    /// -- so the marker is what tells that call what it is.
    ContextExit,
    /// Calling a class name constructs an instance.
    Class(String),
    /// `obj.m(...)` on an instance; resolved to a concrete function by the
    /// receiver's class id at runtime.
    Method(String),
    /// The callee is an ordinary value on the stack -- a variable holding a
    /// class, or an exception class -- with nothing resolved at compile time.
    /// The marker still has to be pushed: `call_targets` is a stack, so a call
    /// that pushes nothing pops the *enclosing* call's target instead. That is
    /// what made `print(C("x"))` hand the inner call print's target.
    Value,
    /// The `LOAD_BUILD_CLASS` call itself, which is discarded.
    BuildClass,
    /// `assert cond, msg`. `LOAD_ASSERTION_ERROR` leaves the class with no
    /// `PUSH_NULL`, and CPython passes the message in the self slot -- so the
    /// CALL that follows has an argument count of 0 and the message still on
    /// the stack. Only this marker distinguishes that shape from a call whose
    /// callee is the message itself. A message-less `assert` raises straight
    /// from the class, and `emit_raise_varargs` drops the unused marker.
    AssertionError,
    /// An imported module named in `mymod.thing`; the following `LOAD_ATTR`
    /// resolves the qualified symbol.
    ModuleRef(String),
    /// A natively provided function, keyed `module.member` (`os.path.join`).
    Builtin(String),
    DictMethod(String),
    UserFunction(String),
    /// A method on an `argparse.ArgumentParser` object.
    ArgparserMethod(String),
}

#[cfg(test)]
mod tests {
    /// The tags are written down twice -- here and as `PYIB_TAG_*` in
    /// `runtime/pyib_rt.h`, which `print.c` and `equal.c` switch on. Nothing in
    /// the type system connects the two, and a renumbering on one side would
    /// send values down the wrong arm of the runtime with no diagnostic at all,
    /// so the header is parsed and compared here.
    ///
    /// The C is the copy, so this asserts the header matches these constants
    /// rather than the other way round.
    #[test]
    fn tags_match_the_runtime_header() {
        let header = include_str!("../../runtime/pyib_rt.h");
        let defined: std::collections::HashMap<&str, u64> = header
            .lines()
            .filter_map(|line| line.strip_prefix("#define PYIB_TAG_"))
            .filter_map(|rest| {
                let (name, value) = rest.split_once(' ')?;
                Some((name, value.trim().parse().ok()?))
            })
            .collect();

        let expected = [
            ("FLOAT", super::TAG_FLOAT),
            ("INT", super::TAG_INT),
            ("BOOL", super::TAG_BOOL),
            ("RANGE", super::TAG_RANGE),
            ("SLICE", super::TAG_SLICE),
            ("STRING", super::TAG_STRING),
            ("LIST", super::TAG_LIST),
            ("DICT", super::TAG_DICT),
            ("TUPLE", super::TAG_TUPLE),
            ("EXCEPTION", super::TAG_EXCEPTION),
            ("EXC_CLASS", super::TAG_EXC_CLASS),
            ("NONE", super::TAG_NONE),
            ("OBJECT", super::TAG_OBJECT),
            ("PATH", super::TAG_PATH),
            ("CLASS", super::TAG_CLASS),
            ("FILE", super::TAG_FILE),
            ("GENERATOR", super::TAG_GENERATOR),
            ("ARGPARSER", super::TAG_ARGPARSER),
            ("UNSET", super::TAG_UNSET),
        ];

        for (name, value) in expected {
            assert_eq!(
                defined.get(name),
                Some(&value),
                "PYIB_TAG_{name} in runtime/pyib_rt.h disagrees with TAG_{name}"
            );
        }
        assert_eq!(
            defined.len(),
            expected.len(),
            "runtime/pyib_rt.h defines a tag this test does not check"
        );
    }

    /// The id layout, on both sides of the ABI.
    ///
    /// The emitter masks a generation off an id before indexing a table and the
    /// runtime masks the same bits in `pyib_id_index_gen`. A widened index on
    /// one side alone would index a table by part of an id -- in bounds, wrong
    /// row, no trap -- so the number is pinned here the way the tags are.
    ///
    /// The `_LEGACY` name is the pre-widening layout in runtime/pyib_rt.h, kept
    /// distinct from the new encoding in runtime/pyib_id.h until the conversion
    /// sites move over. This test tracks whichever layout the emitter still
    /// emits against.
    #[test]
    fn id_layout_matches_the_runtime_header() {
        let header = include_str!("../../runtime/pyib_rt.h");
        let bits: u32 = header
            .lines()
            .find_map(|line| line.strip_prefix("#define PYIB_ID_INDEX_BITS_LEGACY "))
            .and_then(|value| value.trim().parse().ok())
            .expect("runtime/pyib_rt.h defines PYIB_ID_INDEX_BITS_LEGACY");
        assert_eq!(
            super::ID_INDEX_MASK,
            (1u64 << bits) - 1,
            "ID_INDEX_MASK disagrees with PYIB_ID_INDEX_BITS_LEGACY in runtime/pyib_rt.h"
        );
        // Bit 31 has to stay clear, so that a packed id reads the same signed
        // or unsigned. The emitter converts with both, and the object table's
        // `attrs` column and the exception table's `messages` column store one
        // in an `int32_t`.
        let generation_bits: u32 = header
            .lines()
            .find_map(|line| line.strip_prefix("#define PYIB_ID_GENERATION_MASK INT32_C("))
            .and_then(|rest| rest.split(')').next())
            .and_then(|value| value.trim().parse::<u64>().ok())
            .map(|mask| mask.count_ones())
            .expect("runtime/pyib_rt.h defines PYIB_ID_GENERATION_MASK");
        assert!(
            bits + generation_bits <= 31,
            "an id needs {bits} index bits and {generation_bits} generation bits, \
             which does not leave bit 31 clear"
        );
    }
}
