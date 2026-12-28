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
/// Builtin types use reserved ids from `ir::builtin_types::BuiltinType`, beyond
/// the user-class table's range, and constructors preserve their result tags.
pub(crate) const TAG_CLASS: u64 = 13;
/// An open file being *read*. The payload is the string id of its contents,
/// read in full by `Path.open()`, so `.read()` is a retag and `.close()` has
/// nothing to do. That makes a read file a snapshot rather than a stream:
/// incremental reads are not modelled, and a file changed between open and read
/// is not observed. It covers `with p.open() as f: f.read()`, which is the
/// shape config-reading code uses.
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
/// A file open for *writing*: what `Path.open("w")` returns.
///
/// The payload indexes `runtime/files.c`'s table of live `FILE *` handles,
/// which is the one place pyib holds an OS resource open across statements.
/// Reading could avoid that by slurping the file and handing back its contents
/// -- see `TAG_FILE`, whose payload is a string id -- and writing cannot, since
/// the bytes have to go somewhere as they are produced.
///
/// A separate tag rather than a mode flag on `TAG_FILE` because the *payload*
/// means something different, and every reader of a file value has to know
/// which: `.read()` on a read file is a retag, and on a write file there is
/// nothing to retag to.
pub(crate) const TAG_WFILE: u64 = 19;
/// A `csv.writer` or `csv.DictWriter`. The payload indexes `runtime/csv.c`'s
/// writer table, which holds the file being written and, for a `DictWriter`,
/// the field order.
///
/// A table rather than making the payload the file id, because a `DictWriter`
/// is *two* things and a payload is one number. The tag is what routes
/// `.writerow()` to the csv emitters rather than to a user method.
pub(crate) const TAG_CSVWRITER: u64 = 20;
/// A function held as a value. The payload is a *compile-time* index over the
/// program's plain functions, which a `CallValue` dispatch switches on -- the
/// same shape `TAG_CLASS` uses for a class held as a value. Not a heap value:
/// the payload is a number, not a table row, so nothing ever releases it.
pub(crate) const TAG_FUNCTION: u64 = 21;
/// A `set`. The payload is an id into runtime/sets.c's slot tables -- laid out
/// like CPython's rather than like the dict's, because a set's only order is
/// the one its hashes produce and reproducing that is what makes `print({8, 1})`
/// agree with CPython.
pub(crate) const TAG_SET: u64 = 22;

/// A `numpy` array. The payload is an id into the table in runtime/arrays.c.
/// Unlike every other container, its elements are not pyib values -- they are a
/// dense buffer of one C type -- so nothing here walks them; what the collector
/// walks instead is the view-to-base link. See DESIGN.md, *Arrays*.
pub(crate) const TAG_ARRAY: u64 = 23;

/// A *closure*: a function value that carries the cells it captured.
///
/// The payload is a list id, and the list is `[function index, cell, cell,
/// ...]` -- the same compile-time index `TAG_FUNCTION` carries, with the cells
/// behind it. A cell is itself a one-element list, which is what makes a
/// captured variable shared rather than copied: the enclosing scope and the
/// closure hold the same row, so a write through either is seen by both.
///
/// Built out of lists rather than out of a table of its own, and that is the
/// whole design: lists are already collected (a closure marks its cells, a cell
/// marks its value), already reclaimed by regions, and already carry a
/// generation -- so a closure needs no new column, no new sweep, and no new
/// escape rule. The escape analysis sees `cell[0] = x` as a store into a
/// container and `[index, cell]` as a container holding it, so a captured value
/// escaping with its closure falls out of the chain that was already there.
pub(crate) const TAG_CLOSURE: u64 = 24;

/// A Tk widget. The payload is an id into the Tcl path-name table in
/// `runtime/tcl.c` (`.`, `.label1`, ...), one row per widget, generationed
/// and free-listed like the list/dict rows. Not an object: the table is the
/// runtime's and `pyib_widget_new` is the only writer, so the compiler only
/// needs to know it is a widget to route `.pack()`/`.mainloop()`.
pub(crate) const TAG_WIDGET: u64 = 25;

/// A Tk variable (`StringVar`/`IntVar` etc.). The payload is an id into the
/// Tcl variable table in `runtime/tcl.c` (`PY_VAR0`...), one row per
/// variable.
pub(crate) const TAG_VAR: u64 = 26;

/// An `enum` member. The payload is a packed `(class_index << 16) | member_index`
/// stored as a `double` (exact under 2^53), and the tag distinguishes it from a
/// plain `TAG_INT` so `Color.RED == 1` is `False` while `IntEnum` overrides.
pub(crate) const TAG_ENUM: u64 = 27;

pub(crate) const TAG_IMAGE: u64 = 28;
pub(crate) const TAG_NAMESPACE: u64 = 29;
/// A Python `complex`. The payload is an id into the complex table in
/// `runtime/containers.c` -- two number columns, no buffer -- so a row recycles
/// exactly like a range's does. Arithmetic is runtime calls, and the collector
/// marks the table like any other.
pub(crate) const TAG_COMPLEX: u64 = 30;
/// Immutable bytes, stored as a list of integer byte values.
pub(crate) const TAG_BYTES: u64 = 34;
pub(crate) const TAG_BIGINT: u64 = 35;
pub(crate) const TAG_NOTIMPLEMENTED: u64 = 36;
pub(crate) const TAG_BYTEARRAY: u64 = 37;
pub(crate) const TAG_MEMORYVIEW: u64 = 38;
pub(crate) const TAG_MODULE: u64 = 39;

/// A compiled regular expression: the payload indexes `runtime/regex.c`'s
/// pattern table, which holds the NFA program. Its own tag rather than a
/// flavour of anything else because every method on it dispatches here.
pub(crate) const TAG_PATTERN: u64 = 31;
/// One match, whose payload indexes the table holding the subject and the
/// capture slots. Separate from `TAG_PATTERN` because the payload means a
/// different thing and every reader has to know which.
pub(crate) const TAG_MATCH: u64 = 32;
pub(crate) const TAG_NUMPY_DTYPE: u64 = 33;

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
/// How many values an argument consumes.
#[derive(Clone, Debug, PartialEq, Eq)]
pub(crate) enum ArgNargs {
    None,
    Optional,
    ZeroOrMore,
    OneOrMore,
    Remainder,
    Count(usize),
}

/// Action for an argparse argument.
#[derive(Clone, Debug, PartialEq, Eq)]
pub(crate) enum ArgAction {
    Store,
    StoreConst,
    StoreTrue,
    StoreFalse,
    Append,
    AppendConst,
    Count,
    Help,
    Version,
    Extend,
}

/// A compile-time description of one argument registered via
/// `parser.add_argument(...)`. The name is interned; the flag byte is `b'f'`
/// for flags (names starting with `-`) and `b'p'` for positional arguments.
#[derive(Clone, Debug)]
pub(crate) struct ArgparserDef {
    pub(crate) name_id: usize,
    pub(crate) kind: u8,
    pub(crate) dest_id: usize,
    pub(crate) action: ArgAction,
    pub(crate) nargs: ArgNargs,
    pub(crate) default_id: Option<usize>,
    pub(crate) const_id: Option<usize>,
    pub(crate) type_name: Option<String>,
    pub(crate) required: bool,
    pub(crate) help_id: Option<usize>,
}

impl ArgparserDef {
    pub(crate) fn simple(name_id: usize, kind: u8, dest_id: usize) -> Self {
        Self {
            name_id,
            kind,
            dest_id,
            action: ArgAction::Store,
            nargs: ArgNargs::None,
            default_id: None,
            const_id: None,
            type_name: None,
            required: false,
            help_id: None,
        }
    }
}

/// Per-parser configuration accumulated from `ArgumentParser(...)` kwargs.
#[derive(Clone, Debug)]
pub(crate) struct ArgParserInfo {
    pub(crate) prog: Option<usize>,
    pub(crate) usage: Option<usize>,
    pub(crate) description: Option<usize>,
    pub(crate) epilog: Option<usize>,
    pub(crate) prefix_chars: String,
    pub(crate) allow_abbrev: bool,
    pub(crate) add_help: bool,
    pub(crate) exit_on_error: bool,
}

impl Default for ArgParserInfo {
    fn default() -> Self {
        Self {
            prog: None,
            usage: None,
            description: None,
            epilog: None,
            prefix_chars: "-".to_owned(),
            allow_abbrev: true,
            add_help: true,
            exit_on_error: true,
        }
    }
}

/// Frame slots reserved per `FOR_ITER` in a generator body, for the iterator's
/// current/end/step. A loop spanning a `yield` has to find its place again on
/// resume, so these cannot be allocas either.
pub(crate) const GEN_ITER_SLOTS: usize = 3;
pub(crate) const INITIAL_GEN_TABLE_CAPACITY: u64 = 64;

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
///
/// Only the `[locals]` region carries tagged values, and it is the whole of
/// what a suspended generator keeps: `degen` spills everything that has to
/// survive a suspension into ordinary locals, and the IR backend's own operand
/// stack is a pair of allocas in the step function rather than part of the
/// frame. So the two regions to the right of it are headroom -- `local_count`
/// is grown to the lowered function's local count, which is what the frame is
/// really sized by -- and `pyib_gen_sp` stays 0 for the life of every
/// generator. The collector reads `local_count` and nothing else; see
/// `mark_roots` in runtime/collect.c.
#[derive(Clone, Debug)]
pub(crate) struct GeneratorInfo {
    /// Dense index used as the runtime `kind`, so a step call can dispatch to
    /// the right function.
    pub(crate) index: u64,
    pub(crate) local_count: usize,
    pub(crate) iter_count: usize,
    pub(crate) stack_size: usize,
    /// Whether the body has any exception handler at all -- a `try`, a `with`,
    /// or a `finally`.
    ///
    /// What `close()` and `throw()` need to know. Both raise *inside* the
    /// generator, at the suspension, and pyib resumes a generator only at a
    /// resume point with nothing in flight -- so a body with a handler would
    /// have its `finally` skipped and its `except` never entered. That is a
    /// silently different answer, so both are refused when any generator in the
    /// program has one; a body with no handlers cannot tell the difference
    /// between CPython's raise-at-the-yield and simply not resuming.
    pub(crate) has_handlers: bool,
    /// Local slot holding `.closure` for a named generator function that closes
    /// over enclosing cells. Populated at generator construction time from
    /// `current_closure_ptr` so later closure calls cannot overwrite it before
    /// the first resume.
    pub(crate) closure_slot: Option<usize>,
}

impl GeneratorInfo {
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

/// The low bits of an id that name its table row, with the generation above
/// them masked off.
///
/// Must agree with `PYIB_ID_INDEX_MASK` in `runtime/pyib_id.h`; the
/// `id_layout_matches_the_runtime_header` test in `src/runtime_api.rs` asserts
/// it, so a widened index on either side fails `cargo test` rather than
/// silently indexing a table by half an id.
pub(crate) const ID_INDEX_MASK: u64 = (1 << 32) - 1;

/// The generation bits of an id, once the index below them has been shifted
/// off. Must agree with `PYIB_ID_GEN_MASK` in `runtime/pyib_id.h`, which
/// `id_layout_matches_the_runtime_header` asserts.
pub(crate) const ID_GEN_MASK: u64 = (1 << 21) - 1;

/// What a method call binds as its first argument.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum MemberBinding {
    /// An ordinary method: the receiver.
    Instance,
    /// `@staticmethod`: nothing.
    Static,
    /// `@classmethod`: the receiver's class, as a `TAG_CLASS` value.
    Class,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub(crate) enum EnumKind {
    Plain,
    Int,
    Str,
    Flag,
    IntFlag,
}

#[derive(Clone, Debug)]
pub(crate) struct EnumMember {
    pub name: String,
    pub value: JsonValue,
}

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
    /// Members declared `@staticmethod` or `@classmethod`, by name. Both are
    /// also in `methods`, because resolution is the same question for all three
    /// -- what differs is only what the call *binds*: a static method takes no
    /// receiver, and a classmethod takes the class where an ordinary method
    /// takes the instance.
    pub(crate) statics: HashSet<String>,
    pub(crate) classmethods: HashSet<String>,
    /// Base class names, in declaration order.
    pub(crate) bases: Vec<String>,
    /// Names the class body binds that are not plain methods: decorated
    /// definitions (`@property`, `@staticmethod`) and class-level variables.
    /// Accessing one must be a compile error -- treating it as an instance
    /// attribute would miss the slot table and read garbage.
    pub(crate) unsupported: HashSet<String>,
    /// Compile-time constants bound in the class body (`class C: RED = 1`).
    /// `STORE_NAME` in the class body with a preceding constant `LOAD_CONST` /
    /// `LOAD_SMALL_INT` lands here rather than in `unsupported`, so `C.RED`
    /// and `C().RED` can be folded. The value is the raw `JsonValue` from the
    /// preceding load, matching what `const_tag` and `const_json_runtime_value`
    /// already understand.
    pub(crate) class_consts: std::collections::BTreeMap<String, JsonValue>,
    /// Data attributes captured during native module initialization.
    pub(crate) class_globals: std::collections::BTreeMap<String, String>,
    /// If this class is an `Enum` (or `IntEnum` etc.), the kind and its
    /// members. `None` for an ordinary class. `Some` makes the class's
    /// `STORE_NAME` members be enum members rather than `class_consts`, so
    /// `Color.RED` is a `TAG_ENUM` value rather than a plain `TAG_INT`.
    pub(crate) enum_kind: Option<EnumKind>,
    /// A marker-only subclass of str. Its instances use the string table,
    /// with a separate class-id column, rather than the object slot table.
    pub(crate) native_str: bool,
    /// A subclass of `dict` (directly or through another): its instances are
    /// ordinary objects whose hidden `$base` slot holds the dict, which every
    /// dict operation without a dunder of its own falls back to.
    pub(crate) dict_base: bool,
    /// A subclass of `list`, the same way: `$base` holds the list.
    pub(crate) list_base: bool,
    pub(crate) tuple_base: bool,
    /// A `dict_base` class whose base is `collections.OrderedDict`.
    pub(crate) ordered_base: bool,
    /// The `collections` kind of a dict subclass's base row: 0 a plain dict,
    /// 1 OrderedDict, 2 defaultdict, 3 Counter.
    pub(crate) dict_kind: u8,
    /// Immutable field names in tuple element order; instances use TAG_TUPLE.
    pub(crate) native_tuple_fields: Option<Vec<String>>,
    /// Attributes live in the current OS thread's local-storage row.
    pub(crate) native_local: bool,
    /// Canonical members in definition order. Aliases are not in this vec —
    /// they live in `enum_aliases` and share the canonical's index. This is
    /// what `len(Color)` and `for c in Color` iterate over.
    pub(crate) enum_members: Vec<EnumMember>,
    /// Alias name → canonical index. `CRIMSON = 1` where `1` duplicates `RED`'s
    /// value, or `CRIMSON = RED` where the value is copied, both land here.
    /// `__members__` includes both canonical and alias names.
    pub(crate) enum_aliases: std::collections::BTreeMap<String, usize>,
    /// Every member *and* alias name in class-body (`STORE_NAME`) order, paired
    /// with the canonical index it resolves to. This is what `__members__`
    /// iterates: CPython's mapping is namespace-ordered, so an alias sits at
    /// the position its `STORE_NAME` had, not sorted by name.
    pub(crate) enum_all_names: Vec<(String, usize)>,
    /// This class's instance attributes, in slot order. Sorted, so the layout is
    /// stable across runs. See `assign_attribute_slots`.
    pub(crate) attr_slots: Vec<String>,
    /// Slot names declared via `__slots__` directly on this class, if any.
    pub(crate) declared_slots: Option<Vec<String>>,
    /// True when every class in this class's C3 MRO defines `__slots__` without
    /// `"__dict__"`, so dynamic attributes and `obj.__dict__` raise AttributeError.
    pub(crate) slot_restricted: bool,
    /// Abstract method names declared or inherited without override on an ABC/ABCMeta class.
    pub(crate) abstract_methods: Option<Vec<String>>,
    /// Resolved qualname of a custom metaclass declared via `metaclass=Meta`, if any.
    pub(crate) metaclass: Option<String>,
}

impl ClassInfo {
    /// Which slot holds `name` on an instance of this class, if it has one.
    pub(crate) fn attr_slot(&self, name: &str) -> Option<usize> {
        self.attr_slots.iter().position(|slot| slot == name)
    }
}

#[derive(Clone, Debug, serde::Serialize, serde::Deserialize)]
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
    /// arg_count includes keyword-only parameters; only this leading subset
    /// may receive positional arguments.
    pub positional_count: usize,
    pub posonly_count: usize,
    pub method_default_globals: HashMap<String, String>,
    pub method_default_error: Option<String>,
    pub method_decorator_global: Option<String>,
    /// Class declarations whose decorated name holds the application result.
    /// The original class layout remains available under its native class id.
    pub runtime_class_bindings: Vec<String>,
    /// The `*args` parameter's name, when the function has one. It is not among
    /// the first `arg_count` varnames, so it needs naming separately; the call
    /// site packs whatever positional arguments are left over into a tuple and
    /// passes it as one extra parameter pair.
    pub vararg_name: Option<String>,
    /// The `**kwargs` parameter's name, when the function has one. Like `*args`,
    /// it is not among the first `arg_count` varnames; the call site packs any
    /// keyword arguments not matching a declared parameter into a dict and passes
    /// it as one extra parameter pair, empty when there is nothing left over.
    pub kwarg_name: Option<String>,
    /// Whether this unit is a generator. Calling it builds a generator instead
    /// of running the body.
    pub is_generator: bool,
    /// `co_stacksize`: how deep this unit's operand stack can get. Every unit
    /// uses it to size its operand stack.
    pub stack_size: usize,
    pub varnames: Vec<String>,
    /// `co_freevars`: the names this unit closes over, in the order their cells
    /// are handed to it. A `LOAD_DEREF` carries a *name*, and a unit that did
    /// not create the cell itself has no other way to know which of the
    /// enclosing scope's cells it means.
    pub freevars: Vec<String>,
    #[serde(default)]
    pub doc: Option<String>,
    pub instructions: Vec<PyInstruction>,
    pub exception_table: Vec<ExceptionEntry>,
}

pub(crate) struct CompilerState<'ctx> {
    pub(crate) new_optimizations: bool,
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
    /// The range table's three columns, one `double` per row (in containers.c).
    /// `MakeRange` mints a row and leaves the id in the range's payload;
    /// `GetIter` reads the bounds back out here, which is how a range that
    /// crossed an edge to reach a loop keeps its real start and step.
    pub(crate) range_starts_ptr: PointerValue<'ctx>,
    pub(crate) range_ends_ptr: PointerValue<'ctx>,
    pub(crate) range_steps_ptr: PointerValue<'ctx>,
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
    pub(crate) strlen_fn: FunctionValue<'ctx>,
    /// `mkdir(path, mode)` and `access(path, mode)`. Deliberately not `stat`:
    /// reading `struct stat` means depending on its layout, which is why
    /// `is_dir`/`is_file` are still absent while `exists` is not.
    pub(crate) mkdir_fn: FunctionValue<'ctx>,
    pub(crate) access_fn: FunctionValue<'ctx>,
    pub(crate) getuid_fn: FunctionValue<'ctx>,
    pub(crate) getpid_fn: FunctionValue<'ctx>,
    pub(crate) getppid_fn: FunctionValue<'ctx>,
    pub(crate) getgid_fn: FunctionValue<'ctx>,
    pub(crate) getegid_fn: FunctionValue<'ctx>,
    pub(crate) geteuid_fn: FunctionValue<'ctx>,
    pub(crate) chdir_fn: FunctionValue<'ctx>,
    pub(crate) getpriority_fn: FunctionValue<'ctx>,
    pub(crate) setpriority_fn: FunctionValue<'ctx>,
    pub(crate) rmdir_fn: FunctionValue<'ctx>,
    pub(crate) unlink_fn: FunctionValue<'ctx>,
    pub(crate) rename_fn: FunctionValue<'ctx>,
    pub(crate) chmod_fn: FunctionValue<'ctx>,
    pub(crate) symlink_fn: FunctionValue<'ctx>,
    pub(crate) readlink_fn: FunctionValue<'ctx>,
    pub(crate) link_fn: FunctionValue<'ctx>,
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
    /// Per-row generation, bumped every time a row is released. This is what
    /// makes reuse sound: a generator handle carries the generation its row had
    /// when it was made, so a handle to a *finished* generator no longer matches
    /// the row and cannot drive whatever now occupies it. A fresh row starts at
    /// 1, never 0, for the reason `DESIGN.md#memory` gives under *Generations*.
    pub(crate) gen_generation_ptr: PointerValue<'ctx>,
    /// Per-row finished flag: 1 once the generator ran off the end and its frame
    /// was released, 0 while it is live. Distinct from `gen_done_ptr` below,
    /// which is the result of the *last step* rather than the state of one
    /// generator -- this is the column that says which rows hold a frame.
    pub(crate) gen_done_flags_ptr: PointerValue<'ctx>,
    /// Head of the free list of released rows, biased by one so the
    /// zero-initialised global reads as "empty": the stored value is
    /// `index + 1`. The links are threaded through the `gen_state` column,
    /// which a free row has no use for, so the list costs no memory of its own.
    pub(crate) gen_free_head_ptr: PointerValue<'ctx>,
    /// The collector's allocation counter, `pyib_gc_allocated`, which is what
    /// its threshold is measured against. Every other allocation pyib makes
    /// goes through a runtime function that bumps this; a generator frame is
    /// malloc'd by emitted code, so the emitter has to bump it instead.
    pub(crate) gc_allocated_ptr: PointerValue<'ctx>,
    /// `pyib_gc_threshold`, the count at which the next collection is due.
    /// A loop header compares the counter above against this inline and only
    /// then pushes its roots and calls the safepoint -- see `emit_safepoint`.
    pub(crate) gc_threshold_ptr: PointerValue<'ctx>,
    /// Whether this program contains a function loop that can collect.
    pub(crate) function_gc: bool,
    /// Whether the program calls the `slice` builtin, which builds slice
    /// objects whether or not any class defines `__getitem__`.
    pub(crate) slice_builtin: bool,
    /// The closure a `CallValue` is dispatching through, read by the callee's
    /// `BindClosure`. See the comment where it is created.
    pub(crate) current_closure_ptr: PointerValue<'ctx>,
    /// Set by a generator step before returning: 1 when the generator is
    /// finished, so the value it returned is not an item. A global rather than
    /// a wider return type, matching how exceptions are signalled.
    pub(crate) gen_done_ptr: PointerValue<'ctx>,
    /// The `{value, tag}` pair a generator step delivers to the suspension it
    /// resumes: `send()`'s argument, and `None` for `next()`. Written by
    /// `emit_generator_step` just before the call and read by `Inst::SentValue`
    /// at the top of the resume block, with nothing in between that could run
    /// another generator.
    pub(crate) gen_sent_value_ptr: PointerValue<'ctx>,
    pub(crate) gen_sent_tag_ptr: PointerValue<'ctx>,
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
    /// Modules pyib cannot build at all, so importing one traps at runtime
    /// rather than failing the compile. See `resolve_unavailable_modules`.
    pub(crate) unavailable_modules: HashSet<String>,
    /// Absolute module name per `IMPORT_NAME`, keyed by `(unit name, offset)`.
    /// See `collect_import_names`.
    pub(crate) import_names: HashMap<(String, usize), String>,
    /// Qualified symbol per `IMPORT_FROM`. See `collect_import_from_symbols`.
    pub(crate) import_from_symbols: HashMap<(String, usize), String>,
    pub(crate) functions: HashMap<String, FunctionValue<'ctx>>,
    /// The native-integer variant of each function whose every value the
    /// lattice proved is a Python `int` -- see `int_specialize.rs`. A function
    /// with an entry here has *two* bodies: the tagged one every caller can
    /// reach, and this one, which a call site takes when it can prove its
    /// arguments are integers.
    pub(crate) int_functions: HashMap<String, crate::compiler::specialize::int_specialize::IntVariant<'ctx>>,
    /// Dense compile-time index per plain function, the payload of a
    /// `TAG_FUNCTION` value. Built in sorted order so the `CallValue` switch and
    /// the `MakeFunction`/`FunctionRef` sites agree. Excludes the module bodies
    /// and generators, which cannot be held as a value.
    pub(crate) function_indices: HashMap<String, u64>,
    /// Positional parameter names per function, in declaration order. Needed to
    /// bind keyword arguments, which arrive by name rather than by position.
    pub(crate) function_params: HashMap<String, Vec<String>>,
    pub(crate) function_positional_counts: HashMap<String, usize>,
    pub(crate) function_posonly_counts: HashMap<String, usize>,
    pub(crate) function_keyword_defaults: HashMap<String, HashSet<String>>,
    pub(crate) default_indices: HashMap<String, u64>,
    pub(crate) function_method_defaults: HashMap<String, HashMap<String, String>>,
    pub(crate) function_method_decorators: HashMap<String, String>,
    pub(crate) runtime_class_bindings: HashSet<String>,
    pub(crate) runtime_method_names: HashSet<String>,
    pub(crate) runtime_method_slots: HashMap<(u64, String), (PointerValue<'ctx>, PointerValue<'ctx>)>,
    /// Constant default values per function, aligned to the *last* parameters
    /// (Python fills defaults right to left). Collected from the `MAKE_FUNCTION`
    /// defaults tuple.
    /// The `*args` parameter name per function that has one. Its presence is
    /// what tells a call site to pack leftover positional arguments into a
    /// tuple instead of rejecting them.
    pub(crate) function_varargs: HashMap<String, String>,
    /// The `**kwargs` parameter name per function that has one. Like `*args`,
    /// its presence tells a call site to pack leftover keyword arguments into a
    /// dict instead of rejecting them.
    pub(crate) function_kwargs: HashMap<String, String>,
    pub(crate) function_defaults: HashMap<String, Vec<JsonValue>>,
    /// Functions whose defaults are *not* compile-time constants -- a global
    /// default (`def f(bodies=SYSTEM)`) -- mapped to how many defaults the
    /// `def` built. A call site that omits one of those parameters reads the
    /// tuple from the function-defaults table instead of folding a constant.
    pub(crate) function_runtime_defaults: HashMap<String, usize>,
    /// The function-defaults table: one payload slot per function index, 0
    /// where the function has none. Written at each definition site, read by a
    /// defaulted call, and marked as a collector root -- see collect.c.
    pub(crate) fn_defaults_ptr: PointerValue<'ctx>,
    pub(crate) string_ids: HashMap<String, usize>,
    pub(crate) string_values: Vec<String>,
    pub(crate) uses_list: bool,
    pub(crate) uses_dict: bool,
    /// Whether a `set` can exist in this program at all.
    ///
    /// Read where an operator's meaning depends on its operands being sets:
    /// `a - b` is a difference between two of them and a subtraction between
    /// anything else, and an attribute holding a set is unsettled in the
    /// lattice, so the decision is a runtime tag test. This is what keeps that
    /// test out of every subtraction in every program that has no set in it.
    pub(crate) uses_set: bool,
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
    /// Class-level constant tables, per member name. Two parallel ` [class count]`
    /// globals — payloads (`double`) and tags (`i32`) — so `C.RED` and the
    /// `c.RED` fallback read the same storage. Built on first use by
    /// `emit_class_const_table` in `objects.rs`.
    pub(crate) class_const_value_tables: HashMap<String, PointerValue<'ctx>>,
    pub(crate) class_const_tag_tables: HashMap<String, PointerValue<'ctx>>,
    /// Per-enum tables for member names/values, built on first use for `Color.RED`
    /// and `member.name`/`value`. Keyed by enum class qualname.
    pub(crate) enum_member_name_tables: HashMap<String, PointerValue<'ctx>>,
    pub(crate) enum_member_value_tables: HashMap<String, PointerValue<'ctx>>,
    pub(crate) enum_member_tag_tables: HashMap<String, PointerValue<'ctx>>,
    /// Module-level variables, as `(value, tag)` global pointers. Shared by the
    /// module body and every function that reads them.
    pub(crate) module_globals: HashMap<String, (PointerValue<'ctx>, PointerValue<'ctx>)>,
    /// The second payload slot of a global the whole program only ever stores a
    /// `complex` into: its *imaginary* part, the value slot holding the real
    /// one. Keyed like `module_globals`, and a key's presence here is what says
    /// the global is carried as two doubles rather than as a row id -- see
    /// `complex_globals` in `entry.rs`.
    pub(crate) complex_globals: HashMap<String, PointerValue<'ctx>>,
    /// `from m import f` bindings: `importer:f` -> `m:f`.
    pub(crate) aliases: HashMap<String, String>,
    /// `import m` bindings: `importer:m` -> the module name `m`.
    pub(crate) module_refs: HashMap<String, String>,
    /// Every module compiled into this binary.
    pub(crate) known_modules: HashSet<String>,
    /// Class id per object id. Read-only from here: the table is the runtime's,
    /// and `pyib_object_new` is what writes a row.
    pub(crate) object_class_ptr: PointerValue<'ctx>,
    /// Attribute storage id per object id -- a row in `pyib_slot_values`.
    pub(crate) object_attrs_ptr: PointerValue<'ctx>,
    pub(crate) uses_exceptions: bool,
    /// While set, `emit_propagation_check` emits nothing: the caller inspects
    /// the exception state itself right after the call it wraps
    /// (`emit_lookup_with_getattr`, which catches AttributeError).
    pub(crate) defer_propagation: bool,
    /// The program imports `collections`: a dict miss asks the row's kind
    /// (`runtime/collections.c`) before raising KeyError.
    pub(crate) uses_collections: bool,
    /// A comparison that branched on whether an operand is an array at run
    /// time: the array side already stored its answer here and jumps to the
    /// block, and the instruction loop stores the scalar answer and joins.
    /// See the `Cmp` arm of `emit_inst`.
    /// Call sites in the unit being emitted go through `outline`'s shared
    /// per-shape helpers: true while a function (not a module body) is emitted.
    pub(crate) outline_calls: bool,
    /// The helper emitted for each call shape, keyed as `outline` keys them.
    pub(crate) outlined_calls: HashMap<String, FunctionValue<'ctx>>,
    pub(crate) pending_compare_join:
        Option<(inkwell::basic_block::BasicBlock<'ctx>, PointerValue<'ctx>, PointerValue<'ctx>)>,
    /// The program names attributes at run time or reads `__dict__`: every
    /// class has a `$dict` slot, and an attribute miss looks there.
    pub(crate) uses_dynamic_attributes: bool,
    /// True when the program references `_thread.start_new_thread`; gates
    /// per-thread `PyibExecState` access so single-thread programs use direct
    /// static globals with zero overhead.
    pub(crate) uses_thread_spawn: bool,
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
    /// The two columns a recycling table needs beside its data: the generation
    /// an id was issued against, and the free-list link. A free row's `codes`
    /// is negative, which is what tells the sweep and the tracer to leave it
    /// alone; `links` holds the next free row, and `exc_free_head_ptr` the
    /// first, biased by one so zero means empty.
    pub(crate) exc_gens_ptr: PointerValue<'ctx>,
    pub(crate) exc_links_ptr: PointerValue<'ctx>,
    pub(crate) exc_free_head_ptr: PointerValue<'ctx>,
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
    /// Whether every id this program can hold is reachable from a root the
    /// collector can enumerate, so a safepoint may be placed at all.
    ///
    /// Decided once, from the bytecode, rather than accumulated while emitting:
    /// a safepoint is placed before most of the program has been emitted, so a
    /// flag that only becomes true later would be read as false and the
    /// decision would depend on emission order. See `safepoint_blocks`.
    /// Compile-time argument definitions per parser id, accumulated by
    /// `add_argument` calls and consumed by `parse_args`.
    pub(crate) argparse_defs: Vec<Vec<ArgparserDef>>,
    pub(crate) argparse_infos: Vec<ArgParserInfo>,
    /// Next parser id to assign when `ArgumentParser(...)` is compiled.
    pub(crate) next_argparse_id: usize,
    /// Name resolution, shared with the IR pipeline. The tables above are still
    /// here because the emitter reads their *values*; this holds the key sets
    /// name resolution needs, and owns the resolution itself so the pipeline can
    /// run it without an LLVM context.
    pub(crate) symbols: crate::ir::Symbols,
}

pub(crate) struct UnitState<'ctx> {
    pub(crate) stack_ptr: PointerValue<'ctx>,
    pub(crate) tag_stack_ptr: PointerValue<'ctx>,
    pub(crate) sp_ptr: PointerValue<'ctx>,
    pub(crate) stack_type: ArrayType<'ctx>,
    pub(crate) tag_stack_type: ArrayType<'ctx>,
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
    pub(crate) call_targets: Vec<CallTarget>,
    /// The module this unit belongs to. Bare names in the bytecode resolve
    /// against it, since every symbol is keyed `module:name`.
    pub(crate) module: String,
    /// This unit's qualified name, matching `CodeUnit::name`. Used to look up
    /// per-instruction facts the analysis passes worked out ahead of lowering,
    /// which offsets alone cannot key -- offsets restart in every code object.
    pub(crate) unit_name: String,
    pub(crate) known_string_stack: Vec<Option<usize>>,
    pub(crate) known_tag_stack: Vec<Option<u64>>,
    pub(crate) known_argparser_id_stack: Vec<Option<usize>>,
    pub(crate) known_global_name_stack: Vec<Option<usize>>,
    /// See `SpecializationInfo::integer_ops`.
    pub(crate) integer_ops: HashSet<usize>,
    pub(crate) slice_slots: HashMap<u32, SliceSlots<'ctx>>,
    pub(crate) none_stack: Vec<bool>,
    pub(crate) known_slice_stack: Vec<Option<u32>>,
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

    /// Whether a slice *object* (`TAG_SLICE`, a three-element row) can exist
    /// at run time: the `slice` builtin builds one, and otherwise only an
    /// instance's `__getitem__` is ever handed one, so a program with neither
    /// never builds one, and every subscript keeps its plain shape.
    pub(crate) fn uses_slice_objects(&self) -> bool {
        self.slice_builtin
            || self.uses_objects() && !self.member_implementations("__getitem__", false).is_empty()
    }

    /// Native NumPy and C extension buffers can both produce array values.
    ///
    /// Read where a *runtime* tag test would otherwise be emitted for arrays --
    /// the dynamic truthiness chain. A tag that cannot occur needs no arm, and
    /// the arm is not free: it is a compare and a call on the path every
    /// unsettled `if` takes.
    pub(crate) fn uses_arrays(&self) -> bool {
        self.known_modules.contains("numpy") || self.known_modules.contains("pyib_capi")
    }

    /// Class names in the C3 order used to validate and lay out this hierarchy.
    pub(crate) fn mro(&self, class: &str) -> Vec<String> {
        mro_over(&self.classes, class)
    }

    /// The qualname implementing `member` for `class`, searching its MRO.
    /// `properties` selects `@property` members instead of plain methods.
    pub(crate) fn resolve_member(&self, class: &str, member: &str, properties: bool) -> Option<String> {
        for name in self.mro(class) {
            let info = &self.classes[&name];
            let table = if properties {
                &info.properties
            } else {
                &info.methods
            };
            if let Some(target) = table.get(member) {
                return Some(target.clone());
            }
            if info.methods.contains_key(member) || info.properties.contains_key(member)
                || info.class_consts.contains_key(member) || info.class_globals.contains_key(member)
                || info.unsupported.contains(member) {
                return None;
            }
        }
        None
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

    /// For cooperative `super().member()` called from a method defined on
    /// `defining_class`, map each class id whose C3 MRO contains
    /// `defining_class` to the first implementation found *after* it.
    /// The first ancestor strictly after `class` in its C3 MRO that defines
    /// `__init_subclass__`, if any.
    pub(crate) fn init_subclass_target(&self, class: &str) -> Option<String> {
        let mro = self.mro(class);
        for name in mro.iter().skip(1) {
            if let Some(info) = self.classes.get(name) {
                if let Some(target) = info.methods.get("__init_subclass__") {
                    return Some(target.clone());
                }
            }
        }
        None
    }

    pub(crate) fn super_targets(&self, defining_class: &str, member: &str) -> Vec<(u64, String)> {
        let mut found = Vec::new();
        for (sub_name, sub_info) in &self.classes {
            let mro = self.mro(sub_name);
            let Some(pos) = mro.iter().position(|c| c == defining_class) else {
                continue;
            };
            let target = mro[pos + 1..]
                .iter()
                .find_map(|base| {
                    let own = &self.classes[base];
                    if let Some(method) = own.methods.get(member) {
                        return Some(Some(method.clone()));
                    }
                    if own.properties.contains_key(member)
                        || own.class_consts.contains_key(member)
                        || own.class_globals.contains_key(member)
                        || own.unsupported.contains(member)
                    {
                        return Some(None);
                    }
                    None
                })
                .flatten();
            if let Some(qualname) = target {
                found.push((sub_info.index, qualname));
            }
        }
        found.sort_by_key(|(index, _)| *index);
        found
    }

    /// Whether any class resolves `member` as a `@property`.
    pub(crate) fn is_property_name(&self, member: &str) -> bool {
        self.classes
            .keys()
            .any(|class_name| self.resolve_member(class_name, member, true).is_some())
    }

    /// A subclass replacing the getter creates a new descriptor, so it must
    /// not inherit a setter from the descriptor it replaced.
    pub(crate) fn resolve_property_accessor(&self, class: &str, member: &str, operation: &str) -> Option<String> {
        for name in self.mro(class) {
            let info = &self.classes[&name];
            if info.properties.contains_key(member) {
                return info.methods.get(&format!("$pyib${operation}${member}")).cloned();
            }
            if info.methods.contains_key(member) || info.class_consts.contains_key(member) || info.class_globals.contains_key(member)
                || info.unsupported.contains(member) {
                return None;
            }
        }
        None
    }

    /// What a call to `member` binds as its first argument.
    ///
    /// One answer for the whole program rather than one per class, because a
    /// method call dispatches on the receiver's class at *runtime* and every
    /// arm of that dispatch has to be handed the same arguments. Two classes
    /// that disagree -- one with `run` as a static method and one with `run` as
    /// an ordinary one -- would need two shapes at one call site, so it is
    /// refused instead of guessed.
    pub(crate) fn member_binding(&self, member: &str) -> Result<MemberBinding, String> {
        let mut seen: Option<MemberBinding> = None;
        for (class_name, info) in &self.classes {
            if self.resolve_member(class_name, member, false).is_none() {
                continue;
            }
            // Read off the class that *declares* it, walking the MRO the same
            // way the resolution above does: a subclass inherits how its base
            // binds a member as much as the member itself.
            let binding = self
                .mro(class_name)
                .into_iter()
                .find_map(|name| {
                    let info = self.classes.get(&name)?;
                    if info.statics.contains(member) {
                        return Some(MemberBinding::Static);
                    }
                    if info.classmethods.contains(member) {
                        return Some(MemberBinding::Class);
                    }
                    info.methods.contains_key(member).then_some(MemberBinding::Instance)
                })
                .unwrap_or(MemberBinding::Instance);
            let _ = info;
            match seen {
                None => seen = Some(binding),
                Some(existing) if existing == binding => {}
                Some(existing) => {
                    return Err(format!(
                        "'{member}' is a {existing:?} member of one class and a {binding:?} \
                         member of another; one call site cannot bind both"
                    ))
                }
            }
        }
        Ok(seen.unwrap_or(MemberBinding::Instance))
    }

    /// Whether any class resolves `member` as a plain method.
    pub(crate) fn is_method_name(&self, member: &str) -> bool {
        self.runtime_method_names.contains(member) || self.classes
            .keys()
            .any(|class_name| self.resolve_member(class_name, member, false).is_some())
    }

    /// Whether `member` is bound by some class body in a way pyib cannot model,
    /// and is not resolvable as a method or property anywhere.
    pub(crate) fn unsupported_member(&self, member: &str) -> Option<String> {
        if self.is_method_name(member) || self.is_property_name(member) {
            return None;
        }
        // A class const is modelable, so it is not unsupported even though
        // `unsupported` would otherwise have claimed it before Stage 0. This
        // check keeps the two from overlapping when a member is both (which
        // cannot happen, because `collect_classes` puts a name in only one).
        if self.has_class_const(member) {
            return None;
        }
        self.classes
            .iter()
            .find(|(_, info)| info.unsupported.contains(member))
            .map(|(class_name, _)| class_name.clone())
    }

    /// The value of `member` as a class-level constant on `class`, walking the
    /// MRO. `None` when no class in the chain defines it. This is what Stage 0
    /// of `DESIGN.md#enums` describes — a compile-time constant bound to
    /// `ClassName.member`, visible on the class and, via fallback, on its
    /// instances.
    pub(crate) fn class_const(&self, class: &str, member: &str) -> Option<JsonValue> {
        for name in self.mro(class) {
            if let Some(info) = self.classes.get(&name) {
                if let Some(value) = info.class_consts.get(member) {
                    return Some(value.clone());
                }
                if info.class_globals.contains_key(member) || info.methods.contains_key(member)
                    || info.properties.contains_key(member) || info.unsupported.contains(member) {
                    return None;
                }
            }
        }
        None
    }

    /// Whether any class in this program, or any of its bases via MRO, defines
    /// `member` as a class-level constant.
    pub(crate) fn has_class_const(&self, member: &str) -> bool {
        self.classes
            .keys()
            .any(|class| self.class_const(class, member).is_some() || self.class_global(class, member).is_some())
    }

    pub(crate) fn class_global(&self, class: &str, member: &str) -> Option<String> {
        for name in self.mro(class) {
            let info = &self.classes[&name];
            if let Some(global) = info.class_globals.get(member) { return Some(global.clone()); }
            if info.class_consts.contains_key(member) || info.methods.contains_key(member)
                || info.properties.contains_key(member) || info.unsupported.contains(member) { return None; }
        }
        None
    }

    /// Whether `class` is an `Enum` (plain, Int, Str, Flag, IntFlag).
    pub(crate) fn is_enum(&self, class: &str) -> bool {
        self.classes
            .get(class)
            .is_some_and(|info| info.enum_kind.is_some())
    }

    /// Whether any enum class in this program defines `member` as a member or
    /// alias. Used by `can_emit` to allow `Color.RED` on a `Class` receiver.
    pub(crate) fn has_enum_member(&self, member: &str) -> bool {
        self.classes.values().any(|info| {
            info.enum_kind.is_some()
                && (info.enum_members.iter().any(|m| m.name == member)
                    || info.enum_aliases.contains_key(member))
        })
    }

    /// Whether this program has enum classes at all.
    pub(crate) fn has_enums(&self) -> bool {
        self.classes.values().any(|info| info.enum_kind.is_some())
    }

    /// Whether `.name` / `.value` on an *unsettled* receiver can only be the
    /// enum-member attribute (DESIGN.md#enums Stage 2). No class in the program may
    /// claim the name as an attribute slot, method, or property -- otherwise a
    /// plain instance could reach the same site and the enum answer would be
    /// wrong for it.
    pub(crate) fn enum_attr_unambiguous(&self, member: &str) -> bool {
        self.classes.values().all(|info| {
            !info.attr_slots.iter().any(|slot| slot == member)
                && !info.methods.contains_key(member)
                && !info.properties.contains_key(member)
        })
    }

    /// The packed payload for `class.member` where `class` is an enum and
    /// `member` is a member or alias. `None` when the class is not an enum or
    /// the member does not exist. Packing is `(class_index << 16) | member_index`
    /// where `member_index` is the canonical index, so aliases share the payload
    /// of their canonical member and `is` is a bare integer compare.
    pub(crate) fn enum_member_packed(&self, class: &str, member: &str) -> Option<u64> {
        let info = self.classes.get(class)?;
        if info.enum_kind.is_none() {
            return None;
        }
        let member_index = if let Some(idx) = info
            .enum_members
            .iter()
            .position(|m| m.name == member)
        {
            idx
        } else {
            *info.enum_aliases.get(member)?
        };
        Some((info.index << 16) | (member_index as u64))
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
    pub(crate) known_global_name: Option<usize>,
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
    pub(crate) end_val: PointerValue<'ctx>,
    pub(crate) step_val: PointerValue<'ctx>,
    pub(crate) start_none: PointerValue<'ctx>,
    pub(crate) end_none: PointerValue<'ctx>,
    pub(crate) step_none: PointerValue<'ctx>,
}

#[derive(Clone, Debug, Default)]
pub(crate) struct SpecializationInfo {
    /// Every user-function call this unit makes, with the argument types the
    /// abstract interpretation saw. Read only by `infer_parameter_types`, which
    /// is what turns them into the callee's parameter types.
    pub(crate) call_arguments: Vec<(String, Vec<crate::compiler::specialize::AbstractType>)>,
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
    /// An imported module named in `mymod.thing`; the following `LOAD_ATTR`
    /// resolves the qualified symbol.
    ModuleRef,
    /// A natively provided function, keyed `module.member` (`os.path.join`).
    Builtin(String),
    UserFunction(String),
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
        let header = include_str!("../../runtime/core/pyib_rt.h");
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
            ("WFILE", super::TAG_WFILE),
            ("CSVWRITER", super::TAG_CSVWRITER),
            ("FUNCTION", super::TAG_FUNCTION),
            ("GENERATOR", super::TAG_GENERATOR),
            ("ARGPARSER", super::TAG_ARGPARSER),
            ("UNSET", super::TAG_UNSET),
            ("SET", super::TAG_SET),
            ("ARRAY", super::TAG_ARRAY),
            ("CLOSURE", super::TAG_CLOSURE),
            ("WIDGET", super::TAG_WIDGET),
            ("VAR", super::TAG_VAR),
            ("ENUM", super::TAG_ENUM),
            ("IMAGE", super::TAG_IMAGE),
            ("PATTERN", super::TAG_PATTERN),
            ("MATCH", super::TAG_MATCH),
            ("NUMPY_DTYPE", super::TAG_NUMPY_DTYPE),
            // 29 is TAG_NAMESPACE, which never reaches the runtime and so has
            // no header define; COMPLEX takes 30 on both sides.
            ("COMPLEX", super::TAG_COMPLEX),
            ("BYTES", super::TAG_BYTES),
            ("BYTEARRAY", super::TAG_BYTEARRAY),
            ("MEMORYVIEW", super::TAG_MEMORYVIEW),
            ("MODULE", super::TAG_MODULE),
            ("BIGINT", super::TAG_BIGINT),
            ("NOTIMPLEMENTED", super::TAG_NOTIMPLEMENTED),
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
    /// runtime masks the same bits in `pyib_id_index_of`. A widened index on one
    /// side alone would index a table by part of an id -- in bounds, wrong row,
    /// no trap -- so the number is pinned here the way the tags are.
    #[test]
    fn id_layout_matches_the_runtime_header() {
        let header = include_str!("../../runtime/core/pyib_id.h");
        let bits: u32 = header
            .lines()
            .find_map(|line| line.strip_prefix("#define PYIB_ID_INDEX_BITS "))
            .and_then(|value| value.trim().parse().ok())
            .expect("runtime/pyib_id.h defines PYIB_ID_INDEX_BITS");
        assert_eq!(
            super::ID_INDEX_MASK,
            (1u64 << bits) - 1,
            "ID_INDEX_MASK disagrees with PYIB_ID_INDEX_BITS in runtime/pyib_id.h"
        );
        // 32 index bits under 21 of generation has to stay under 2^53, so the
        // id remains an exact double.
        let generation_bits: u32 = header
            .lines()
            .find_map(|line| line.strip_prefix("#define PYIB_ID_GEN_BITS "))
            .and_then(|value| value.trim().parse().ok())
            .expect("runtime/pyib_id.h defines PYIB_ID_GEN_BITS");
        assert_eq!(
            super::ID_GEN_MASK,
            (1u64 << generation_bits) - 1,
            "ID_GEN_MASK disagrees with PYIB_ID_GEN_BITS in runtime/pyib_id.h"
        );
        assert!(
            bits + generation_bits <= 53,
            "an id needs {bits} index bits and {generation_bits} generation bits, \
             which does not fit an exact double"
        );
    }
}
