//! The pyib runtime ABI, declared once.
//!
//! `runtime_api!` expands to two things from one list:
//!
//!   * [`RUNTIME_API`], which the emitter walks to declare the functions in
//!     every module it generates, and
//!   * an `extern "C"` block, which makes the same functions callable from Rust
//!     so `runtime/*.c` can be unit-tested directly.
//!
//! The second is also the drift guard. `build.rs` links the runtime archive
//! into pyib itself, so a function listed here and missing from `runtime/` is a
//! link error during `cargo build` -- not a miscompile found later by whichever
//! test program first calls it.

/// A parameter or return type in the runtime ABI, in the terms the emitter
/// needs to build an LLVM function type.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Ty {
    F64,
    I32,
    /// `_Bool`, which clang lowers to `i1 zeroext` on the targets pyib builds
    /// for -- so it lines up with the `bool_type()` the emitter already uses.
    Bool,
    Ptr,
    Void,
}

/// One runtime function's signature.
pub(crate) struct Sig {
    pub(crate) name: &'static str,
    pub(crate) params: &'static [Ty],
    pub(crate) ret: Ty,
}

/// Private-table lifecycle contracts complement emitted call signatures.
/// These hooks are called by the C collector, not by LLVM declarations.
#[derive(Clone, Copy, Debug)]
#[cfg(test)]
pub(crate) struct Lifecycle {
    pub tag: i32,
    pub begin: &'static str,
    pub trace: &'static str,
    pub sweep: &'static str,
    pub retained_tags: &'static [i32],
}
#[cfg(test)]
pub(crate) const PRIVATE_LIFECYCLES: &[Lifecycle] = &[
    Lifecycle { tag: 31, begin: "pyib_re_gc_begin", trace: "pyib_re_gc_trace", sweep: "pyib_re_gc_sweep", retained_tags: &[4] },
    Lifecycle { tag: 32, begin: "pyib_re_gc_begin", trace: "pyib_re_gc_trace", sweep: "pyib_re_gc_sweep", retained_tags: &[4, 31] },
];

/// The element type of a module-owned column -- the width that matters.
///
/// A column is a global the generated module allocates and reallocs, declared
/// `extern` in `runtime/pyib_rt.h` (or reached through a `pyib_gc_register_*`
/// call) and read by the runtime. Its element width is exactly what the
/// 53cfd2d bug was about: the emitter widened `pyib_exc_messages`/`args` to
/// `double` while the header and its readers still said `int32_t`, and nothing
/// failed to build. A function has `LINK_GUARD` to catch that drift; a column
/// cannot -- C names globals without their type -- so the two sides are pinned
/// by `columns_match_the_runtime_header` instead.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Elem {
    /// Ids and doubles. Widened from `int32_t` when an id stopped fitting one.
    F64,
    /// Codes, counts and causes -- plain integers that are not ids.
    I32,
    /// A string constant the module owns for the whole run. Only ever an
    /// `Array` column: the module emits the table, nothing reallocs it.
    ConstStr,
}

#[cfg(test)]
impl Elem {
    /// The C spelling, so the header check can compare text.
    fn c_type(self) -> &'static str {
        match self {
            Elem::F64 => "double",
            Elem::I32 => "int32_t",
            Elem::ConstStr => "const char *const",
        }
    }
}

/// How a column is *shaped* on the module side, which the header has to spell
/// the same way.
///
/// The width is not the only thing the two sides can disagree about. A table the
/// module emits as an array, declared here as a pointer, links without a word
/// and then reads its first two elements *as an address*: that is what
/// `pyib_user_class_bases` did, and the first `isinstance` that had to walk a
/// base chain segfaulted on it. The spellings are distinct in C -- `int32_t *x`
/// against `int32_t x[]` -- so the check can tell them apart.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Shape {
    /// A global the module allocates and reallocs: the column *is* a pointer,
    /// and the rows live wherever it points.
    Pointer,
    /// A constant table emitted whole, whose contents are compile-time facts.
    /// The rows are the global.
    Array,
}

/// A module-owned column: a global the generated module defines and the
/// runtime reads, with the element type of its rows.
pub(crate) struct Column {
    pub(crate) name: &'static str,
    pub(crate) elem: Elem,
    pub(crate) shape: Shape,
}

/// The module-owned columns the runtime reads.
///
/// This is the column-side counterpart of [`RUNTIME_API`]: one list the emitter
/// reads when it creates the globals, and the header is checked against in the
/// test. `pyib_object_attrs` was a module-owned column until the object table
/// moved into `containers.c`; a runtime-owned column needs no entry because the
/// runtime defines it.
pub(crate) const COLUMNS: &[Column] = &[
    Column { name: "pyib_exc_codes", elem: Elem::I32, shape: Shape::Pointer },
    Column { name: "pyib_exc_messages", elem: Elem::F64, shape: Shape::Pointer },
    Column { name: "pyib_exc_args", elem: Elem::F64, shape: Shape::Pointer },
    Column { name: "pyib_exc_objects", elem: Elem::F64, shape: Shape::Pointer },
    Column { name: "pyib_exc_causes", elem: Elem::I32, shape: Shape::Pointer },
    // The two columns a recycling table needs. `pyib_exc_links` is internal to
    // the generated module -- the collector is handed its address rather than
    // naming the symbol -- so only the generation column is checked here.
    Column { name: "pyib_exc_gens", elem: Elem::I32, shape: Shape::Pointer },
    Column { name: "pyib_exc_links", elem: Elem::I32, shape: Shape::Pointer },
    // The constant tables, whose rows are compile-time facts rather than a
    // growing side table. They are here for the *shape* check as much as the
    // width one -- see `Shape`.
    Column { name: "pyib_exc_class_names", elem: Elem::ConstStr, shape: Shape::Array },
    Column { name: "pyib_user_class_bases_offsets", elem: Elem::I32, shape: Shape::Array },
    Column { name: "pyib_user_class_bases", elem: Elem::I32, shape: Shape::Array },
];

/// The Rust spelling of an ABI kind.
///
/// Declarations below name the *ABI kind*, not the Rust type, and this derives
/// the Rust type from it. The other direction does not work: a `$t:ty` capture
/// becomes an opaque AST node, so a later arm cannot tell `bool` from
/// `*const u8` and everything silently falls through to the catch-all. That
/// mistake produced a module calling `pyib_string_eq` as if it returned a
/// pointer, which LLVM accepted and the type checker could not see.
///
/// Every pointer is `*const u8`, since Rust's pointee type is not part of the
/// C ABI; callers that want a sharper type cast at the call site.
macro_rules! rust_ty {
    (F64) => { f64 };
    (I32) => { i32 };
    (Bool) => { bool };
    (Ptr) => { *const u8 };
    (Void) => { () };
}

macro_rules! runtime_api {
    ($( fn $name:ident ( $($param:ident : $pty:ident),* $(,)? ) -> $ret:ident; )*) => {
        pub(crate) const RUNTIME_API: &[Sig] = &[
            $(
                Sig {
                    name: stringify!($name),
                    params: &[$(Ty::$pty),*],
                    ret: Ty::$ret,
                },
            )*
        ];

        extern "C" {
            $( pub(crate) fn $name ( $($param : rust_ty!($pty)),* ) -> rust_ty!($ret); )*
        }

        /// Takes the address of every declaration above so the linker has to
        /// resolve all of them when pyib itself is linked.
        ///
        /// Without this the guard would be much weaker than it looks: `cc`
        /// links `libpyib_rt.a` as an archive, and an archive member nothing
        /// references is simply never pulled in. A function named here and
        /// missing from `runtime/` would then build fine and fail only when
        /// some generated program called it.
        #[used]
        static LINK_GUARD: LinkGuard<{ [$( stringify!($name) ),*].len() }> =
            LinkGuard([$( $name as *const () ),*]);
    };
}

/// Raw pointers are not `Sync`, and a `static` must be. Nothing ever reads
/// this -- it exists to create link-time references.
struct LinkGuard<const N: usize>([*const (); N]);
unsafe impl<const N: usize> Sync for LinkGuard<N> {}

runtime_api! {
    // Heap-backed integer literals; the tag remains distinct from f64 numbers.
    fn pyib_bigint_init() -> Void;
    fn pyib_bigint_shutdown() -> Void;
    fn pyib_bigint_from_decimal(data: Ptr, length: I32) -> F64;
    fn pyib_bigint_to_string(value: F64) -> F64;
    fn pyib_bigint_truthy(value: F64) -> Bool;
    fn pyib_bigint_compare(lhs: F64, lhs_tag: I32, rhs: F64, rhs_tag: I32) -> I32;
    fn pyib_bigint_hash(value: F64) -> I32;
    fn pyib_int_binary(lhs: F64, lhs_tag: I32, rhs: F64, rhs_tag: I32, op: I32, out_tag: Ptr) -> F64;
    fn pyib_int_divmod(lhs: F64, lhs_tag: I32, rhs: F64, rhs_tag: I32,
                       out_q_tag: Ptr, out_remainder: Ptr, out_r_tag: Ptr) -> F64;
    fn pyib_bigint_invert(value: F64, tag: I32, out_tag: Ptr) -> F64;
    fn pyib_bigint_abs(value: F64, tag: I32, out_tag: Ptr) -> F64;
    fn pyib_bigint_to_double(value: F64, tag: I32) -> F64;
    fn pyib_bigint_from_double(value: F64, out_tag: Ptr) -> F64;
    fn pyib_int_truediv(lhs: F64, lhs_tag: I32, rhs: F64, rhs_tag: I32) -> F64;
    fn pyib_bigint_pow(a: F64, a_tag: I32, b: F64, b_tag: I32, out_tag: Ptr) -> F64;
    fn pyib_bigint_powmod(a: F64, a_tag: I32, b: F64, b_tag: I32, m: F64, m_tag: I32,
                          out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_bigint_hex(handle: F64) -> F64;
    fn pyib_bigint_parse_int(raw: Ptr, length: I32, base: I32, out_tag: Ptr, out_ok: Ptr) -> F64;
    // String table.
    fn pyib_str_table_init(data: Ptr, lengths: Ptr, count: I32) -> Void;
    fn pyib_str_new(data: Ptr, length: I32) -> F64;
    fn pyib_str_subclass(text: F64, class_index: I32) -> F64;
    fn pyib_str_type_id(value: F64) -> I32;
    fn pyib_instance_class(value: F64, tag: I32) -> F64;
    fn pyib_str_alloc(bytes: I32) -> Ptr;
    fn pyib_str_adopt(buffer: Ptr, length: I32) -> F64;

    // Comparison.
    fn pyib_string_eq(lhs: F64, rhs: F64) -> Bool;
    fn pyib_string_cmp(lhs: F64, rhs: F64) -> I32;
    fn pyib_str_char_count(id: F64) -> I32;
    fn pyib_str_char_at(subject: F64, index: I32) -> F64;
    // `s[start:end:step]`, CPython's character semantics; the `*_none` flags
    // mark omitted bounds and a zero step traps. runtime/strings.c.
    fn pyib_str_slice(subject: F64, start: F64, start_none: Bool, end: F64, end_none: Bool, step: F64, step_none: Bool) -> F64;

    // Methods.
    fn pyib_str_startswith(subject: F64, affix: F64) -> Bool;
    fn pyib_str_endswith(subject: F64, affix: F64) -> Bool;
    fn pyib_str_removeprefix(subject: F64, affix: F64) -> F64;
    fn pyib_str_removesuffix(subject: F64, affix: F64) -> F64;
    fn pyib_str_casefold(subject: F64) -> F64;
    fn pyib_str_isidentifier(subject: F64) -> F64;
    fn pyib_str_expandtabs(subject: F64, tabsize: I32) -> F64;
    fn pyib_str_translate(subject: F64, table: F64, table_tag: I32) -> F64;
    fn pyib_str_search_range(subject: F64, needle: F64, start: F64, end: F64, mode: I32) -> F64;
    fn pyib_str_lower(subject: F64) -> F64;
    fn pyib_str_upper(subject: F64) -> F64;
    fn pyib_str_title(subject: F64) -> F64;
    fn pyib_str_capitalize(subject: F64) -> F64;
    fn pyib_str_swapcase(subject: F64) -> F64;
    fn pyib_str_isalpha(subject: F64) -> F64;
    fn pyib_str_isdecimal(subject: F64) -> F64;
    fn pyib_str_isdigit(subject: F64) -> F64;
    fn pyib_str_isnumeric(subject: F64) -> F64;
    fn pyib_str_isalnum(subject: F64) -> F64;
    fn pyib_str_isspace(subject: F64) -> F64;
    fn pyib_str_islower(subject: F64) -> F64;
    fn pyib_str_isupper(subject: F64) -> F64;
    fn pyib_str_istitle(subject: F64) -> F64;
    fn pyib_str_isascii(subject: F64) -> F64;
    fn pyib_str_isprintable(subject: F64) -> F64;
    fn pyib_str_strip_ws(subject: F64, left: Bool, right: Bool) -> F64;
    fn pyib_str_strip_chars(subject: F64, chars: F64, left: Bool, right: Bool) -> F64;
    fn pyib_str_replace_count(subject: F64, from: F64, to: F64, limit: I32) -> F64;
    fn pyib_str_split_full(subject: F64, separator: F64, has_separator: Bool, limit: I32, reverse: Bool) -> F64;
    fn pyib_str_replace(subject: F64, from: F64, to: F64) -> F64;
    fn pyib_str_partition(subject: F64, sep: F64) -> F64;
    fn pyib_str_rpartition(subject: F64, sep: F64) -> F64;
    fn pyib_str_splitlines(subject: F64, keepends: Bool) -> F64;
    // `for line in f:` over a read-open file -- the snapshot split on
    // newlines, each newline kept on the line it ends.
    fn pyib_str_file_lines(subject: F64) -> F64;
    fn pyib_str_rsplit(subject: F64, separator: F64) -> F64;
    fn pyib_str_center(subject: F64, width: I32, has_pad: Bool, pad: F64) -> F64;
    fn pyib_str_ljust(subject: F64, width: I32, has_pad: Bool, pad: F64) -> F64;
    fn pyib_str_rjust(subject: F64, width: I32, has_pad: Bool, pad: F64) -> F64;
    fn pyib_str_zfill(subject: F64, width: I32) -> F64;
    fn pyib_str_count(subject: F64, needle: F64) -> F64;
    fn pyib_str_find(subject: F64, needle: F64) -> F64;
    fn pyib_str_concat(lhs: F64, rhs: F64) -> F64;
    fn pyib_str_repeat(subject: F64, count: I32) -> F64;
    fn pyib_str_from_number(value: F64) -> F64;
    // `"%f"` and `"%i"`/`"%d"` percent conversions. runtime/strings.c.
    fn pyib_str_percent_fixed(value: F64, precision: I32) -> F64;
    fn pyib_str_percent_int(value: F64) -> F64;
    fn pyib_str_percent_radix(value: F64, tag: I32, conv: I32, alt: I32) -> F64;
    fn pyib_str_format_value(value: F64, tag: I32, spec: Ptr, spec_len: I32, conversion: I32) -> F64;
    fn pyib_str_format(
        prefix: Ptr,
        prefix_len: I32,
        arg: F64,
        suffix: Ptr,
        suffix_len: I32,
    ) -> F64;
    // The two that cross into the list tables.
    fn pyib_str_split(subject: F64, separator: F64) -> F64;
    fn pyib_str_split_whitespace(subject: F64) -> F64;
    fn pyib_str_join(separator: F64, items: F64) -> F64;
    fn pyib_str_parse_number(subject: F64, want_int: Bool, out: Ptr) -> Bool;
    fn pyib_str_wellknown_init(none_id: I32, true_id: I32, false_id: I32) -> Void;
    fn pyib_str_of(value: F64, tag: I32) -> F64;

    // The operand stack left the frame the unit was sized, in either direction.
    // Not reachable from any Python source, like `pyib_trap_bad_id` beside them
    // in `trap.c`.
    fn pyib_trap_stack_overflow(unit: Ptr, slot: I32, capacity: I32) -> Void;
    fn pyib_trap_stack_underflow(unit: Ptr, slot: I32, capacity: I32) -> Void;

    // `math`. Only `factorial` needs the runtime: the rest are LLVM intrinsics
    // emitted inline, so they never appear here.
    fn pyib_math_factorial(n: F64) -> F64;

    // Files open for writing -- the one value pyib backs with a live OS
    // resource. Reading needs nothing here: it slurps the file and hands back
    // the contents as a string id.
    fn pyib_file_open_write(path: F64, append: I32) -> F64;
    fn pyib_file_write(file: F64, text: F64) -> F64;
    fn pyib_file_standard(descriptor: I32) -> F64;
    fn pyib_file_flush(file: F64) -> Void;
    fn pyib_file_fileno(file: F64) -> F64;
    fn pyib_file_isatty(file: F64) -> F64;
    fn pyib_file_writelines(file: F64, list: F64) -> Void;
    fn pyib_file_close(file: F64) -> Void;
    // Text-mode newline translation on a freshly read buffer.
    fn pyib_newline_translate(data: Ptr, length: I32) -> I32;

    // `csv` -- runtime/csv.c. The delimiter and quote character travel as
    // arguments so the C needs no change the day a dialect becomes expressible.
    fn pyib_csv_parse(text: F64, delim: I32, quote: I32) -> F64;
    fn pyib_csv_parse_lines(list: F64, delim: I32, quote: I32) -> F64;
    fn pyib_csv_rows_to_dicts(rows: F64) -> F64;
    fn pyib_csv_writer_new(file: F64) -> F64;
    fn pyib_csv_dictwriter_new(file: F64, fieldnames: F64) -> F64;
    fn pyib_csv_write_row(writer: F64, row: F64, delim: I32, quote: I32) -> Void;
    fn pyib_csv_write_rows(writer: F64, rows: F64, delim: I32, quote: I32) -> Void;
    fn pyib_csv_write_dict(writer: F64, row: F64, delim: I32, quote: I32) -> Void;

    // `json.loads` -- runtime/json.c. A negative `out_tag` is an error: -1 a
    // malformed document (ValueError), -2 a non-str argument (TypeError), and
    // `message` then holds the exception's text.
    fn pyib_json_loads(text: F64, text_tag: I32, out_tag: Ptr, message: Ptr) -> F64;
    fn pyib_json_dumps(value: F64, tag: I32, indent: F64, indent_tag: I32, sort_keys: F64, ensure_ascii: F64, separators: F64, separators_tag: I32, status: Ptr, message: Ptr) -> F64;

    // Regular expressions -- runtime/regex.c. `pyib_re_compile` mints a row a
    // `TAG_PATTERN` payload indexes; the three entry points mint a match row or
    // answer -1, which the emitter turns into `None`.
    fn pyib_capi_call(module: F64, module_tag: I32, name: F64, name_tag: I32, arguments: F64, arguments_tag: I32, out_tag: Ptr) -> F64;
    fn pyib_capi_call_keywords(module: F64, module_tag: I32, name: F64, name_tag: I32, arguments: F64, arguments_tag: I32, keywords: F64, keywords_tag: I32, out_tag: Ptr) -> F64;
    fn pyib_capi_call_numpy(module: F64, module_tag: I32, name: F64, name_tag: I32, arguments: F64, arguments_tag: I32, keywords: F64, keywords_tag: I32, out_tag: Ptr) -> F64;
    fn pyib_capi_call_numpy_typed(module: F64, module_tag: I32, name: F64, name_tag: I32, arguments: F64, arguments_tag: I32, keywords: F64, keywords_tag: I32, array_dtypes: F64, dtypes_tag: I32, out_tag: Ptr) -> F64;
    fn pyib_capi_scalar_operand(value: F64, tag: I32, out_tag: Ptr) -> F64;
    fn pyib_re_compile(pattern: F64, flags: I32) -> F64;
    fn pyib_re_search(pattern: F64, subject: F64) -> F64;
    fn pyib_re_match(pattern: F64, subject: F64) -> F64;
    fn pyib_re_fullmatch(pattern: F64, subject: F64) -> F64;
    fn pyib_re_pattern_source(pattern: F64) -> F64;
    fn pyib_re_group_count(pattern: F64) -> F64;
    fn pyib_re_group(match_id: F64, which: F64, is_name: I32) -> F64;
    fn pyib_re_start(match_id: F64, which: F64, is_name: I32) -> F64;
    fn pyib_re_end(match_id: F64, which: F64, is_name: I32) -> F64;
    fn pyib_re_groups(match_id: F64) -> F64;
    fn pyib_re_span(match_id: F64, which: F64, is_name: I32) -> F64;
    fn pyib_re_findall(pattern: F64, subject: F64) -> F64;
    fn pyib_re_sub(pattern: F64, repl: F64, subject: F64, count: I32) -> F64;
    fn pyib_re_subn(pattern: F64, repl: F64, subject: F64, count: I32) -> F64;
    fn pyib_re_split(pattern: F64, subject: F64, maxsplit: I32) -> F64;
    fn pyib_re_or_str_split(receiver: F64, receiver_tag: I32, sep: F64, sep_tag: I32, has_sep: Bool, limit: I32, has_limit: Bool) -> F64;
    fn pyib_re_escape(subject: F64) -> F64;
    fn pyib_csv_write_header(writer: F64, delim: I32, quote: I32) -> Void;

    // `urllib.parse` -- runtime/urllib.c. A `safe` id of zero means "no safe
    // argument", and each quoter applies its own default.
    fn pyib_url_quote(text: F64, safe: F64) -> F64;
    fn pyib_url_quote_plus(text: F64, safe: F64) -> F64;
    fn pyib_url_unquote(text: F64) -> F64;
    fn pyib_url_unquote_plus(text: F64) -> F64;
    fn pyib_url_parse_qsl(qs: F64, keep_blank_values: F64) -> F64;
    fn pyib_url_parse_qs(qs: F64, keep_blank_values: F64) -> F64;
    fn pyib_url_encode_pairs(items: F64) -> F64;

    // Frame regions. Only allocation sites the escape analysis proved local are
    // tracked, so the runtime frees exactly what it is handed and decides
    // nothing -- see DESIGN.md#memory.
    fn pyib_region_enter() -> I32;
    fn pyib_region_track(id: F64, tag: I32) -> Void;
    // A list whose elements the frame owns too, so the exit frees them first.
    // `escape::deep_owned` is the proof; DESIGN.md#memory's second open leak is why.
    fn pyib_region_track_deep(id: F64) -> Void;
    fn pyib_region_exit(mark: I32) -> Void;
    // Outside any region: the value a store is about to overwrite, when the
    // analysis proved the slot was its only name. See `rebind_reclaimable_locals`.
    fn pyib_release_value(id: F64, tag: I32) -> Void;

    // The collector -- DESIGN.md#memory Layer 2, in runtime/collect.c. Everything the
    // runtime cannot see for itself is registered from `main`: the module
    // globals, and the exception tables, which the generated module defines.
    // The object table used to be registered here too and is the runtime's own
    // now, so `collect.c` reads it directly. `root_push` spills a loop header's
    // live values immediately before `safepoint` decides whether to collect,
    // and only a module body's loop gets one -- see collect.c for why.
    // How an instance renders. The module registers a dispatch function here
    // because which class implements `__str__` is a compile-time fact, and
    // `print([a, b])` renders its elements inside the runtime.
    fn pyib_register_object_text(dispatch: Ptr) -> Void;
    fn pyib_register_exception_text(dispatch: Ptr) -> Void;
    fn pyib_exc_text_of(value: F64, repr: I32) -> F64;
    fn pyib_register_tuple_text(dispatch: Ptr) -> Void;
    fn pyib_register_tuple_str(dispatch: Ptr) -> Void;
    fn pyib_register_tuple_truth(dispatch: Ptr) -> Void;
    fn pyib_tuple_text_of(value: F64) -> F64;
    fn pyib_tuple_str_of(value: F64) -> F64;
    fn pyib_tuple_truth_of(value: F64) -> F64;
    fn pyib_register_object_eq(dispatch: Ptr) -> Void;
    fn pyib_register_object_hash_check(dispatch: Ptr) -> Void;
    fn pyib_register_object_hash(dispatch: Ptr) -> Void;
    fn pyib_value_hash(value: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_id(value: F64, tag: I32) -> F64;
    // An enum class's member tables, registered from `main` before any module
    // body runs. `class_index` is the `ClassInfo.index` an enum member packs in
    // its payload's high half; `names` are string ids, `values`/`tags` the
    // member values; `kind` is 0=Enum, 1=IntEnum, 2=StrEnum, 3=Flag, 4=IntFlag
    // and decides whether str() renders `Color.RED` or the bare value.
    // `DESIGN.md#enums` Stages 2-3 -- this is what lets the runtime printer and
    // `str()` render a member read out of a list, where the payload is no
    // longer a compile-time constant.
    fn pyib_register_enum(
        class_index: I32,
        class_text: Ptr,
        count: I32,
        names: Ptr,
        values: Ptr,
        tags: Ptr,
        kind: I32,
    ) -> Void;
    // A member *value* iterated or listed: itself for a declared member, one
    // single per set bit for a composite. Fresh list of packed `TAG_ENUM`
    // payloads; `DESIGN.md#enums` Stage 4.
    fn pyib_enum_members_of(value: F64) -> F64;
    // The value bits behind a member payload, or -1 for a non-member; and the
    // registered kind of its class. What runtime containment (`m in rw`) and
    // member-vs-number equality answer through when no constant exists.
    fn pyib_enum_mask_of(value: F64) -> F64;
    fn pyib_enum_kind_of(value: F64) -> I32;

    fn pyib_gc_init(global_values: Ptr, global_tags: Ptr, count: I32) -> Void;
    fn pyib_gc_note_object_allocation() -> Void;
    fn pyib_gc_register_exceptions(
        messages: Ptr,
        args: Ptr,
        causes: Ptr,
        next_id: Ptr,
        in_flight: Ptr,
        current: Ptr,
        codes: Ptr,
        gens: Ptr,
        links: Ptr,
        free_head: Ptr,
    ) -> Void;
    fn pyib_gc_register_exception_objects(objects: Ptr) -> Void;
    fn pyib_gc_register_environ(env_dict_index: Ptr) -> Void;
    // The function-defaults table, one packed tuple id per function index.
    fn pyib_gc_register_defaults(defaults: Ptr, count: I32) -> Void;
    // A suspended generator's locals, and what the sweep needs to hand an
    // unreachable one back. Pointers rather than tables because these belong to
    // the generated module and move as they grow, so what is handed over is the
    // address of each global; `slot_counts` is one entry per generator kind and
    // `kind_count` its length. The last three -- the generation column, the
    // free-list links and its head -- are the release path, and it has to agree
    // with `emit_release_gen_row`, which does the same thing in emitted code.
    fn pyib_gc_register_generators(
        values: Ptr,
        tags: Ptr,
        kinds: Ptr,
        done: Ptr,
        next_id: Ptr,
        slot_counts: Ptr,
        kind_count: I32,
        generations: Ptr,
        links: Ptr,
        free_head: Ptr,
    ) -> Void;
    fn pyib_gc_pin(value: F64, tag: I32) -> I32;
    fn pyib_gc_unpin(slot: I32) -> Void;
    fn pyib_gc_root_push(value: F64, tag: I32) -> Void;
    fn pyib_gc_roots_mark() -> I32;
    fn pyib_gc_roots_preserve() -> Void;
    fn pyib_gc_roots_restore(mark: I32) -> Void;
    fn pyib_gc_function_enter() -> I32;
    fn pyib_gc_function_leave(depth: I32) -> Void;
    fn pyib_gc_can_collect(module: Bool) -> Bool;
    fn pyib_gc_safepoint() -> Void;
    fn pyib_weakref_new(value: F64, tag: I32) -> F64;
    fn pyib_weakref_alive(ref_id: F64) -> Bool;
    fn pyib_weakref_get(ref_id: F64, out_tag: Ptr) -> F64;
    fn pyib_weakref_count_for(value: F64, tag: I32) -> F64;
    fn pyib_weakref_ids_for(value: F64, tag: I32) -> F64;

    // Printing and equality. Both recurse into container elements at runtime,
    // because an element's tag is not known while emitting.
    fn pyib_print_value(value: F64, tag: I32, repr: I32) -> Void;
    fn pyib_deep_equal(lhs: F64, lhs_tag: I32, rhs: F64, rhs_tag: I32) -> Bool;
    fn pyib_register_exception_state(state: Ptr) -> Void;

    // Container lifecycle. The tables themselves live in the runtime now, so
    // these are the only way a program gets an id.
    //
    // The five that mint one return `F64` rather than `I32`, and that is not
    // cosmetic: an id carries a generation above its index (DESIGN.md#memory Layer 1,
    // and the layout in pyib_rt.h), and the table is the only thing that knows
    // which. Handing back a bare index and letting the emitter widen it would
    // put the packing in the one place that must not get it wrong.
    fn pyib_list_new() -> F64;
    fn pyib_tuple_empty() -> F64;
    fn pyib_tuple_finish(value: F64) -> F64;
    fn pyib_tuple_from_iterable(value: F64, tag: I32) -> F64;
    // A list whose buffers are already big enough for `room` elements, still
    // empty. A sequence literal builds through this: `emit_build_sequence_value`
    // stores the elements in place and sets the length itself, which is what
    // takes the per-element `pyib_list_append` call out of a literal.
    fn pyib_list_new_reserved(room: I32) -> F64;
    fn pyib_tuple_new_reserved(room: I32) -> F64;
    fn pyib_tuple_subclass(value: F64, class_id: I32, specification: F64) -> F64;
    fn pyib_tuple_type_id(value: F64) -> I32;
    fn pyib_tuple_attr_value(value: F64, name: F64) -> F64;
    fn pyib_tuple_attr_tag(value: F64, name: F64) -> I32;
    fn pyib_dict_new() -> F64;
    // `dict(x)` -- runtime/builtins.c; a negative status raises, as `json.loads`.
    fn pyib_dict_from(value: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_str_encode_utf8(text: F64) -> F64;
    // The dynamic value protocol -- runtime/protocol.c.
    fn pyib_register_class_name(index: I32, module: Ptr, qualname: Ptr) -> Void;
    fn pyib_register_class_doc(index: I32, doc: Ptr) -> Void;
    fn pyib_class_meta_attr(value: F64, tag: I32, attr: I32, out_tag: Ptr) -> F64;
    fn pyib_object_default_repr(value: F64) -> F64;
    fn pyib_value_len(value: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_iter_list(value: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_iter_copy(value: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_iter_begin(value: F64, tag: I32, start: Ptr, end: Ptr, step: Ptr, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_iter_item(value: F64, tag: I32, at: F64, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_exc_match(exc: F64, cls: F64, cls_tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_register_callable_name(table: I32, index: I32, qualname: Ptr) -> Void;
    fn pyib_register_callable_meta(index: I32, module: Ptr, name: Ptr, qualname: Ptr, doc: Ptr) -> Void;
    fn pyib_callable_attr(value: F64, tag: I32, attr: I32, out_tag: Ptr) -> F64;
    fn pyib_register_object_index(dispatch: Ptr) -> Void;
    fn pyib_value_index(value: F64, tag: I32, allow_none: I32, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_unary(value: F64, tag: I32, op: I32, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_sum_check(items: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_order_check(items: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_min_check(items: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_max_check(items: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_tuple_of(value: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_join_check(items: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_kwargs_copy(mapping: F64, tag: I32, function: F64, status: Ptr, message: Ptr) -> F64;
    fn pyib_kwargs_take(copy: F64, key: F64, function: F64, mode: I32, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_kwargs_finish(copy: F64, tag: I32, function: F64, status: Ptr, message: Ptr) -> F64;
    fn pyib_dict_merge(dict: F64, source: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_register_class_slots(index: I32, count: I32, names: Ptr, order: Ptr) -> Void;
    fn pyib_object_getattr(value: F64, tag: I32, name: F64, name_tag: I32, has_default: I32, fallback: F64, fallback_tag: I32, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_object_setattr(object: F64, tag: I32, name: F64, name_tag: I32, value: F64, value_tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_object_hasattr(value: F64, tag: I32, name: F64, name_tag: I32) -> F64;
    fn pyib_clear_object_methods() -> Void;
    fn pyib_register_object_method(class_id: I32, name: Ptr, name_len: I32, thunk_index: I32) -> Void;
    fn pyib_object_dict(value: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_object_note_slot(object: F64, at: I32) -> Void;
    fn pyib_dict_base_init(object: F64) -> Void;
    fn pyib_list_base_init(object: F64) -> Void;
    fn pyib_object_base_truth(object: F64) -> F64;
    fn pyib_builtin_base_tag(value: F64, tag: I32) -> I32;
    fn pyib_math_isclose(a: F64, b: F64, rel_tol: F64, abs_tol: F64) -> F64;
    fn pyib_function_attr_set(function: F64, tag: I32, name: F64, value: F64, value_tag: I32) -> Void;
    fn pyib_function_attr_get(function: F64, tag: I32, name: F64, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_exc_class_name_value(code: I32) -> F64;
    fn pyib_value_round_operand(value: F64, tag: I32, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_delitem(container: F64, tag: I32, key: F64, key_tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_builtin_base_or_self(value: F64, tag: I32, out_tag: Ptr) -> F64;
    fn pyib_list_base_update(object: F64, source: F64, source_tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_list_base_for(value: F64, tag: I32, name: F64, status: Ptr, message: Ptr) -> F64;
    fn pyib_dict_base_update(object: F64, source: F64, source_tag: I32, keywords: F64, keywords_tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_setitem(container: F64, tag: I32, key: F64, key_tag: I32, value: F64, value_tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_dict_base_for(value: F64, tag: I32, name: F64, status: Ptr, message: Ptr) -> F64;
    fn pyib_args_take(tuple: F64, index: I32, out_tag: Ptr) -> F64;
    fn pyib_args_tuple(value: F64, tag: I32, function: F64, status: Ptr, message: Ptr) -> F64;
    fn pyib_args_rest(tuple: F64, from: I32) -> F64;
    fn pyib_args_count_check(tuple: F64, room: I32, limit: I32, explicit_count: I32, function: F64, status: Ptr, message: Ptr) -> F64;
    fn pyib_bind_check(tuple_tag: I32, dict_tag: I32, has_default: I32, kind: I32, function: F64, key: F64, status: Ptr, message: Ptr) -> F64;
    fn pyib_issubclass(cls: F64, tag: I32, base: F64, base_tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_contains(container: F64, tag: I32, needle: F64, needle_tag: I32, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_getitem(value: F64, tag: I32, index: F64, index_tag: I32, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_getslice(value: F64, tag: I32, start: F64, start_none: I32, end: F64, end_none: I32, step: F64, step_none: I32, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_contains_check(container: F64, tag: I32, needle: F64, needle_tag: I32, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_value_binary_fallback(lhs: F64, lhs_tag: I32, rhs: F64, rhs_tag: I32, op: I32, out_tag: Ptr, status: Ptr, message: Ptr) -> F64;
    fn pyib_bytes_from(value: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_numpy_scalar_index_check(id: F64, store: Bool, status: Ptr, message: Ptr) -> Void;
    fn pyib_value_array_compare(left: F64, left_tag: I32, right: F64, right_tag: I32, op: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_bytes_decode_utf8(bytes: F64, mode: I32, status: Ptr, message: Ptr) -> F64;
    // Such a status in a program with no exception handling: print, exit 1.
    fn pyib_fail_status(kind: I32, value_error: Ptr, value_error_length: I32, message: F64) -> Void;
    // A range's row, carrying start, end and step in three columns the module
    // reads back through the externs. It is the one row that owns no memory, so
    // there is no release -- see containers.c.
    fn pyib_range_new(start: F64, end: F64, step: F64) -> F64;
    fn pyib_slice_new(start: F64, start_tag: I32, stop: F64, stop_tag: I32, step: F64, step_tag: I32) -> F64;
    // `len(r)` of a range: the count of numbers its row would yield.
    fn pyib_range_length(id: F64) -> F64;
    fn pyib_list_reserve(id: F64, index: I32) -> Void;
    fn pyib_dict_reserve(id: F64, index: I32) -> Void;
    fn pyib_list_append(id: F64, value: F64, tag: I32) -> Void;
    // `xs[start:end] = ys`, the step-1 slice assignment `Inst::SetSlice`
    // lowers to. The bounds clamp in the runtime; the value is a list-or-tuple
    // id, whose elements are copied in.
    fn pyib_list_set_slice(id: F64, start: F64, start_none: Bool, end: F64, end_none: Bool, value: F64) -> Void;
    fn pyib_slots_new(count: I32) -> F64;
    fn pyib_slots_free_all() -> Void;
    // One instance: an object row and the attribute storage that goes with it.
    // The slot count is a compile-time constant of the class, so this is the
    // whole of construction -- it replaces a mint, a growth check and two
    // column stores the emitter used to build inline, back when the object
    // table was the generated module's.
    fn pyib_object_new(class_index: I32, slot_count: I32) -> F64;
    // Per-thread local storage and retained constructor arguments. Generated
    // local classes use this ABI; general threaded execution remains separate.
    fn pyib_runtime_enter() -> Void;
    fn pyib_runtime_leave() -> Void;
    fn pyib_thread_wait_all() -> Void;
    fn pyib_thread_get_ident() -> F64;
    fn pyib_thread_register_dispatch(dispatch: Ptr) -> Void;
    fn pyib_thread_start_new_thread(fn_val: F64, fn_tag: I32, args_val: F64, args_tag: I32) -> F64;
    fn pyib_time_sleep(seconds: F64) -> Void;
    fn pyib_thread_lock_new() -> F64;
    fn pyib_thread_lock_acquire(id: I32, blocking: I32, timeout: F64) -> I32;
    fn pyib_thread_lock_release(id: I32) -> I32;
    fn pyib_thread_lock_locked(id: I32) -> I32;
    fn pyib_thread_rlock_new() -> F64;
    fn pyib_thread_rlock_acquire(id: I32, blocking: I32, timeout: F64) -> I32;
    fn pyib_thread_rlock_release(id: I32) -> I32;
    fn pyib_thread_rlock_locked(id: I32) -> I32;
    fn pyib_exec_set_tls_mode() -> Void;
    fn pyib_exec_state() -> Ptr;
    fn pyib_local_new(class_index: I32, slot_count: I32, initialize: Ptr) -> F64;
    fn pyib_local_attrs(object: F64) -> F64;
    fn pyib_local_construct(object: F64) -> F64;
    fn pyib_local_bind(object: F64, arguments: F64) -> Void;
    fn pyib_object_storage(object: F64) -> F64;
    fn pyib_local_thread_clear() -> Void;
    fn pyib_objects_free_all() -> Void;
    fn pyib_list_count(id: F64, needle: F64, needle_tag: I32) -> F64;
    fn pyib_list_find(id: F64, needle: F64, needle_tag: I32) -> F64;
    fn pyib_list_find_range(id: F64, needle: F64, needle_tag: I32, start: F64, stop: F64) -> F64;
    fn pyib_dict_find(id: F64, key: F64, key_tag: I32) -> I32;
    fn pyib_dict_lookup(id: F64, key: F64, key_tag: I32, out_value: Ptr, out_tag: Ptr) -> I32;
    fn pyib_dict_pop_key(id: F64, key: F64, key_tag: I32, out_value: Ptr, out_tag: Ptr) -> I32;
    fn pyib_dict_store(id: F64, key: F64, key_tag: I32, value: F64, value_tag: I32) -> Void;
    // `update` merges one dict into another through `pyib_dict_store`, so the
    // insertion-order contract above holds. `setdefault` returns the entry's
    // payload and writes its tag through `*out_tag`, the same shape as `sum`.
    // `remove_at` drops one entry by index, shifting the columns, and treats an
    // out-of-range index -- the miss sentinel u32::MAX -- as a no-op.
    // Sets -- runtime/sets.c. A set is not a dict without values here: it is
    // CPython's slot table, so that iteration and printing come out in the order
    // CPython prints. `to_list` is how every walk reaches it, which is what
    // keeps a second iterator protocol out of codegen.
    fn pyib_set_new() -> F64;
    // A frozenset is the same set table with a row flag set; one tag, so every
    // set operation works unchanged. `frozenset_hash` is the content hash that
    // makes it usable as a dict key or a member of another set.
    fn pyib_frozenset_new() -> F64;
    fn pyib_frozenset_from_list(list: F64) -> F64;
    fn pyib_set_is_frozen(id: F64) -> Bool;
    fn pyib_frozenset_hash(id: F64) -> I32;
    fn pyib_set_add(id: F64, key: F64, tag: I32) -> Bool;
    fn pyib_set_contains(id: F64, key: F64, tag: I32) -> Bool;
    fn pyib_set_discard(id: F64, key: F64, tag: I32) -> Bool;
    fn pyib_set_length(id: F64) -> I32;
    fn pyib_set_clear(id: F64) -> Void;
    fn pyib_set_to_list(id: F64) -> F64;
    fn pyib_set_from_list(list: F64) -> F64;
    fn pyib_set_update(dst: F64, src: F64) -> Void;
    fn pyib_set_update_from_list(dst: F64, list: F64) -> Void;
    fn pyib_set_union(a: F64, b: F64) -> F64;
    fn pyib_set_intersection(a: F64, b: F64) -> F64;
    fn pyib_set_difference(a: F64, b: F64) -> F64;
    fn pyib_set_symmetric_difference(a: F64, b: F64) -> F64;
    fn pyib_set_issubset(a: F64, b: F64) -> Bool;
    fn pyib_set_equal(a: F64, b: F64) -> Bool;
    fn pyib_set_release(packed: F64) -> Void;
    fn pyib_set_free_all() -> Void;

    // The array table -- runtime/arrays.c. Every id is a packed row and so is
    // every count, because that is what a call site has in hand. Unlike every
    // other container here the *elements* never cross this boundary as pyib
    // values: they live in a dense C buffer, which is what an array is for, so
    // there is no `to_list` the way sets have one.
    fn pyib_array_new_shape(dtype: I32, ndim: I32, shape: Ptr) -> F64;
    fn pyib_array_reshape_shape(id: F64, ndim: I32, shape: Ptr) -> F64;
    fn pyib_array_index_tuple(id: F64, count: I32, indices: Ptr) -> F64;
    fn pyib_array_new(dtype: I32, ndim: I32, rows: F64, columns: F64) -> F64;
    // In runtime/array_bridge.c rather than arrays.c: it is the one operation
    // that needs both tables, and keeping it out of arrays.c is what lets that
    // file be compiled and checked against numpy on its own.
    fn pyib_array_from_list(list: F64) -> F64;
    fn pyib_numpy_dtype_code(value: F64, tag: I32, fallback: I32) -> I32;
    fn pyib_numpy_dtype(value: F64, tag: I32) -> F64;
    fn pyib_numpy_scalar_construct(kind: F64, value: F64, tag: I32) -> F64;
    fn pyib_numpy_dtype_attribute(value: F64, name: Ptr, tag: Ptr) -> F64;
    fn pyib_numpy_dtype_equal(lhs: F64, lhs_tag: I32, rhs: F64, rhs_tag: I32) -> Bool;
    fn pyib_numpy_dtype_text(value: F64, repr: Bool, out: Ptr, cap: I32) -> I32;
    fn pyib_numpy_array_operand(value: F64, tag: I32) -> F64;
    fn pyib_array_cast(id: F64, dtype: I32) -> F64;
    fn pyib_numpy_load(path: F64, status: Ptr) -> F64;
    fn pyib_safetensors_load(path: F64, status: Ptr) -> F64;
    fn pyib_numpy_set_fast_math(enabled: Bool) -> Void;
    fn pyib_array_unary_into(id: F64, op: I32, out: F64, mask: F64) -> F64;
    fn pyib_numpy_unary(value: F64, tag: I32, op: I32, out: F64, out_tag: I32, mask: F64, where_tag: I32) -> F64;
    fn pyib_numpy_join(values: F64, tag: I32, stack: Bool, axis: F64, axis_tag: I32, out: F64, out_tag: I32, dtype: F64, dtype_tag: I32, casting: F64, casting_tag: I32) -> F64;
    fn pyib_numpy_matmul(left: F64, left_tag: I32, right: F64, right_tag: I32, out: F64, out_tag: I32, dtype: F64, dtype_tag: I32, casting: F64, casting_tag: I32) -> F64;
    fn pyib_numpy_array(value: F64, tag: I32, dtype: F64, dtype_tag: I32) -> F64;
    fn pyib_numpy_full(shape: F64, shape_tag: I32, fill: F64, dtype: F64, dtype_tag: I32) -> F64;
    fn pyib_numpy_reshape(id: F64, shape: F64, tag: I32) -> F64;
    fn pyib_array_scalar_value(id: F64) -> F64;
    fn pyib_array_item_value(id: F64) -> F64;
    fn pyib_array_scalar_copy(id: F64) -> F64;
    fn pyib_array_scalar_element(id: F64, index: F64) -> F64;
    fn pyib_array_element_number(id: F64, index: F64) -> F64;
    fn pyib_numpy_scalar_number(value: F64, tag: I32) -> F64;
    fn pyib_numpy_scalar_index(id: F64, index: F64, tag: I32) -> F64;
    fn pyib_numpy_index_parts(id: F64, id_tag: I32, count: I32, slices: Ptr, values: Ptr, tags: Ptr) -> F64;
    fn pyib_numpy_scalar_set(id: F64, index: F64, tag: I32, value: F64, value_tag: I32) -> Void;
    fn pyib_numpy_binop_scalar(array: F64, value: F64, tag: I32, op: I32, left: Bool) -> F64;
    fn pyib_array_scalar_text(id: F64, repr: Bool, out: Ptr, cap: I32) -> I32;
    fn pyib_array_is_scalar(id: F64) -> Bool;
    fn pyib_array_zeros(count: F64) -> F64;
    fn pyib_array_ones(count: F64) -> F64;
    fn pyib_array_arange(start: F64, stop: F64, step: F64, dtype: I32) -> F64;
    fn pyib_array_linspace(start: F64, stop: F64, count: F64) -> F64;
    fn pyib_array_copy(id: F64) -> F64;
    // Views. Each shares the base's buffer, which is why `collect.c` marks
    // base-through-view and why `escape.rs` must treat a view's escape as its
    // base's.
    fn pyib_array_slice(id: F64, start: F64, stop: F64, step: F64) -> F64;
    fn pyib_array_row(id: F64, row: F64) -> F64;
    fn pyib_array_reshape(id: F64, ndim: I32, rows: F64, columns: F64) -> F64;
    fn pyib_array_transpose(id: F64) -> F64;
    fn pyib_array_binary_into(left: F64, right: F64, op: I32, out: F64, mask: F64) -> F64;
    fn pyib_numpy_binary(left: F64, left_tag: I32, right: F64, right_tag: I32, op: I32, out: F64, out_tag: I32, mask: F64, mask_tag: I32) -> F64;
    fn pyib_numpy_inplace(left: F64, left_tag: I32, right: F64, right_tag: I32, op: I32) -> F64;
    fn pyib_array_reduce(id: F64, op: I32, axis_count: I32, axes: Ptr, keepdims: Bool, dtype: I32, out: F64) -> F64;
    fn pyib_numpy_reduce(value: F64, tag: I32, op: I32, axis: F64, axis_tag: I32, keepdims: F64, keepdims_tag: I32, dtype: F64, dtype_tag: I32, out: F64, out_tag: I32) -> F64;
    fn pyib_dict_kind(dict: F64) -> I32;
    fn pyib_defaultdict_new(factory: F64, factory_tag: I32, src: F64, src_tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_defaultdict_factory(dict: F64, out_tag: Ptr) -> F64;
    fn pyib_dict_missing(dict: F64, key: F64, key_tag: I32, out_tag: Ptr) -> F64;
    fn pyib_counter_update(counter: F64, src: F64, tag: I32, sign: I32, status: Ptr, message: Ptr) -> Void;
    fn pyib_counter_new(src: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_counter_most_common(counter: F64, n: F64, n_tag: I32) -> F64;
    fn pyib_counter_total(counter: F64, out_tag: Ptr) -> F64;
    fn pyib_counter_elements(counter: F64) -> F64;
    fn pyib_ordereddict_new(src: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_ordereddict_move_to_end(dict: F64, key: F64, key_tag: I32, last: F64, status: Ptr, message: Ptr) -> Void;
    fn pyib_dict_copy(dict: F64) -> F64;
    fn pyib_ordered_base_init(object: F64) -> Void;
    fn pyib_kinded_base_init(object: F64, kind: I32) -> Void;
    fn pyib_dict_clear(dict: F64) -> Void;
    fn pyib_dict_fromkeys(items: F64, value: F64, tag: I32) -> F64;
    fn pyib_dict_popitem(dict: F64, last: F64, status: Ptr, message: Ptr) -> F64;
    fn pyib_collections_update(dict: F64, src: F64, tag: I32, sign: I32, status: Ptr, message: Ptr) -> Void;
    fn pyib_numpy_argsort(value: F64, tag: I32, axis: F64, axis_tag: I32) -> F64;
    fn pyib_numpy_round(value: F64, tag: I32, decimals: F64, decimals_tag: I32) -> F64;
    fn pyib_numpy_fancy_index(value: F64, index: F64, index_tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_array_tolist(id: F64, out_tag: Ptr) -> F64;
    fn pyib_numpy_index_operand(value: F64, tag: I32, out_tag: Ptr) -> F64;
    fn pyib_numpy_arg_reduce(value: F64, tag: I32, want_max: I32, axis: F64, axis_tag: I32, keepdims: F64, keepdims_tag: I32) -> F64;
    fn pyib_numpy_where(condition: F64, condition_tag: I32, x: F64, x_tag: I32, y: F64, y_tag: I32) -> F64;
    fn pyib_numpy_tril(value: F64, tag: I32, k: F64, k_tag: I32) -> F64;
    fn pyib_numpy_triu(value: F64, tag: I32, k: F64, k_tag: I32) -> F64;
    fn pyib_numpy_invert(value: F64, tag: I32) -> F64;
    fn pyib_numpy_logical(left: F64, left_tag: I32, right: F64, right_tag: I32, op: I32) -> F64;
    fn pyib_numpy_std(value: F64, tag: I32, axis: F64, axis_tag: I32, ddof: F64, ddof_tag: I32, keepdims: F64, keepdims_tag: I32) -> F64;
    fn pyib_numpy_full_value(shape: F64, shape_tag: I32, fill: F64, fill_tag: I32, dtype: F64, dtype_tag: I32) -> F64;
    fn pyib_numpy_full_like(value: F64, tag: I32, fill: F64, fill_tag: I32, dtype: F64, dtype_tag: I32) -> F64;
    fn pyib_numpy_transpose(value: F64, tag: I32, axes: F64, axes_tag: I32) -> F64;
    fn pyib_numpy_swapaxes(value: F64, tag: I32, first: F64, first_tag: I32, second: F64, second_tag: I32) -> F64;
    fn pyib_numpy_expand_dims(value: F64, tag: I32, axis: F64, axis_tag: I32) -> F64;
    fn pyib_numpy_squeeze(value: F64, tag: I32, axis: F64, axis_tag: I32) -> F64;
    fn pyib_numpy_broadcast_to(value: F64, tag: I32, target: F64, target_tag: I32) -> F64;
    fn pyib_numpy_isclose(left: F64, left_tag: I32, right: F64, right_tag: I32, rtol: F64, rtol_tag: I32,
        atol: F64, atol_tag: I32, equal_nan: F64, equal_nan_tag: I32, all: I32) -> F64;
    fn pyib_numpy_split(value: F64, tag: I32, sections: F64, sections_tag: I32, axis: F64, axis_tag: I32) -> F64;
    fn pyib_numpy_var(value: F64, tag: I32, axis: F64, axis_tag: I32, ddof: F64, ddof_tag: I32, keepdims: F64, keepdims_tag: I32) -> F64;
    fn pyib_array_binop(left: F64, right: F64, op: I32) -> F64;
    fn pyib_array_scale_add(array: F64, scale: F64, addend: F64) -> F64;
    fn pyib_array_unary(id: F64, op: I32) -> F64;
    fn pyib_array_get(id: F64, index: F64) -> F64;
    fn pyib_numpy_astype(value: F64, dtype: F64, tag: I32) -> F64;
    fn pyib_array_stride_at(id: F64, axis: I32) -> F64;
    fn pyib_array_itemsize(id: F64) -> F64;
    fn pyib_array_set(id: F64, index: F64, value: F64) -> Void;
    fn pyib_numpy_set_element(id: F64, index: F64, value: F64, tag: I32) -> Void;
    fn pyib_array_size(id: F64) -> F64;
    fn pyib_array_ndim(id: F64) -> I32;
    fn pyib_array_dtype(id: F64) -> I32;
    fn pyib_array_shape_at(id: F64, axis: I32) -> F64;
    fn pyib_array_sum(id: F64) -> F64;
    fn pyib_array_mean(id: F64) -> F64;
    fn pyib_array_extreme(id: F64, want_max: Bool) -> F64;
    fn pyib_array_is_truthy(id: F64) -> Bool;
    fn pyib_array_any(id: F64) -> Bool;
    fn pyib_array_all(id: F64) -> Bool;
    fn pyib_array_text(id: F64, out: Ptr, cap: I32) -> I32;
    fn pyib_array_release(packed: F64) -> Void;
    fn pyib_dict_update(dst: F64, src: F64) -> Void;
    fn pyib_dict_setdefault(id: F64, key: F64, key_tag: I32, default_value: F64, default_tag: I32, out_tag: Ptr) -> F64;
    fn pyib_dict_remove_at(id: F64, index: I32) -> Void;
    fn pyib_hash_value(value: F64, tag: I32) -> I32;
    fn pyib_value_cmp(lhs: F64, lhs_tag: I32, rhs: F64, rhs_tag: I32) -> I32;
    fn pyib_list_sort(id: F64) -> Void;
    fn pyib_list_reverse(id: F64) -> Void;
    fn pyib_list_sum(id: F64, out_tag: Ptr) -> F64;
    fn pyib_list_min_max(id: F64, want_max: Bool, out_tag: Ptr) -> F64;
    fn pyib_list_min_max_by(items: F64, keys: F64, want_max: Bool, out_tag: Ptr) -> F64;
    fn pyib_pair_min_max(a: F64, a_tag: I32, b: F64, b_tag: I32, want_max: Bool, out_tag: Ptr) -> F64;
    fn pyib_list_copy(id: F64, reverse: Bool) -> F64;
    // `xs * n`: a fresh list, the members repeated in order; negative n is empty.
    fn pyib_list_repeat(id: F64, count: I32) -> F64;
    fn pyib_tuple_repeat(value: F64, count: F64, tag: I32, status: Ptr) -> F64;
    // `xs + ys`: a fresh list, xs' members then ys'.
    fn pyib_list_concat(a: F64, b: F64) -> F64;
    fn pyib_list_imul(list: F64, count: F64) -> F64;
    fn pyib_list_iadd(a: F64, b: F64, tag: I32) -> F64;
    fn pyib_set_inplace(lhs: F64, rhs: F64, rhs_tag: I32, op: I32) -> F64;
    fn pyib_list_extend(list: F64, source: F64) -> Void;
    fn pyib_dict_keys_or_values(id: F64, want_keys: Bool) -> F64;
    fn pyib_dict_items(id: F64) -> F64;
    fn pyib_list_insert_at(id: F64, index: I32, value: F64, tag: I32) -> Void;
    fn pyib_list_delete_at(id: F64, index: I32) -> Void;
    fn pyib_list_free_all() -> Void;
    fn pyib_dict_free_all() -> Void;
    fn pyib_range_free_all() -> Void;
    fn pyib_complex_free_all() -> Void;
    fn pyib_mv_free_all() -> Void;
    fn pyib_mv_new(obj: F64, tag: I32, status: Ptr, message: Ptr) -> F64;
    fn pyib_mv_copy_list(mv: F64, status: Ptr, message: Ptr) -> F64;
    fn pyib_mv_release_view(mv: F64) -> Void;
    fn pyib_abc_register(abc: F64, abc_tag: I32, sub: F64, sub_tag: I32) -> F64;
    fn pyib_class_dict_merge(class_index: I32, dict_id: F64) -> Void;
    fn pyib_class_dict_get(class_index: I32, name: Ptr, len: I32, out_tag: Ptr) -> F64;
    fn pyib_class_dict_set(class_index: I32, name: Ptr, len: I32, val: F64, tag: I32) -> Void;

    // Complex arithmetic -- runtime/containers.c, *Complexes*. Every operation
    // that returns a complex returns a fresh row the caller's `dst` names.
    fn pyib_complex_new(re: F64, im: F64) -> F64;
    fn pyib_complex_add(a: F64, b: F64) -> F64;
    fn pyib_complex_sub(a: F64, b: F64) -> F64;
    fn pyib_complex_mul(a: F64, b: F64) -> F64;
    fn pyib_complex_div(a: F64, b: F64) -> F64;
    fn pyib_complex_neg(a: F64) -> F64;
    fn pyib_complex_pow_int(a: F64, n: I32) -> F64;
    // The same power, and `abs`, over parts the emitter carries unboxed --
    // see `unboxed_complexes`. The power reports its imaginary part through an
    // out-parameter, the way `pyib_pow_value` reports its tag.
    fn pyib_complex_pow_parts(re: F64, im: F64, n: I32, out_im: Ptr) -> F64;
    fn pyib_complex_abs_parts(re: F64, im: F64) -> F64;
    fn pyib_complex_abs(a: F64) -> F64;
    fn pyib_complex_real(a: F64) -> F64;
    fn pyib_complex_imag(a: F64) -> F64;
    fn pyib_complex_equal(a: F64, b: F64) -> Bool;
    fn pyib_complex_str(packed: F64) -> F64;

    // The P2 builtins -- runtime/builtins.c. Each is a loop or a format the
    // emitter used to have no form for, called with the value shape everything
    // else uses. The tag rides along where the answer depends on it, and `pow`
    // reports its result tag through an out-parameter like `pyib_list_sum`.
    fn pyib_sorted(id: F64) -> F64;
    // `sorted(xs, key=f, reverse=r)`: the keys arrive as a parallel list the
    // emitted loop built; the comparison is over keys, stable, reversed after.
    fn pyib_sorted_by(items: F64, keys: F64, reverse: I32) -> F64;
    fn pyib_any_all(id: F64, want_all: Bool) -> F64;
    fn pyib_round_value(value: F64, ndigits: F64, ndigits_some: I32) -> F64;
    fn pyib_shift_value(value: F64, count: F64, right: Bool) -> F64;
    fn pyib_pow_value(a: F64, a_tag: I32, b: F64, b_tag: I32, out_tag: Ptr) -> F64;
    fn pyib_divmod_value(a: F64, a_tag: I32, b: F64, b_tag: I32) -> F64;
    fn pyib_enumerate(id: F64) -> F64;
    // An unsettled iterable materialised into a fresh list, by runtime tag.
    fn pyib_iterable_to_list(value: F64, tag: I32) -> F64;
    // The same, minus the copy when the value already is a list -- every
    // walker but `map` and a keyed `sorted` only reads what it walks.
    fn pyib_iterable_borrow(value: F64, tag: I32) -> F64;
    fn pyib_zip2(lhs: F64, rhs: F64) -> F64;
    fn pyib_repr_of(value: F64, tag: I32) -> F64;
    fn pyib_class_is(value: F64, tag: I32, class_payload: F64) -> F64;
    fn pyib_isinstance(value: F64, tag: I32, cls: F64, cls_tag: I32) -> F64;
    fn pyib_builtin_type_attr(class_payload: F64, attribute: I32) -> F64;
    fn pyib_builtin_str(value: F64, tag: I32) -> F64;
    fn pyib_hex_value(value: F64) -> F64;
    fn pyib_hex_tagged(value: F64, tag: I32) -> F64;
    fn pyib_abs_tagged(value: F64, tag: I32, out_tag: Ptr) -> F64;
    fn pyib_int_convert(value: F64, tag: I32, has_base: I32, base_val: F64, base_tag: I32, out_tag: Ptr, out_status: Ptr, out_message: Ptr) -> F64;
    fn pyib_int_bitwise_checked(lhs: F64, lhs_tag: I32, rhs: F64, rhs_tag: I32, op: I32, out_tag: Ptr, out_status: Ptr) -> F64;
    fn pyib_str_ord(id: F64) -> F64;
    fn pyib_char_checked(value: F64, tag: I32, chr: I32, error: Ptr) -> F64;
    fn pyib_path_read_bytes(path: F64, error: Ptr) -> F64;
    fn pyib_str_chr(value: F64) -> F64;

    // `tkinter` -- runtime/tcl.c. One Tcl interpreter per process; a widget is
    // a path name (`.`, `.w0`) held in a Tcl-owned string. `DESIGN.md#tkinter` Stage 1
    // `pyib_register_callback` is Stage 3: the generated `main` registers each
    // plain function's address so a Tcl button press can call it without going
    // through `CallValue`'s per-site switch. `DESIGN.md#tkinter`.
    fn pyib_tcl_init() -> Void;
    fn pyib_tcl_eval(text: Ptr, length: I32) -> Void;
    fn pyib_tcl_result() -> F64;
    fn pyib_tcl_new() -> F64;
    fn pyib_register_trace_dispatch(dispatch: Ptr) -> Void;
    fn pyib_tk_new() -> F64;
    fn pyib_label_new(parent: F64, options: F64) -> F64;
    fn pyib_button_new(parent: F64, options: F64) -> F64;
    fn pyib_frame_new(parent: F64, options: F64) -> F64;
    fn pyib_widget_pack(widget: F64) -> Void;
    fn pyib_widget_grid(widget: F64) -> Void;
    fn pyib_widget_invoke(widget: F64) -> Void;
    fn pyib_widget_destroy(widget: F64) -> Void;
    fn pyib_register_callback(index: I32, func: Ptr) -> Void;
    fn pyib_var_new(value: F64, tag: I32, has_master: Bool) -> F64;
    fn pyib_var_get(var: F64) -> F64;
    fn pyib_var_set(var: F64, value: F64, tag: I32) -> Void;
    fn pyib_entry_new(parent: F64, options: F64) -> F64;
    fn pyib_entry_get(entry: F64) -> F64;
    fn pyib_checkbutton_new(parent: F64, options: F64) -> F64;
    fn pyib_radiobutton_new(parent: F64, options: F64) -> F64;
    fn pyib_scale_new(parent: F64, options: F64) -> F64;
    fn pyib_listbox_new(parent: F64, options: F64) -> F64;
    fn pyib_scrollbar_new(parent: F64, options: F64) -> F64;
    fn pyib_toplevel_new(parent: F64, options: F64) -> F64;
    fn pyib_text_new(parent: F64, options: F64) -> F64;
    fn pyib_canvas_new(parent: F64, options: F64) -> F64;
    fn pyib_menu_new(parent: F64, options: F64) -> F64;
    fn pyib_menubutton_new(parent: F64, options: F64) -> F64;
    fn pyib_message_new(parent: F64, options: F64) -> F64;
    fn pyib_labelframe_new(parent: F64, options: F64) -> F64;
    fn pyib_panedwindow_new(parent: F64, options: F64) -> F64;
    fn pyib_spinbox_new(parent: F64, options: F64) -> F64;
    fn pyib_optionmenu_new(parent: F64, variable: F64, init_value: F64, init_tag: I32, rest: F64) -> F64;
    fn pyib_tk_mainloop(widget: F64) -> Void;
    fn pyib_widget_path(widget: F64) -> F64;
    // pack/grid/place with options
    fn pyib_widget_pack_opts(widget: F64, options: F64) -> Void;
    fn pyib_widget_grid_opts(widget: F64, options: F64) -> Void;
    fn pyib_widget_place(widget: F64, options: F64) -> Void;
    fn pyib_widget_pack_forget(widget: F64) -> Void;
    fn pyib_widget_grid_forget(widget: F64) -> Void;
    fn pyib_widget_place_forget(widget: F64) -> Void;
    // widget introspection
    fn pyib_widget_cget(widget: F64, key: F64) -> F64;
    fn pyib_widget_configure(widget: F64, options: F64) -> Void;
    fn pyib_widget_winfo_width(widget: F64) -> F64;
    fn pyib_widget_winfo_height(widget: F64) -> F64;
    // Entry methods
    fn pyib_entry_insert(entry: F64, index: F64, index_tag: I32, text: F64) -> Void;
    fn pyib_entry_delete(entry: F64, start: F64, start_tag: I32, end: F64, end_tag: I32, has_end: I32) -> Void;
    fn pyib_entry_icursor(entry: F64, index: F64, tag: I32) -> Void;
    // Text methods
    fn pyib_text_insert(widget: F64, index: F64, index_tag: I32, text: F64) -> Void;
    fn pyib_text_delete(widget: F64, start: F64, start_tag: I32, end: F64, end_tag: I32, has_end: I32) -> Void;
    fn pyib_text_get(widget: F64, start: F64, end: F64) -> F64;
    fn pyib_text_see(widget: F64, index: F64, tag: I32) -> Void;
    // Listbox methods
    fn pyib_listbox_insert(widget: F64, index: F64, index_tag: I32, text: F64) -> Void;
    fn pyib_listbox_delete(widget: F64, start: F64, start_tag: I32, end: F64, end_tag: I32, has_end: I32) -> Void;
    fn pyib_listbox_get(widget: F64, index: F64, tag: I32) -> F64;
    fn pyib_listbox_curselection(widget: F64) -> F64;
    fn pyib_listbox_size(widget: F64) -> F64;
    // Canvas methods
    fn pyib_canvas_create_line(widget: F64, x1: F64, y1: F64, x2: F64, y2: F64) -> F64;
    fn pyib_canvas_create_rectangle(widget: F64, x1: F64, y1: F64, x2: F64, y2: F64) -> F64;
    fn pyib_canvas_create_oval(widget: F64, x1: F64, y1: F64, x2: F64, y2: F64) -> F64;
    fn pyib_canvas_create_text(widget: F64, x: F64, y: F64, text: F64) -> F64;
    fn pyib_canvas_coords(widget: F64, item: F64) -> F64;
    fn pyib_canvas_move(widget: F64, item: F64, dx: F64, dy: F64) -> Void;
    fn pyib_canvas_delete(widget: F64, tag: F64) -> Void;
    // Menu methods
    fn pyib_menu_add_command(widget: F64, options: F64) -> Void;
    fn pyib_menu_add_cascade(widget: F64, options: F64) -> Void;
    fn pyib_menu_add_separator(widget: F64) -> Void;
    // Scale
    fn pyib_scale_get(widget: F64) -> F64;
    fn pyib_scale_set(widget: F64, value: F64) -> Void;
    // Wm
    fn pyib_wm_title(widget: F64, title: F64) -> Void;
    fn pyib_wm_geometry(widget: F64, geom: F64) -> Void;
    fn pyib_wm_minsize(widget: F64, w: F64, h: F64) -> Void;
    fn pyib_wm_maxsize(widget: F64, w: F64, h: F64) -> Void;
    fn pyib_wm_resizable(widget: F64, w: I32, h: I32) -> Void;
    fn pyib_wm_withdraw(widget: F64) -> Void;
    fn pyib_wm_deiconify(widget: F64) -> Void;
    fn pyib_wm_overrideredirect(widget: F64, flag: I32) -> Void;
    fn pyib_wm_protocol(widget: F64, name: F64, cb_value: F64, cb_tag: I32) -> Void;
    // after/bind/trace
    fn pyib_after(widget: F64, ms: I32, cb_value: F64, cb_tag: I32) -> F64;
    fn pyib_after_cancel(widget: F64, id: F64) -> Void;
    fn pyib_bind(widget: F64, seq: F64, cb_value: F64, cb_tag: I32) -> Void;
    fn pyib_unbind(widget: F64, seq: F64) -> Void;
    fn pyib_var_trace_add(var: F64, mode: F64, mode_tag: I32, cb_value: F64, cb_tag: I32) -> F64;
    fn pyib_var_trace_info(var: F64) -> F64;
    fn pyib_var_trace_remove(var: F64, mode: F64, mode_tag: I32, command: F64, command_tag: I32) -> Void;
    fn pyib_tk_getboolean(value: F64, tag: I32) -> Bool;
    fn pyib_tk_getint(value: F64, tag: I32) -> F64;
    fn pyib_tk_getdouble(value: F64, tag: I32) -> F64;
    fn pyib_tk_update() -> Void;
    fn pyib_tk_update_idletasks() -> Void;
    fn pyib_after_idle(cb_value: F64, cb_tag: I32) -> Void;
    fn pyib_wm_transient(widget: F64, master: F64) -> Void;
    fn pyib_wm_iconify(widget: F64) -> Void;
    fn pyib_wm_state(widget: F64) -> F64;
    fn pyib_wm_attributes(widget: F64, options: F64) -> Void;
    fn pyib_winfo_toplevel(widget: F64) -> F64;
    fn pyib_winfo_children(widget: F64) -> F64;
    fn pyib_winfo_class(widget: F64) -> F64;
    fn pyib_winfo_exists(widget: F64) -> Bool;
    fn pyib_winfo_ismapped(widget: F64) -> Bool;
    fn pyib_winfo_x(widget: F64) -> F64;
    fn pyib_winfo_y(widget: F64) -> F64;
    fn pyib_winfo_rootx(widget: F64) -> F64;
    fn pyib_winfo_rooty(widget: F64) -> F64;
    fn pyib_widget_lift(widget: F64) -> Void;
    fn pyib_widget_lower(widget: F64) -> Void;
    fn pyib_clipboard_clear() -> Void;
    fn pyib_clipboard_append(text: F64) -> Void;
    fn pyib_clipboard_get() -> F64;
    fn pyib_bell() -> Void;
    fn pyib_photoimage_new(options: F64) -> F64;
    fn pyib_bitmapimage_new(options: F64) -> F64;
    fn pyib_image_width(image: F64) -> F64;
    fn pyib_image_height(image: F64) -> F64;
    fn pyib_image_type(image: F64) -> F64;
    fn pyib_ttk_new(parent: F64, class_str: F64, options: F64) -> F64;
    fn pyib_ttk_style_new(dummy: F64) -> F64;
    fn pyib_ttk_style_configure(style: F64, options: F64) -> Void;
    fn pyib_ttk_style_map(style: F64, options: F64) -> Void;
    fn pyib_ttk_style_lookup(style: F64, name: F64, opt: F64) -> F64;
    fn pyib_ttk_theme_use(style: F64, name: F64) -> F64;
    fn pyib_ttk_theme_names(style: F64) -> F64;
    fn pyib_scrolledtext_new(parent: F64, options: F64) -> F64;
    fn pyib_tk_font_new(options: F64) -> F64;
    fn pyib_tk_font_families() -> F64;
    fn pyib_tk_font_names() -> F64;
    fn pyib_tk_dialog_file_open(options: F64) -> F64;
    fn pyib_tk_dialog_file_save(options: F64) -> F64;
    fn pyib_tk_dialog_dir(options: F64) -> F64;
    fn pyib_tk_dialog_color(options: F64) -> F64;
    fn pyib_tk_dialog_messagebox(options: F64) -> F64;
    fn pyib_widget_call(widget: F64, method: F64, args: F64) -> F64;
    // random -- runtime/random.c
    fn pyib_random_seed(value: F64, tag: I32, has_value: I32) -> Void;
    fn pyib_random_random() -> F64;
    fn pyib_random_uniform(a: F64, b: F64) -> F64;
    fn pyib_random_randint(a: F64, a_tag: I32, b: F64, b_tag: I32) -> F64;
    fn pyib_random_randrange(start: F64, stop: F64, step: F64, has_stop: I32, has_step: I32) -> F64;
    fn pyib_random_choice(seq: F64, out_tag: Ptr) -> F64;
    fn pyib_random_shuffle(seq: F64) -> Void;
    fn pyib_random_sample(seq: F64, k: I32) -> F64;
    fn pyib_random_getrandbits(k: I32) -> F64;

    // readline -- runtime/readline.c. Strings cross as pyib string ids; the
    // `Ptr` parameters are out-slots the runtime stores a tag into (a completer
    // getter answers `function or None`, so a bare tag will not do). Every
    // function exists even in a build without readline, where it is an inert
    // stub -- `input()`'s fgets fallback is what keeps working there.
    fn pyib_rl_register_callback(index: I32, func: Ptr) -> Void;
    fn pyib_rl_parse_and_bind(text: F64) -> Void;
    fn pyib_rl_insert_text(text: F64) -> Void;
    fn pyib_rl_get_line_buffer() -> F64;
    fn pyib_rl_read_init_file(filename: F64, has_file: I32) -> Void;
    fn pyib_rl_redisplay() -> Void;
    fn pyib_rl_add_history(line: F64) -> Void;
    fn pyib_rl_clear_history() -> Void;
    fn pyib_rl_get_current_history_length() -> F64;
    fn pyib_rl_get_history_length() -> F64;
    fn pyib_rl_set_history_length(length: F64) -> Void;
    fn pyib_rl_set_auto_history(enabled: I32) -> Void;
    fn pyib_rl_get_history_item(index: F64, out_tag: Ptr) -> F64;
    fn pyib_rl_remove_history_item(position: F64) -> Void;
    fn pyib_rl_replace_history_item(position: F64, line: F64) -> Void;
    fn pyib_rl_read_history_file(filename: F64, has_file: I32) -> Void;
    fn pyib_rl_write_history_file(filename: F64, has_file: I32) -> Void;
    fn pyib_rl_append_history_file(nelements: F64, filename: F64, has_file: I32) -> Void;
    fn pyib_rl_set_completer(func: F64, tag: I32) -> Void;
    fn pyib_rl_get_completer(out_tag: Ptr) -> F64;
    fn pyib_rl_get_completer_delims() -> F64;
    fn pyib_rl_set_completer_delims(text: F64) -> Void;
    fn pyib_rl_get_begidx() -> F64;
    fn pyib_rl_get_endidx() -> F64;
    fn pyib_rl_get_completion_type() -> F64;
    fn pyib_rl_set_startup_hook(func: F64, tag: I32) -> Void;
    fn pyib_rl_set_pre_input_hook(func: F64, tag: I32) -> Void;

    // `input(prompt)` -- runtime/readline.c. Returns the line's string id and
    // clears `*out_ok` at end of file, which the emitter raises as EOFError.
    fn pyib_input(prompt: F64, prompt_tag: I32, out_ok: Ptr) -> F64;

    // `os.uname`, `os.times`, `os.getloadavg` -- runtime/os.c. Each fills a C
    // struct (`struct utsname`, `struct tms`) or a bare buffer, builds the
    // result tuple in the list tables, and returns its id; the emitter tags it
    // `TAG_TUPLE`. Traps on failure, since pyib has no `OSError`.
    fn pyib_os_uname() -> F64;
    fn pyib_os_times() -> F64;
    fn pyib_os_getloadavg() -> F64;
    fn pyib_os_listdir(path: F64) -> F64;
    fn pyib_os_get_exec_path() -> F64;
    fn pyib_os_strerror(code: I32) -> F64;
    fn pyib_os_getlogin() -> F64;
    fn pyib_os_cpu_count() -> F64;
    fn pyib_errno_errorcode() -> F64;
    fn pyib_errno_value(name: Ptr, found: Ptr) -> I32;
    fn pyib_posix_const(name: Ptr, found: Ptr) -> I32;
    fn pyib_posix_open(path: F64, flags: I32, mode: I32, out_errno: Ptr) -> I32;
    fn pyib_posix_read(fd: I32, n: I32, out_errno: Ptr) -> F64;
    fn pyib_posix_write(fd: I32, data: F64, data_tag: I32, out_errno: Ptr) -> I32;
    fn pyib_posix_close(fd: I32, out_errno: Ptr) -> I32;
    fn pyib_posix_lseek(fd: I32, offset: F64, whence: I32, out_errno: Ptr) -> F64;
    fn pyib_posix_dup(fd: I32, out_errno: Ptr) -> I32;
    fn pyib_posix_dup2(fd: I32, fd2: I32, out_errno: Ptr) -> I32;
    fn pyib_posix_pipe(out_errno: Ptr) -> F64;
    fn pyib_posix_isatty(fd: I32) -> I32;
    fn pyib_posix_ftruncate(fd: I32, length: F64, out_errno: Ptr) -> I32;
    fn pyib_posix_fsync(fd: I32, out_errno: Ptr) -> I32;
    fn pyib_posix_umask(mask: I32) -> I32;
    fn pyib_posix_fork(out_errno: Ptr) -> I32;
    fn pyib_posix_waitpid(pid: I32, options: I32, out_errno: Ptr) -> F64;
    fn pyib_posix_exit(status: I32) -> Void;
    fn pyib_posix_kill(pid: I32, sig: I32, out_errno: Ptr) -> I32;
    fn pyib_posix_getpgrp() -> I32;
    fn pyib_posix_setsid(out_errno: Ptr) -> I32;
    fn pyib_posix_wifexited(status: I32) -> I32;
    fn pyib_posix_wexitstatus(status: I32) -> I32;
    fn pyib_posix_wifsignaled(status: I32) -> I32;
    fn pyib_posix_wtermsig(status: I32) -> I32;
    fn pyib_posix_stat_tuple(path: F64, follow_symlinks: I32, fd: I32, is_fd: I32, out_errno: Ptr) -> F64;
    fn pyib_posix_putenv(key: F64, val: F64, out_errno: Ptr) -> I32;
    fn pyib_posix_unsetenv(key: F64, out_errno: Ptr) -> I32;
    fn pyib_posix_execv(path: F64, args: F64, args_tag: I32, use_path: I32, env: F64, has_env: I32, out_errno: Ptr) -> I32;
    fn pyib_posix_scandir_entries(path: F64, out_errno: Ptr) -> F64;
    fn pyib_fcntl_const(name: Ptr, found: Ptr) -> I32;
    fn pyib_fcntl_int(fd: I32, cmd: I32, arg: I32, out_errno: Ptr) -> I32;
    fn pyib_fcntl_buf(fd: I32, req: F64, buf: F64, buf_tag: I32, is_ioctl: I32, mutate_flag: I32, out_errno: Ptr, out_tag: Ptr) -> F64;
    fn pyib_ioctl_int(fd: I32, req: F64, arg: I32, out_errno: Ptr) -> I32;
    fn pyib_fcntl_flock(fd: I32, op: I32, out_errno: Ptr) -> I32;
    fn pyib_fcntl_lockf(fd: I32, cmd: I32, length: F64, start: F64, whence: I32, out_errno: Ptr) -> I32;
    fn pyib_signal_const(name: Ptr, found: Ptr) -> I32;
    fn pyib_signal_getsignal(sig: I32, out_errno: Ptr, out_kind: Ptr) -> I32;
    fn pyib_signal_set_simple(sig: I32, handler_code: I32, out_errno: Ptr, out_prev_kind: Ptr) -> I32;
    fn pyib_signal_raise(sig: I32, out_errno: Ptr) -> I32;
    fn pyib_signal_alarm(seconds: I32) -> I32;
    fn pyib_signal_pause() -> I32;
    fn pyib_signal_strsignal(sig: I32, found: Ptr) -> F64;
    fn pyib_signal_valid_signals() -> F64;
    fn pyib_mmap_const(name: Ptr, found: Ptr) -> I32;
    fn pyib_mmap_open(fileno: I32, length: F64, flags: I32, prot: I32, access: I32, offset: F64, out_errno: Ptr) -> I32;
    fn pyib_mmap_close(id: I32, out_errno: Ptr) -> I32;
    fn pyib_mmap_is_closed(id: I32) -> I32;
    fn pyib_mmap_len(id: I32) -> F64;
    fn pyib_mmap_size(id: I32, out_errno: Ptr) -> F64;
    fn pyib_mmap_read(id: I32, offset: F64, n: F64, out_errno: Ptr) -> F64;
    fn pyib_mmap_write(id: I32, offset: F64, data_id: F64, data_tag: I32, out_errno: Ptr) -> I32;
    fn pyib_mmap_get_byte(id: I32, index: F64, out_errno: Ptr) -> I32;
    fn pyib_mmap_set_byte(id: I32, index: F64, value: I32, out_errno: Ptr) -> I32;
    fn pyib_mmap_move(id: I32, dest: F64, src: F64, count: F64, out_errno: Ptr) -> I32;
    fn pyib_mmap_find(id: I32, needle_id: F64, needle_tag: I32, start: F64, end: F64, reverse: I32, out_errno: Ptr) -> F64;
    fn pyib_mmap_flush(id: I32, offset: F64, size: F64, out_errno: Ptr) -> I32;
    fn pyib_mmap_resize(id: I32, newsize: F64, out_errno: Ptr) -> I32;
    fn pyib_struct_calcsize(fmt_id: F64) -> F64;
    fn pyib_struct_pack(fmt_id: F64, args_id: F64) -> F64;
    fn pyib_struct_pack_into(fmt_id: F64, buf_id: F64, buf_tag: I32, offset_f: F64, args_id: F64) -> F64;
    fn pyib_struct_unpack_from(fmt_id: F64, buf_id: F64, buf_tag: I32, offset_f: F64, exact: I32) -> F64;
    fn pyib_struct_iter_unpack(fmt_id: F64, buf_id: F64, buf_tag: I32) -> F64;
    fn pyib_zlib_version() -> F64;
    fn pyib_zlib_adler32(data: F64, data_tag: I32, value_f: F64) -> F64;
    fn pyib_zlib_crc32(data: F64, data_tag: I32, value_f: F64) -> F64;
    fn pyib_zlib_compress(data: F64, data_tag: I32, level_f: F64, wbits_f: F64) -> F64;
    fn pyib_zlib_decompress(data: F64, data_tag: I32, wbits_f: F64) -> F64;
    fn pyib_zlib_compressobj_new(level_f: F64, method_f: F64, wbits_f: F64, memlevel_f: F64, strategy_f: F64, zdict: F64, zdict_tag: I32) -> F64;
    fn pyib_zlib_compressobj_compress(handle_f: F64, data: F64, data_tag: I32) -> F64;
    fn pyib_zlib_compressobj_flush(handle_f: F64, mode_f: F64) -> F64;
    fn pyib_zlib_decompressobj_new(wbits_f: F64, zdict: F64, zdict_tag: I32) -> F64;
    fn pyib_zlib_decompressobj_decompress(handle_f: F64, data: F64, data_tag: I32, max_len_f: F64) -> F64;
    fn pyib_zlib_decompressobj_flush(handle_f: F64) -> F64;
    fn pyib_zlib_obj_free(handle_f: F64) -> Void;
    fn pyib_hash_new(name_id: F64, data: F64, data_tag: I32, digest_size_f: F64, key: F64, key_tag: I32, salt: F64, salt_tag: I32, person: F64, person_tag: I32) -> F64;
    fn pyib_hash_update(handle_f: F64, data: F64, data_tag: I32) -> F64;
    fn pyib_hash_digest(handle_f: F64) -> F64;
    fn pyib_hash_copy(handle_f: F64) -> F64;
    fn pyib_hash_info(handle_f: F64) -> F64;
    fn pyib_hash_pbkdf2_hmac(name_id: F64, password: F64, pw_tag: I32, salt: F64, salt_tag: I32, iterations_f: F64, dklen_f: F64) -> F64;
    fn pyib_sqlite_version() -> F64;
    fn pyib_sqlite_open(path_id: F64) -> F64;
    fn pyib_sqlite_close(handle_f: F64) -> F64;
    fn pyib_sqlite_in_transaction(handle_f: F64) -> F64;
    fn pyib_sqlite_total_changes(handle_f: F64) -> F64;
    fn pyib_sqlite_exec_script(handle_f: F64, sql_id: F64) -> F64;
    fn pyib_sqlite_query(handle_f: F64, sql_id: F64, params: F64, params_tag: I32) -> F64;
    fn pyib_posix_urandom(n_f: F64) -> F64;
    fn pyib_random_getstate() -> F64;
    fn pyib_random_setstate(lo_f: F64, hi_f: F64) -> Void;
    fn pyib_socket_const(name_id: F64) -> F64;
    fn pyib_socket_create(family_f: F64, type_f: F64, proto_f: F64) -> F64;
    fn pyib_socket_socketpair(family_f: F64, type_f: F64, proto_f: F64) -> F64;
    fn pyib_socket_close(fd_f: F64) -> F64;
    fn pyib_socket_shutdown(fd_f: F64, how_f: F64) -> F64;
    fn pyib_socket_bind(fd_f: F64, family_f: F64, addr: F64, addr_tag: I32) -> F64;
    fn pyib_socket_listen(fd_f: F64, backlog_f: F64) -> F64;
    fn pyib_socket_accept(fd_f: F64, family_f: F64, timeout_f: F64) -> F64;
    fn pyib_socket_connect(fd_f: F64, family_f: F64, addr: F64, addr_tag: I32, timeout_f: F64) -> F64;
    fn pyib_socket_send(fd_f: F64, data: F64, data_tag: I32, flags_f: F64, timeout_f: F64) -> F64;
    fn pyib_socket_sendto(fd_f: F64, data: F64, data_tag: I32, flags_f: F64, family_f: F64, addr: F64, addr_tag: I32, timeout_f: F64) -> F64;
    fn pyib_socket_recv(fd_f: F64, bufsize_f: F64, flags_f: F64, timeout_f: F64) -> F64;
    fn pyib_socket_recvfrom(fd_f: F64, bufsize_f: F64, flags_f: F64, family_f: F64, timeout_f: F64) -> F64;
    fn pyib_socket_getsockname(fd_f: F64, family_f: F64) -> F64;
    fn pyib_socket_getpeername(fd_f: F64, family_f: F64) -> F64;
    fn pyib_socket_setsockopt_int(fd_f: F64, level_f: F64, opt_f: F64, val_f: F64) -> F64;
    fn pyib_socket_getsockopt_int(fd_f: F64, level_f: F64, opt_f: F64) -> F64;
    fn pyib_socket_setblocking(fd_f: F64, blocking_f: F64) -> F64;
    fn pyib_socket_getaddrinfo(host: F64, host_tag: I32, port: F64, port_tag: I32, family_f: F64, type_f: F64, proto_f: F64, flags_f: F64) -> F64;
    fn pyib_socket_gethostname() -> F64;
    fn pyib_socket_inet_aton(ip_id: F64) -> F64;
    fn pyib_socket_inet_ntoa(data: F64, data_tag: I32) -> F64;
    fn pyib_socket_htons(x_f: F64) -> F64;
    fn pyib_socket_ntohs(x_f: F64) -> F64;
    fn pyib_socket_htonl(x_f: F64) -> F64;
    fn pyib_socket_ntohl(x_f: F64) -> F64;
    fn pyib_socket_dup(fd_f: F64) -> F64;
    fn pyib_select_const(name_id: F64) -> F64;
    fn pyib_select_select(rlist_id: F64, wlist_id: F64, xlist_id: F64, timeout_f: F64) -> F64;
    fn pyib_select_poll(fds_id: F64, events_id: F64, timeout_ms_f: F64) -> F64;
    fn pyib_epoll_create(flags_f: F64) -> F64;
    fn pyib_epoll_ctl(epfd_f: F64, op_f: F64, fd_f: F64, events_f: F64) -> F64;
    fn pyib_epoll_wait(epfd_f: F64, maxevents_f: F64, timeout_ms_f: F64) -> F64;
    fn pyib_ssl_const(name_id: F64) -> F64;
    fn pyib_ssl_openssl_version() -> F64;
    fn pyib_ssl_ctx_new(protocol_f: F64) -> F64;
    fn pyib_ssl_ctx_free(ctx_id_f: F64) -> Void;
    fn pyib_ssl_ctx_set_verify(ctx_id_f: F64, mode_f: F64) -> F64;
    fn pyib_ssl_ctx_set_check_hostname(ctx_id_f: F64, flag_f: F64) -> F64;
    fn pyib_ssl_ctx_load_default_verify_paths(ctx_id_f: F64) -> F64;
    fn pyib_ssl_ctx_load_verify_locations(ctx_id_f: F64, cafile: F64, cafile_tag: I32, capath: F64, capath_tag: I32) -> F64;
    fn pyib_ssl_ctx_load_cert_chain(ctx_id_f: F64, certfile_id: F64, keyfile: F64, keyfile_tag: I32, password: F64, password_tag: I32) -> F64;
    fn pyib_ssl_ctx_set_alpn_protocols(ctx_id_f: F64, protos_id: F64) -> F64;
    fn pyib_ssl_ctx_set_ciphers(ctx_id_f: F64, ciphers_id: F64) -> F64;
    fn pyib_ssl_ctx_set_min_proto_version(ctx_id_f: F64, ver_f: F64) -> F64;
    fn pyib_ssl_new(ctx_id_f: F64, fd_f: F64, server_side_f: F64, server_hostname: F64, host_tag: I32) -> F64;
    fn pyib_ssl_handshake(ssl_id_f: F64) -> F64;
    fn pyib_ssl_read(ssl_id_f: F64, nbytes_f: F64) -> F64;
    fn pyib_ssl_write(ssl_id_f: F64, data: F64, data_tag: I32) -> F64;
    fn pyib_ssl_shutdown(ssl_id_f: F64) -> F64;
    fn pyib_ssl_free(ssl_id_f: F64) -> Void;
    fn pyib_ssl_version(ssl_id_f: F64) -> F64;
    fn pyib_ssl_cipher(ssl_id_f: F64) -> F64;
    fn pyib_ssl_selected_alpn(ssl_id_f: F64) -> F64;
    fn pyib_ssl_getpeercert(ssl_id_f: F64, binary_form_f: F64) -> F64;
    fn pyib_ssl_pending(ssl_id_f: F64) -> F64;

    // `time.time()` and `sys.argv` -- runtime/process.c. The wall clock is one
    // libc call with no buffer; `sys.argv` is built in the list tables from the
    // argc/argv `main` stored into the runtime-owned `pyib_argc`/`pyib_argv`
    // globals (the module declares them extern, so the compiler never has to
    // name a `char **` type).
    fn pyib_time_time() -> F64;
    fn pyib_time_monotonic() -> F64;
    fn pyib_sys_argv() -> F64;
    fn pyib_sandbox_enable_no_network() -> Void;
    fn pyib_sandbox_enable(no_exec: I32, allow_read: Ptr, allow_read_count: I32, allow_write: Ptr, allow_write_count: I32) -> Void;

    // `statistics` -- runtime/stats.c. Exact-rational computation matching
    // CPython's Fraction-based module to the last digit; the out-parameter
    // carries the tag where CPython's answer can be int or float depending
    // on the data (`mean([1,2,3])` is the int `2`). StatisticsError paths
    // are traps naming the function, since pyib has nothing catchable.
    // `median`'s variant: 0 = median, 1 = median_low, 2 = median_high.
    // `sample` selects variance/stdev over pvariance/pstdev.
    fn pyib_stats_mean(seq: F64, out_tag: Ptr) -> F64;
    fn pyib_stats_fmean(seq: F64) -> F64;
    // `median`'s variant: 0 = median, 1 = median_low, 2 = median_high.
    // `sample` selects variance/stdev over pvariance/pstdev.
    fn pyib_stats_median(seq: F64, out_tag: Ptr, variant: I32) -> F64;
    fn pyib_stats_mode(seq: F64, out_tag: Ptr) -> F64;
    fn pyib_stats_variance(seq: F64, out_tag: Ptr, sample: Bool) -> F64;
    fn pyib_stats_stdev(seq: F64, sample: Bool) -> F64;
}

// The exception columns are defined by the *generated module*, not by the
// runtime, because `exceptions.rs` still owns their allocation. That leaves
// pyib's own link short of them, since `LINK_GUARD` above drags every archive
// member in and `print.c` names them; these definitions satisfy it.
//
// A compiled program never sees them: they are in the pyib binary, not in
// `libpyib_rt.a`. The list and dict tables used to be here for the same reason
// and are not any more -- `containers.c` defines those now.
macro_rules! runtime_tables {
    ($( $name:ident : $ty:ty = $init:expr; )*) => {
        $(
            #[no_mangle]
            pub(crate) static mut $name: $ty = $init;
        )*
    };
}

runtime_tables! {
    // Only the exception columns are still module-defined; the list and dict
    // tables moved into runtime/containers.c, so defining them here too would
    // be a duplicate symbol.
    pyib_exc_codes: *mut i32 = std::ptr::null_mut();
    pyib_exc_messages: *mut i32 = std::ptr::null_mut();
    pyib_exc_args: *mut i32 = std::ptr::null_mut();
    pyib_exc_objects: *mut i32 = std::ptr::null_mut();
    // The generation column, added when the exception table started recycling
    // its rows: `pyib_exc_index` in the header checks against it, so the
    // runtime references it and pyib's own link needs a definition.
    pyib_exc_gens: *mut i32 = std::ptr::null_mut();
    pyib_next_exc_id: i32 = 0;
    // An array in the header, so an array here: a pointer would link fine and
    // read the wrong memory. The count stays 0, which is what keeps the arm
    // that indexes it unreachable in pyib's own binary.
    pyib_exc_class_names: [*const u8; 1] = [std::ptr::null()];
    pyib_exc_class_count: i32 = 0;
    pyib_exc_parents: [i32; 1] = [0];
    // The user-class hierarchy is module-defined per program, the same way
    // the exception columns are; these are the dummies for pyib's own link.
    // `pyib_user_class_bases` stays null and the count 0, which is what keeps
    // `pyib_class_is`'s table walk out of reach in pyib's own binary.
    pyib_user_class_count: i32 = 0;
    pyib_user_class_bases_offsets: [i32; 1] = [0];
    pyib_user_class_bases: [i32; 1] = [0];
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::ffi::CString;
    use std::sync::{Mutex, MutexGuard};

    /// Serialises the tests that touch the runtime's tables.
    ///
    /// The tables are process-global and grow by `realloc` with no locking,
    /// which is right: generated code is single-threaded, so paying for
    /// thread-safety in every compiled program would buy a property only the
    /// test harness needs. The harness *is* threaded -- it runs these tests in
    /// parallel in one process -- so two of them appending a string or a list
    /// at the same moment realloc the same buffer.
    ///
    /// That is a corrupted heap, and it surfaced as three different things:
    /// `malloc(): invalid next->prev_inuse (unsorted)` in CI, a segfault
    /// locally, and an id assertion failing on whichever thread lost. About one
    /// run in a hundred, which is why it sat here green for so long -- and why
    /// it is worth a lock rather than a retry.
    static TABLES: Mutex<()> = Mutex::new(());

    #[test]
    fn private_lifecycle_hooks_match_the_runtime() {
        let header = include_str!("../runtime/core/pyib_rt.h");
        let collector = include_str!("../runtime/core/collect.c");
        for contract in PRIVATE_LIFECYCLES {
            assert!(matches!(contract.tag, 31 | 32));
            for hook in [contract.begin, contract.trace, contract.sweep] {
                assert!(header.contains(hook), "{hook} is absent from the C ABI");
                assert!(collector.contains(hook), "{hook} is not connected to collection");
            }
            assert!(contract.retained_tags.contains(&4));
        }
    }

    /// Take the table lock, ignoring poisoning. A test that fails leaves the
    /// tables in whatever state it reached, and every test here is already
    /// written not to care what is in them beforehand -- ids only move forward.
    /// Propagating the poison would turn one real failure into four.
    fn tables() -> MutexGuard<'static, ()> {
        TABLES
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
    }

    /// Install a small constant table so the string helpers have something to
    /// read, and return the ids. The leaks are deliberate: the table borrows
    /// constant pointers for the life of the process, exactly as it does in a
    /// compiled program.
    fn init_table(values: &[&str]) -> Vec<f64> {
        let owned: Vec<CString> = values.iter().map(|v| CString::new(*v).unwrap()).collect();
        let ptrs: Vec<*const u8> = owned.iter().map(|v| v.as_ptr() as *const u8).collect();
        let lengths: Vec<i32> = values.iter().map(|v| v.len() as i32).collect();
        unsafe {
            pyib_str_table_init(
                ptrs.as_ptr() as *const u8,
                lengths.as_ptr() as *const u8,
                values.len() as i32,
            );
        }
        std::mem::forget(owned);
        std::mem::forget(ptrs);
        std::mem::forget(lengths);
        (0..values.len()).map(|i| i as f64).collect()
    }

    fn text(id: f64) -> String {
        unsafe {
            // By row, not by id: a runtime string carries a generation above
            // the index, and only a compile-time constant is at generation 0.
            let index = row(id);
            let ptr = *pyib_string_ptrs_addr().add(index);
            let len = *pyib_string_lengths_addr().add(index) as usize;
            String::from_utf8_lossy(std::slice::from_raw_parts(ptr as *const u8, len)).into_owned()
        }
    }

    // The table globals live in C; reach them the same way generated code does.
    extern "C" {
        static pyib_string_ptrs: *mut *mut u8;
        static pyib_string_lengths: *mut i32;
    }
    unsafe fn pyib_string_ptrs_addr() -> *mut *mut u8 {
        pyib_string_ptrs
    }
    unsafe fn pyib_string_lengths_addr() -> *mut i32 {
        pyib_string_lengths
    }

    /// The whole suite shares one process-global string table, so it runs as a
    /// single test rather than fighting over initialisation order.
    #[test]
    fn string_runtime() {
        let _tables = tables();
        let ids = init_table(&[
            "hello",   // 0
            "he",      // 1
            "lo",      // 2
            "HELLO",   // 3
            "",        // 4
            "  pad  ", // 5
            "xyx",     // 6
            "x",       // 7
            "l",       // 8
            "L",       // 9
            "abcabc",  // 10
            "a,b,c",   // 11
            ",",       // 12
            "a,,b",    // 13
            "a,",      // 14
        ]);
        let (hello, he, lo, upper_hello, empty) = (ids[0], ids[1], ids[2], ids[3], ids[4]);
        let (pad, xyx, x, l, big_l, abcabc) = (ids[5], ids[6], ids[7], ids[8], ids[9], ids[10]);
        let (a_b_c, comma, a_gap_b, a_trail) = (ids[11], ids[12], ids[13], ids[14]);

        // Equality is by content, and ids are not canonical: a runtime copy of
        // "hello" must still compare equal to the constant.
        let rebuilt = unsafe { pyib_str_new(b"hello".as_ptr(), 5) };
        assert_ne!(rebuilt, hello, "a fresh string gets a fresh id");
        assert!(unsafe { pyib_string_eq(hello, rebuilt) });
        assert!(unsafe { pyib_string_eq(hello, hello) });
        assert!(!unsafe { pyib_string_eq(hello, he) });

        // Ordering: shared prefix falls back to length.
        assert!(unsafe { pyib_string_cmp(he, hello) } < 0);
        assert!(unsafe { pyib_string_cmp(hello, he) } > 0);
        assert_eq!(unsafe { pyib_string_cmp(hello, rebuilt) }, 0);

        assert!(unsafe { pyib_str_startswith(hello, he) });
        assert!(!unsafe { pyib_str_startswith(he, hello) }, "affix longer than subject");
        assert!(unsafe { pyib_str_endswith(hello, lo) });
        assert!(!unsafe { pyib_str_endswith(hello, he) });
        assert!(unsafe { pyib_str_startswith(hello, empty) }, "empty affix always matches");

        assert_eq!(text(unsafe { pyib_str_removeprefix(hello, he) }), "llo");
        assert_eq!(text(unsafe { pyib_str_removesuffix(hello, lo) }), "hel");
        assert_eq!(text(unsafe { pyib_str_removeprefix(hello, hello) }), "");
        assert_eq!(text(unsafe { pyib_str_removesuffix(hello, hello) }), "");
        assert_eq!(text(unsafe { pyib_str_removeprefix(he, hello) }), "he");
        assert_eq!(text(unsafe { pyib_str_removesuffix(he, hello) }), "he");
        for copy in [
            unsafe { pyib_str_removeprefix(hello, empty) },
            unsafe { pyib_str_removesuffix(hello, empty) },
            unsafe { pyib_str_removeprefix(hello, lo) },
            unsafe { pyib_str_removesuffix(hello, he) },
        ] {
            assert_ne!(copy, hello, "even unchanged results are fresh allocations");
            assert_eq!(text(copy), "hello");
            unsafe { pyib_str_release(copy) };
            assert_eq!(text(hello), "hello", "releasing the result preserves its input");
        }

        assert_eq!(text(unsafe { pyib_str_upper(hello) }), "HELLO");
        assert_eq!(text(unsafe { pyib_str_lower(upper_hello) }), "hello");
        assert_eq!(text(unsafe { pyib_str_lower(empty) }), "");

        let make = |value: &str| unsafe { pyib_str_new(value.as_ptr().cast(), value.len() as i32) };
        let unicode = make("é🙂é");
        let emoji = make("🙂");
        assert_eq!(unsafe { pyib_str_count(unicode, empty) }, 4.0);
        assert_eq!(unsafe { pyib_str_search_range(unicode, emoji, 0.0, 3.0, 0) }, 1.0);
        assert_eq!(unsafe { pyib_str_search_range(unicode, empty, 4.0, 3.0, 0) }, -1.0);
        assert_eq!(unsafe { pyib_str_search_range(unicode, empty, -1e100, 1e100, 2) }, 4.0);
        let folded = unsafe { pyib_str_casefold(make("StraßeΣςᎠꭰ")) };
        assert_eq!(text(folded), "strasseσσᎠᎠ");
        assert_eq!(unsafe { pyib_str_isidentifier(make("e\u{301}")) }, 1.0);
        assert_eq!(unsafe { pyib_str_isidentifier(make("\u{301}e")) }, 0.0);
        // A runtime file can contain invalid UTF-8, which is never an identifier.
        for bytes in [&b"\xC0\xAF"[..], &b"\xED\xA0\x80"[..], &b"\xF4\x90\x80\x80"[..], &b"a\xFF"[..]] {
            let invalid = unsafe { pyib_str_new(bytes.as_ptr().cast(), bytes.len() as i32) };
            assert_eq!(unsafe { pyib_str_isidentifier(invalid) }, 0.0);
        }
        assert_eq!(text(unsafe { pyib_str_expandtabs(make("é\t🙂\t\rX\t"), 4) }), "é   🙂   \rX   ");
        for copy in [unsafe { pyib_str_casefold(hello) }, unsafe { pyib_str_expandtabs(hello, 8) }] {
            assert_ne!(copy, hello, "unchanged methods must own their result");
            unsafe { pyib_str_release(copy) };
            assert_eq!(text(hello), "hello");
        }

        assert_eq!(text(unsafe { pyib_str_strip_ws(pad, true, true) }), "pad");
        assert_eq!(text(unsafe { pyib_str_strip_ws(pad, true, false) }), "pad  ");
        assert_eq!(text(unsafe { pyib_str_strip_ws(pad, false, true) }), "  pad");
        assert_eq!(text(unsafe { pyib_str_strip_chars(xyx, x, true, true) }), "y");
        assert_eq!(text(unsafe { pyib_str_strip_chars(xyx, x, true, false) }), "yx");

        assert_eq!(text(unsafe { pyib_str_replace(hello, l, big_l) }), "heLLo");
        assert_eq!(text(unsafe { pyib_str_replace(hello, l, empty) }), "heo");
        assert_eq!(text(unsafe { pyib_str_replace(hello, empty, x) }), "xhxexlxlxox");

        assert_eq!(text(unsafe { pyib_str_replace_count(unicode, empty, x, 2) }), "xéx🙂é");
        assert_eq!(text(unsafe { pyib_str_replace_count(hello, l, x, 1) }), "hexlo");
        assert_eq!(pieces(unsafe { pyib_str_split_full(pad, 0.0, false, 0, false) }), ["pad  "]);
        assert_eq!(pieces(unsafe { pyib_str_split_full(pad, 0.0, false, 0, true) }), ["  pad"]);

        // Non-overlapping, and an empty needle matches len + 1 times.
        assert_eq!(unsafe { pyib_str_count(hello, l) }, 2.0);
        assert_eq!(unsafe { pyib_str_count(abcabc, abcabc) }, 1.0);
        assert_eq!(unsafe { pyib_str_count(hello, empty) }, 6.0);
        assert_eq!(unsafe { pyib_str_count(hello, xyx) }, 0.0);

        assert_eq!(unsafe { pyib_str_find(hello, l) }, 2.0);
        assert_eq!(unsafe { pyib_str_find(hello, lo) }, 3.0);
        assert_eq!(unsafe { pyib_str_find(hello, empty) }, 0.0);
        assert_eq!(unsafe { pyib_str_find(hello, xyx) }, -1.0);

        // split and join, the two that reach into the list tables. Until those
        // moved to the runtime these could only be exercised by compiling a
        // program; the `os.path` fuzz corpus is still the broader check.
        assert_eq!(pieces(unsafe { pyib_str_split(a_b_c, comma) }), ["a", "b", "c"]);
        // An empty field between two separators is a piece, and so is the empty
        // tail after a trailing one.
        assert_eq!(pieces(unsafe { pyib_str_split(a_gap_b, comma) }), ["a", "", "b"]);
        assert_eq!(pieces(unsafe { pyib_str_split(a_trail, comma) }), ["a", ""]);
        assert_eq!(pieces(unsafe { pyib_str_split(hello, comma) }), ["hello"]);
        // Documented divergence: CPython raises ValueError on an empty
        // separator. Looping would not terminate, so the whole string comes
        // back as one piece.
        // Empty separators raise at the compiler call site (string_limits.py).

        let joined = install_lists(&[
            &[(he, TAG_STRING), (lo, TAG_STRING)],
            &[],
            &[(he, TAG_STRING)],
        ]);
        assert_eq!(text(unsafe { pyib_str_join(comma, joined[0]) }), "he,lo");
        assert_eq!(text(unsafe { pyib_str_join(comma, joined[1]) }), "", "no elements, no separators");
        assert_eq!(text(unsafe { pyib_str_join(comma, joined[2]) }), "he", "one element, no separators");
        assert_eq!(text(unsafe { pyib_str_join(empty, joined[0]) }), "helo");

        // partition / rpartition: the 3-tuple around the first / last hit, and
        // the `(s, "", "")` / `("", "", s)` shapes when the separator is absent.
        assert_eq!(pieces(unsafe { pyib_str_partition(a_b_c, comma) }), ["a", ",", "b,c"]);
        assert_eq!(pieces(unsafe { pyib_str_partition(a_trail, comma) }), ["a", ",", ""]);
        assert_eq!(pieces(unsafe { pyib_str_partition(hello, comma) }), ["hello", "", ""]);
        assert_eq!(pieces(unsafe { pyib_str_rpartition(a_b_c, comma) }), ["a,b", ",", "c"]);
        assert_eq!(pieces(unsafe { pyib_str_rpartition(a_gap_b, comma) }), ["a,", ",", "b"]);
        assert_eq!(pieces(unsafe { pyib_str_rpartition(hello, comma) }), ["", "", "hello"]);

        // rsplit: the same pieces as `split`, scanned from the end.
        assert_eq!(pieces(unsafe { pyib_str_rsplit(a_b_c, comma) }), ["a", "b", "c"]);
        assert_eq!(pieces(unsafe { pyib_str_rsplit(a_gap_b, comma) }), ["a", "", "b"]);
        assert_eq!(pieces(unsafe { pyib_str_rsplit(hello, comma) }), ["hello"]);
        // An empty separator matched without advancing, so this appended an
        // empty piece for ever. It answers like `split` does now -- the same
        // documented divergence from CPython's ValueError, and a terminating
        // one.
        // Empty separators raise at the compiler call site (string_limits.py).

        // The scans anchor on the needle's first byte, so the cases that
        // matter are the ones where the anchor hits and the rest does not.
        // "aab" in "aaab": every position anchors on 'a' and only the last
        // completes.
        let aaab = unsafe { pyib_str_new(b"aaab".as_ptr(), 4) };
        let aab = unsafe { pyib_str_new(b"aab".as_ptr(), 3) };
        assert_eq!(unsafe { pyib_str_find(aaab, aab) }, 1.0);
        assert_eq!(unsafe { pyib_str_count(aaab, aab) }, 1.0);
        // A needle longer than the subject anchors nowhere.
        assert_eq!(unsafe { pyib_str_find(aab, aaab) }, -1.0);
        assert_eq!(unsafe { pyib_str_count(aab, aaab) }, 0.0);
        // Overlapping occurrences are counted the non-overlapping way, and the
        // step past a hit must not miss the one that follows it.
        let aaaa = unsafe { pyib_str_new(b"aaaa".as_ptr(), 4) };
        let aa = unsafe { pyib_str_new(b"aa".as_ptr(), 2) };
        assert_eq!(unsafe { pyib_str_count(aaaa, aa) }, 2.0);
        assert_eq!(text(unsafe { pyib_str_replace(aaaa, aa, big_l) }), "LL");
        // A hit at the very start and one at the very end, which are the two
        // offsets an off-by-one in the anchored scan loses first.
        let bab = unsafe { pyib_str_new(b"bab".as_ptr(), 3) };
        let b_one = unsafe { pyib_str_new(b"b".as_ptr(), 1) };
        assert_eq!(unsafe { pyib_str_find(bab, b_one) }, 0.0);
        assert_eq!(unsafe { pyib_str_count(bab, b_one) }, 2.0);
        assert_eq!(pieces(unsafe { pyib_str_rsplit(bab, b_one) }), ["", "a", ""]);
        assert_eq!(pieces(unsafe { pyib_str_split(bab, b_one) }), ["", "a", ""]);
        assert_eq!(pieces(unsafe { pyib_str_rpartition(bab, b_one) }), ["ba", "b", ""]);

        // splitlines on the three terminators, terminator dropped or kept. The
        // boundary rule is CPython's `stringlib_splitlines`: a trailing newline
        // contributes no empty last line, so `"a\n"` is one line while `"\n"`
        // is two empties.
        let a_nl_b = unsafe { pyib_str_new(b"a\nb".as_ptr(), 3) };
        assert_eq!(pieces(unsafe { pyib_str_splitlines(a_nl_b, false) }), ["a", "b"]);
        let a_crlf_b = unsafe { pyib_str_new(b"a\r\nb".as_ptr(), 4) };
        assert_eq!(pieces(unsafe { pyib_str_splitlines(a_crlf_b, false) }), ["a", "b"]);
        let a_crlf_b_kept = unsafe { pyib_str_new(b"a\r\nb".as_ptr(), 4) };
        assert_eq!(pieces(unsafe { pyib_str_splitlines(a_crlf_b_kept, true) }), ["a\r\n", "b"]);
        let bare_nl = unsafe { pyib_str_new(b"\n".as_ptr(), 1) };
        assert_eq!(pieces(unsafe { pyib_str_splitlines(bare_nl, false) }), [""]);
        let trailing_nl = unsafe { pyib_str_new(b"a\n".as_ptr(), 2) };
        assert_eq!(pieces(unsafe { pyib_str_splitlines(trailing_nl, false) }), ["a"]);
        assert_eq!(pieces(unsafe { pyib_str_splitlines(empty, false) }), Vec::<String>::new());

        // Padding counts *characters*, so the two-byte "é" is one: `ljust(3)`
        // adds two spaces, not one.
        let e_acute = unsafe { pyib_str_new(b"\xc3\xa9".as_ptr(), 2) };
        assert_eq!(text(unsafe { pyib_str_ljust(e_acute, 3, false, 0.0) }), "é  ");
        assert_eq!(text(unsafe { pyib_str_rjust(e_acute, 3, false, 0.0) }), "  é");
        assert_eq!(text(unsafe { pyib_str_center(e_acute, 3, false, 0.0) }), " é ");
        assert_eq!(text(unsafe { pyib_str_center(e_acute, 4, false, 0.0) }), " é  ");
        // An explicit one-character fill, and a width already met (a fresh copy).
        assert_eq!(text(unsafe { pyib_str_ljust(hello, 10, true, x) }), "helloxxxxx");
        assert_eq!(text(unsafe { pyib_str_rjust(hello, 10, true, x) }), "xxxxxhello");
        assert_eq!(text(unsafe { pyib_str_ljust(hello, 5, false, 0.0) }), "hello");

        // zfill: the zeros go after a leading sign, which is CPython's rule and
        // not what the docstring says.
        assert_eq!(text(unsafe { pyib_str_zfill(hello, 8) }), "000hello");
        assert_eq!(text(unsafe { pyib_str_zfill(a_b_c, 6) }), "0a,b,c");
        let signed = unsafe { pyib_str_new(b"-42".as_ptr(), 3) };
        assert_eq!(text(unsafe { pyib_str_zfill(signed, 6) }), "-00042");
        let signed_plus = unsafe { pyib_str_new(b"+7".as_ptr(), 2) };
        assert_eq!(text(unsafe { pyib_str_zfill(signed_plus, 4) }), "+007");
        assert_eq!(text(unsafe { pyib_str_zfill(hello, 3) }), "hello");

        // Concatenation and number rendering: nine and two call sites in the
        // emitter respectively, and neither had any coverage below the
        // differential suite.
        assert_eq!(text(unsafe { pyib_str_concat(he, lo) }), "helo");
        assert_eq!(text(unsafe { pyib_str_concat(hello, empty) }), "hello");
        assert_eq!(text(unsafe { pyib_str_concat(empty, empty) }), "");

        // A *float* keeps its `.0`, which is what CPython's repr does and what
        // the `Int`/`Float` split made expressible: while both kinds shared a
        // tag this had to render `42.0` as `42`, because the same call was also
        // how every integer got printed. `pyib_str_of` under TAG_INT is the
        // other side of it.
        assert_eq!(text(unsafe { pyib_str_from_number(42.0) }), "42.0");
        assert_eq!(text(unsafe { pyib_str_from_number(-1.5) }), "-1.5");
        assert_eq!(text(unsafe { pyib_str_from_number(0.0) }), "0.0");
        assert_eq!(text(unsafe { pyib_str_from_number(3.0) }), "3.0");
        assert_eq!(text(unsafe { pyib_str_of(42.0, TAG_INT) }), "42");
        assert_eq!(text(unsafe { pyib_str_of(-7.0, TAG_INT) }), "-7");
        assert_eq!(text(unsafe { pyib_str_of(3.0, TAG_FLOAT) }), "3.0");
        // Widest output the fixed 32-byte buffer has to hold.
        assert_eq!(
            text(unsafe { pyib_str_from_number(-1.23456789012345e-308) }).len(),
            22
        );
    }

    /// The text of every element of a list of strings.
    /// The row an id names, with its generation masked off. Must agree with
    /// `PYIB_ID_INDEX_MASK` in runtime/pyib_id.h; `id_layout_matches_the_runtime_header`
    /// below is what holds the three spellings of it together.
    fn row(id: f64) -> usize {
        // The low 32 bits: cast to u64 first (lossless for integers under 2^53),
        // then truncate to u32. A bare `as u32` from f64 saturates at u32::MAX
        // when the generation pushes the double past 2^32.
        (id as u64) as u32 as usize
    }

    fn pieces(list: f64) -> Vec<String> {
        unsafe {
            let index = row(list);
            let length = *pyib_list_lengths.add(index) as usize;
            let values = *pyib_list_value_ptrs.add(index);
            (0..length).map(|i| text(*values.add(i))).collect()
        }
    }

    // Tags, spelled out rather than imported: `compiler::types` is private to
    // that module. `tags_match_the_runtime_header` there is what pins these
    // numbers to `runtime/pyib_rt.h`.
    const TAG_FLOAT: i32 = 0;
    const TAG_BOOL: i32 = 1;
    const TAG_STRING: i32 = 4;
    const TAG_LIST: i32 = 5;
    const TAG_DICT: i32 = 6;
    const TAG_TUPLE: i32 = 7;
    const TAG_NONE: i32 = 10;
    const TAG_INT: i32 = 18;
    const TAG_GENERATOR: i32 = 15;

    // The container tables live in C now, so reach them the way generated code
    // does rather than defining them here.
    extern "C" {
        static pyib_list_value_ptrs: *mut *mut f64;
        static pyib_list_tag_ptrs: *mut *mut i32;
        static pyib_list_lengths: *mut i32;
        static pyib_dict_key_values: *mut *mut f64;
        static pyib_dict_key_tags: *mut *mut i32;
        static pyib_dict_values: *mut *mut f64;
        static pyib_dict_value_tags: *mut *mut i32;
        static pyib_dict_lengths: *mut i32;
        // The object table joined these when it moved out of the generated
        // module; `attrs` is read here to check that releasing an instance
        // releases its storage too.
        static pyib_object_attrs: *mut f64;
        // Not in `RUNTIME_API` -- generated code reaches them through
        // `pyib_region_exit` -- so they are named here for the reuse tests.
        fn pyib_list_release(packed: f64);
        fn pyib_dict_release(packed: f64);
        fn pyib_slots_release(packed: f64);
        fn pyib_str_release(packed: f64);
        fn pyib_object_release(packed: f64);
        // The per-table generation columns `pyib_id_index_checked` reads. A
        // stale id is one whose generation no longer matches its row's, which is
        // exactly what these tests assert against.
        static pyib_string_gens: *mut u32;
        static pyib_list_gens: *mut u32;
        static pyib_dict_gens: *mut u32;
        static pyib_slot_gens: *mut u32;
        static pyib_object_gens: *mut u32;
    }

    /// Build real lists, one per row, and return their ids as payloads.
    ///
    /// The ids are returned rather than assumed to start at 0: the tables are
    /// process-global C state, and tests run in the same process, so any other
    /// test that allocates a container shifts them.
    ///
    /// This goes through `pyib_list_new` and `pyib_list_reserve` rather than
    /// pointing the tables at fabricated storage, so the allocation and growth
    /// paths are exercised too. Nothing is freed, matching a compiled program.
    fn install_lists(contents: &[&[(f64, i32)]]) -> Vec<f64> {
        let mut ids = Vec::new();
        for content in contents {
            let id = unsafe { pyib_list_new() };
            // The columns are indexed by the row, not by the id: an id carries
            // a generation above it (DESIGN.md#memory Layer 1). Generated code goes
            // through `pyib_list_index`, which does the same masking.
            let at = row(id);
            unsafe {
                // Room to write at the last index; also covers the empty row,
                // where this reserves one slot that stays unused.
                pyib_list_reserve(id, content.len() as i32);
                let values = *pyib_list_value_ptrs.add(at);
                let tags = *pyib_list_tag_ptrs.add(at);
                for (index, (value, tag)) in content.iter().enumerate() {
                    *values.add(index) = *value;
                    *tags.add(index) = *tag;
                }
                *pyib_list_lengths.add(at) = content.len() as i32;
            }
            ids.push(id);
        }
        ids
    }

    /// Same, for dicts: one `(key, value)` row per dict, in insertion order.
    ///
    /// Through `pyib_dict_store` rather than by writing the columns, unlike the
    /// list helper above. A dict now carries a hash column and an index table
    /// beside its entries, and `pyib_dict_store` is the only thing that keeps
    /// the three in step -- filling the columns by hand would build a dict that
    /// every lookup misses.
    fn install_dicts(rows: &[&[((f64, i32), (f64, i32))]]) -> Vec<f64> {
        let mut ids = Vec::new();
        for row in rows {
            let id = unsafe { pyib_dict_new() };
            for ((key, key_tag), (value, value_tag)) in row.iter() {
                unsafe { pyib_dict_store(id, *key, *key_tag, *value, *value_tag) };
            }
            ids.push(id);
        }
        ids
    }

    fn equal(lhs: (f64, i32), rhs: (f64, i32)) -> bool {
        unsafe { pyib_deep_equal(lhs.0, lhs.1, rhs.0, rhs.1) }
    }

    /// `pyib_deep_equal` over hand-built tables.
    ///
    /// This is the thing the move was for: the same rules used to be reachable
    /// only by compiling a program and diffing its stdout. It deliberately
    /// touches no strings, because the string table is process-global and the
    /// test above owns it -- these run in the same process, in parallel.
    /// Build a set of ints and read its members back in slot order.
    fn set_of(values: &[f64]) -> Vec<f64> {
        let set = unsafe { pyib_set_new() };
        for value in values {
            unsafe { pyib_set_add(set, *value, TAG_INT) };
        }
        let list = unsafe { pyib_set_to_list(set) };
        unsafe {
            let index = row(list);
            let length = *pyib_list_lengths.add(index) as usize;
            let items = *pyib_list_value_ptrs.add(index);
            (0..length).map(|i| *items.add(i)).collect()
        }
    }

    /// `PYIB_TAG_ARRAY`, as the runtime spells it.
    const TAG_ARRAY_RUNTIME: i32 = 23;

    // Collector entry points and columns used only by these tests.
    extern "C" {
        /// Not in `runtime_api!` -- the emitter never calls it, since
        /// `pyib_gc_safepoint` resets on its way out. A test pushing roots does
        /// need to start from empty.
        fn pyib_gc_roots_reset();
        fn pyib_array_free_all();
        static pyib_array_data: *const *const u8;
        static mut pyib_gc_allocated: i32;
        /// A list's row is free when its capacity is zero -- what `sweep` reads
        /// to decide it has already been released.
        static pyib_list_capacities: *const i32;
        /// The frame buffers a generated module allocates come from here, and a
        /// swept row's are freed by the collector -- so a test that builds a
        /// frame has to use the same allocator.
        fn malloc(bytes: usize) -> *mut std::ffi::c_void;
        fn free(ptr: *mut std::ffi::c_void);
    }

    /// Whether the collector still considers this array's row live.
    ///
    /// Takes the packed id the ABI hands out and reads the row out of it, the
    /// same way `pyib_id_index_of` does in C -- the low 32 bits are the index.
    fn array_is_live(id: f64) -> bool {
        let row = (id as u64) & 0xFFFF_FFFF;
        unsafe { !(*pyib_array_data.add(row as usize)).is_null() }
    }

    /// One generator frame's `(values, tags)` buffers, `malloc`'d because the
    /// collector frees the buffers of a row it sweeps.
    fn frame(slots: &[(f64, i32)]) -> (*mut f64, *mut i32) {
        unsafe {
            let values = malloc(slots.len() * 8) as *mut f64;
            let tags = malloc(slots.len() * 4) as *mut i32;
            for (index, (value, tag)) in slots.iter().enumerate() {
                *values.add(index) = *value;
                *tags.add(index) = *tag;
            }
            (values, tags)
        }
    }

    /// An id as the ABI packs one: the index in the low 32 bits, the generation
    /// above it. `pyib_id_pack` in runtime/pyib_id.h.
    fn packed_id(index: u32, generation: u32) -> f64 {
        ((index as u64) | ((generation as u64) << 32)) as f64
    }

    /// Whether the collector still considers this list's row live.
    fn list_is_live(id: f64) -> bool {
        let row = (id as u64) & 0xFFFF_FFFF;
        unsafe { *pyib_list_capacities.add(row as usize) != 0 }
    }

    /// Force a collection at the next safepoint, whatever has been allocated.
    fn force_collection() {
        unsafe { pyib_gc_allocated = i32::MAX / 2 };
    }

    /// Empty every sweepable table.
    ///
    /// A collection is a whole-heap operation -- it cannot be scoped to one
    /// table -- so a test that runs one has to own the heap. Rows another test
    /// left behind are unreachable from this test's roots and would be swept,
    /// which recycles their ids and bumps their generations; `container_growth`
    /// asserts contiguous rows at generation zero and would fail on the debris.
    /// So the collector tests reset before *and* after, and are the only tests
    /// here that touch the tables destructively.
    fn empty_the_heap() {
        unsafe {
            pyib_array_free_all();
            pyib_list_free_all();
            pyib_dict_free_all();
            pyib_set_free_all();
            pyib_slots_free_all();
            pyib_objects_free_all();
            pyib_gc_allocated = 0;
        }
    }

    #[test]
    fn empty_tuples_survive_collection_release_and_repeated_teardown() {
        let _guard = tables();
        empty_the_heap();
        unsafe {
            for _ in 0..3 {
                pyib_gc_init(std::ptr::null(), std::ptr::null(), 0);
                pyib_gc_roots_reset();
                let empty = pyib_tuple_empty();
                pyib_list_release(empty);
                force_collection();
                pyib_gc_safepoint();
                assert!(list_is_live(empty));
                assert_eq!(empty, pyib_tuple_empty());
                let list = pyib_list_new();
                assert_ne!(list, empty);
                assert_eq!(pyib_tuple_finish(list), empty);
                let name = pyib_str_new(b"Empty".as_ptr(), 5);
                let record = pyib_tuple_subclass(empty, 0, name);
                assert_ne!(record, empty);
                assert_eq!(pyib_tuple_type_id(record), 0);
                assert_eq!(pyib_tuple_type_id(empty), -1);
                empty_the_heap();
            }
        }
    }

    /// The reason `mark_value` has a `PYIB_TAG_ARRAY` case at all.
    ///
    /// A view owns no buffer -- `a[1:]` is a descriptor over `a`'s allocation --
    /// so a collection that marked the view and swept the base would leave the
    /// view reading freed memory. Nothing in `pyib_array_release` prevents it:
    /// releasing a view frees nothing by design. The only thing that keeps the
    /// base alive is the collector following the `base` link, which is what
    /// this checks: only the *view* is a root, and the base survives anyway.
    #[test]
    fn a_live_view_keeps_its_base_alive() {
        let _guard = tables();
        empty_the_heap();
        unsafe {
            let base = pyib_array_new(0, 1, 4.0, 0.0);
            for i in 0..4 {
                pyib_array_set(base, i as f64, (i + 1) as f64);
            }
            let view = pyib_array_slice(base, 1.0, 4.0, 1.0);

            pyib_gc_init(std::ptr::null(), std::ptr::null(), 0);
            pyib_gc_roots_reset();
            // The base is deliberately *not* a root. Only the view is.
            pyib_gc_root_push(view, TAG_ARRAY_RUNTIME);
            force_collection();
            pyib_gc_safepoint();

            assert!(array_is_live(view), "the view was a root and was swept");
            assert!(
                array_is_live(base),
                "the base was swept while a view of it was live"
            );
            // Reading through the view is the property the marking exists for:
            // it dereferences the base's buffer.
            assert_eq!(pyib_array_get(view, 0.0), 2.0);
            assert_eq!(pyib_array_get(view, 2.0), 4.0);
        }
        empty_the_heap();
    }

    /// A generator's frame is reached through its id, and a frame nothing
    /// reaches is swept.
    ///
    /// The frame is two heap buffers the *generated module* owns, so the
    /// collector cannot find one for itself -- the tables are handed over by
    /// `pyib_gc_register_generators`. Both halves are here because they are one
    /// decision: frames used to be traced as roots, every unfinished one of
    /// them, which kept a generator nobody could reach alive along with
    /// everything in its frame. Marking through the id instead is what lets the
    /// sweep hand that row back, and it is also what this asserts -- the rooted
    /// generator's list survives, the unrooted one's does not.
    ///
    /// The row buffers are `malloc`'d rather than borrowed from this frame,
    /// because a swept row's buffers are freed by the collector.
    #[test]
    fn a_generator_is_traced_through_its_id_and_swept_without_one() {
        let _guard = tables();
        empty_the_heap();
        unsafe {
            let held = pyib_list_new();
            pyib_list_append(held, 7.0, TAG_INT);
            let orphaned = pyib_list_new();
            pyib_list_append(orphaned, 8.0, TAG_INT);

            // Two rows of one generator kind, two slots each: row 0 holds
            // `held` and is reachable, row 1 holds `orphaned` and is not.
            let rooted = frame(&[(held, TAG_LIST), (0.0, TAG_FLOAT)]);
            let unreachable = frame(&[(orphaned, TAG_LIST), (0.0, TAG_FLOAT)]);
            let mut value_rows = [rooted.0, unreachable.0];
            let mut tag_rows = [rooted.1, unreachable.1];
            let mut kinds = [0i32, 0i32];
            let mut finished = [0i32, 0i32];
            // Never 0: a fresh row starts at generation 1, and the id a handle
            // carries has to match the row it names.
            let mut generations = [1i32, 1i32];
            let mut links = [0i32, 0i32];
            let mut free_head = 0i32;
            let next_id = 2i32;
            let slot_counts = [2i32];

            // One more level of indirection than looks necessary, and it is not
            // an accident: the tables grow, so what the collector holds is the
            // address of each table *global* rather than the table.
            let mut values_table = value_rows.as_mut_ptr();
            let mut tags_table = tag_rows.as_mut_ptr();
            let mut kinds_table = kinds.as_mut_ptr();
            let mut finished_table = finished.as_mut_ptr();
            let mut generations_table = generations.as_mut_ptr();
            let mut links_table = links.as_mut_ptr();

            pyib_gc_init(std::ptr::null(), std::ptr::null(), 0);
            pyib_gc_register_generators(
                &mut values_table as *mut _ as *const u8,
                &mut tags_table as *mut _ as *const u8,
                &mut kinds_table as *mut _ as *const u8,
                &mut finished_table as *mut _ as *const u8,
                &next_id as *const i32 as *const u8,
                slot_counts.as_ptr() as *const u8,
                1,
                &mut generations_table as *mut _ as *const u8,
                &mut links_table as *mut _ as *const u8,
                &mut free_head as *mut i32 as *const u8,
            );
            pyib_gc_roots_reset();
            // The only root is the *generator*, not the list inside it.
            pyib_gc_root_push(packed_id(0, 1), TAG_GENERATOR);
            force_collection();
            pyib_gc_safepoint();

            assert!(
                list_is_live(held),
                "a list reachable only through a rooted generator's frame was swept"
            );
            assert!(
                !list_is_live(orphaned),
                "a generator nothing reaches kept its frame's contents alive"
            );
            assert!(value_rows[0] != std::ptr::null_mut(), "a rooted generator's frame was freed");
            assert_eq!(value_rows[1], std::ptr::null_mut(), "an unreachable frame was not freed");
            assert_eq!(finished[1], 1, "a swept row was not marked finished");
            assert_eq!(generations[1], 2, "a swept row kept its generation");
            assert_eq!(free_head, 2, "a swept row did not reach the free list");

            pyib_gc_register_generators(
                std::ptr::null(),
                std::ptr::null(),
                std::ptr::null(),
                std::ptr::null(),
                std::ptr::null(),
                std::ptr::null(),
                0,
                std::ptr::null(),
                std::ptr::null(),
                std::ptr::null(),
            );
            free(value_rows[0].cast());
            free(tag_rows[0].cast());
        }
        empty_the_heap();
    }

    /// The other half: an array no root reaches is swept.
    ///
    /// Without this the test above would pass on a collector that never sweeps
    /// arrays at all, which is exactly the mistake a new table invites.
    #[test]
    fn an_unreachable_array_is_swept() {
        let _guard = tables();
        empty_the_heap();
        unsafe {
            let orphan = pyib_array_new(0, 1, 4.0, 0.0);
            let kept = pyib_array_new(0, 1, 2.0, 0.0);

            pyib_gc_init(std::ptr::null(), std::ptr::null(), 0);
            pyib_gc_roots_reset();
            pyib_gc_root_push(kept, TAG_ARRAY_RUNTIME);
            force_collection();
            pyib_gc_safepoint();

            assert!(array_is_live(kept), "a rooted array was swept");
            assert!(!array_is_live(orphan), "an unreachable array survived");
        }
        empty_the_heap();
    }

    /// The point of runtime/sets.c, checked against real CPython output.
    ///
    /// Every expectation here was produced by running `list({...})` under
    /// CPython 3.12 rather than derived from the algorithm, which is what makes
    /// this a test of fidelity rather than of self-consistency. `[8, 1]` and
    /// `[7, 15, 23, 31]` are the ones that would pass under any insertion-order
    /// implementation and fail under a merely plausible hash: 8 lands in slot 0
    /// before 1, and the four multiples-of-eight-plus-seven collide and get
    /// laid out by the perturbation.
    #[test]
    fn a_set_iterates_in_cpythons_order() {
        let _tables = tables();
        for (input, expected) in [
            (vec![1.0, 2.0, 3.0], vec![1.0, 2.0, 3.0]),
            (vec![3.0, 1.0, 2.0], vec![1.0, 2.0, 3.0]),
            (vec![8.0, 1.0], vec![8.0, 1.0]),
            (vec![1.0, 8.0], vec![8.0, 1.0]),
            (vec![0.0, 8.0, 16.0], vec![0.0, 8.0, 16.0]),
            (vec![10.0, 2.0, 7.0], vec![10.0, 2.0, 7.0]),
            (vec![5.0, 4.0, 3.0, 2.0, 1.0], vec![1.0, 2.0, 3.0, 4.0, 5.0]),
            (vec![-1.0, -2.0, -3.0], vec![-3.0, -1.0, -2.0]),
            (vec![100.0, 200.0, 300.0], vec![200.0, 100.0, 300.0]),
            (vec![7.0, 15.0, 23.0, 31.0], vec![31.0, 15.0, 23.0, 7.0]),
        ] {
            assert_eq!(set_of(&input), expected, "for {input:?}");
        }
        // Twenty entries force two resizes, and the order has to survive both.
        let twenty: Vec<f64> = (0..20).map(|i| i as f64).collect();
        assert_eq!(set_of(&twenty), twenty);
    }

    /// Numbers compare and hash across their tags, so a set holds one of them.
    #[test]
    fn a_set_folds_equal_numbers_of_different_tags() {
        let _tables = tables();
        let set = unsafe { pyib_set_new() };
        assert!(unsafe { pyib_set_add(set, 1.0, TAG_INT) });
        assert!(!unsafe { pyib_set_add(set, 1.0, TAG_FLOAT) });
        assert!(!unsafe { pyib_set_add(set, 1.0, TAG_BOOL) });
        assert_eq!(unsafe { pyib_set_length(set) }, 1);
        assert!(unsafe { pyib_set_contains(set, 1.0, TAG_BOOL) });
    }

    /// A removed slot becomes a dummy rather than a hole, so a probe that ran
    /// past it still finds what is behind it. `16` sits behind `8`, which sits
    /// behind `0`, so removing the middle one is the case that breaks if a
    /// discard clears the slot outright.
    #[test]
    fn a_discard_leaves_the_probe_chain_walkable() {
        let _tables = tables();
        let set = unsafe { pyib_set_new() };
        for value in [0.0, 8.0, 16.0] {
            unsafe { pyib_set_add(set, value, TAG_INT) };
        }
        assert!(unsafe { pyib_set_discard(set, 8.0, TAG_INT) });
        assert!(!unsafe { pyib_set_discard(set, 8.0, TAG_INT) });
        assert!(unsafe { pyib_set_contains(set, 16.0, TAG_INT) });
        assert!(unsafe { pyib_set_contains(set, 0.0, TAG_INT) });
        assert_eq!(unsafe { pyib_set_length(set) }, 2);
        // The dummy is reusable: adding it back takes the slot it vacated, so
        // the order is the one it had before.
        unsafe { pyib_set_add(set, 8.0, TAG_INT) };
        let list = unsafe { pyib_set_to_list(set) };
        let items = unsafe {
            let index = row(list);
            let length = *pyib_list_lengths.add(index) as usize;
            let values = *pyib_list_value_ptrs.add(index);
            (0..length).map(|i| *values.add(i)).collect::<Vec<f64>>()
        };
        assert_eq!(items, vec![0.0, 8.0, 16.0]);
    }

    /// Equality is membership both ways, never slot by slot -- two equal sets
    /// built in different orders can have different tables.
    #[test]
    fn set_equality_ignores_the_table() {
        let _tables = tables();
        let a = unsafe { pyib_set_new() };
        let b = unsafe { pyib_set_new() };
        for value in [1.0, 8.0, 3.0] {
            unsafe { pyib_set_add(a, value, TAG_INT) };
        }
        for value in [3.0, 1.0, 8.0] {
            unsafe { pyib_set_add(b, value, TAG_INT) };
        }
        assert!(unsafe { pyib_set_equal(a, b) });
        unsafe { pyib_set_add(b, 9.0, TAG_INT) };
        assert!(!unsafe { pyib_set_equal(a, b) });
        assert!(unsafe { pyib_set_issubset(a, b) });
        assert!(!unsafe { pyib_set_issubset(b, a) });
    }

    #[test]
    fn set_operators_agree_with_python() {
        let _tables = tables();
        let a = unsafe { pyib_set_new() };
        let b = unsafe { pyib_set_new() };
        for value in [1.0, 2.0, 3.0] {
            unsafe { pyib_set_add(a, value, TAG_INT) };
        }
        for value in [2.0, 3.0, 4.0] {
            unsafe { pyib_set_add(b, value, TAG_INT) };
        }
        let members = |set: f64| -> Vec<f64> {
            let list = unsafe { pyib_set_to_list(set) };
            unsafe {
                let index = row(list);
                let length = *pyib_list_lengths.add(index) as usize;
                let values = *pyib_list_value_ptrs.add(index);
                (0..length).map(|i| *values.add(i)).collect()
            }
        };
        assert_eq!(members(unsafe { pyib_set_union(a, b) }), vec![1.0, 2.0, 3.0, 4.0]);
        assert_eq!(members(unsafe { pyib_set_intersection(a, b) }), vec![2.0, 3.0]);
        assert_eq!(members(unsafe { pyib_set_difference(a, b) }), vec![1.0]);
        assert_eq!(
            members(unsafe { pyib_set_symmetric_difference(a, b) }),
            vec![1.0, 4.0]
        );
    }

    /// A released row comes back, and the id that named it stops working.
    #[test]
    fn a_released_set_row_is_recycled() {
        let _tables = tables();
        let first = unsafe { pyib_set_new() };
        unsafe { pyib_set_add(first, 5.0, TAG_INT) };
        unsafe { pyib_set_release(first) };
        let second = unsafe { pyib_set_new() };
        assert_eq!(row(first), row(second));
        assert_ne!(first, second);
        assert_eq!(unsafe { pyib_set_length(second) }, 0);
    }

    #[test]
    fn deep_equality() {
        let _tables = tables();
        // Numbers and bools are one class, so `1 == True`; everything else has
        // to match tags, so `None == 0` is false even sharing a payload of 0.
        assert!(equal((1.0, TAG_FLOAT), (1.0, TAG_BOOL)));
        assert!(!equal((1.0, TAG_FLOAT), (2.0, TAG_FLOAT)));
        assert!(!equal((0.0, TAG_NONE), (0.0, TAG_FLOAT)));
        assert!(equal((0.0, TAG_NONE), (0.0, TAG_NONE)));

        let one_two: &[(f64, i32)] = &[(1.0, TAG_FLOAT), (2.0, TAG_FLOAT)];
        let one_three: &[(f64, i32)] = &[(1.0, TAG_FLOAT), (3.0, TAG_FLOAT)];
        let one: &[(f64, i32)] = &[(1.0, TAG_FLOAT)];
        let flat = install_lists(&[one_two, one_three, one_two, one]);
        let (a, b, copy_of_a, shorter) = (flat[0], flat[1], flat[2], flat[3]);
        // Each nests one of the lists above, so the recursion has a level to
        // walk; they are built second because they need those ids.
        let nested = install_lists(&[&[(a, TAG_LIST)], &[(copy_of_a, TAG_LIST)]]);

        // Distinct ids, equal contents: structural, not identity.
        assert!(equal((a, TAG_LIST), (copy_of_a, TAG_LIST)));
        assert!(!equal((a, TAG_LIST), (b, TAG_LIST)));
        assert!(!equal((a, TAG_LIST), (shorter, TAG_LIST)), "length differs");
        // Same elements, different tag: `[1, 2] == (1, 2)` is false in Python.
        assert!(!equal((a, TAG_LIST), (copy_of_a, TAG_TUPLE)));
        assert!(equal((a, TAG_TUPLE), (copy_of_a, TAG_TUPLE)));
        assert!(
            equal((nested[0], TAG_LIST), (nested[1], TAG_LIST)),
            "nested elements"
        );

        let ab: &[((f64, i32), (f64, i32))] =
            &[((1.0, TAG_FLOAT), (10.0, TAG_FLOAT)), ((2.0, TAG_FLOAT), (20.0, TAG_FLOAT))];
        let ba: &[((f64, i32), (f64, i32))] =
            &[((2.0, TAG_FLOAT), (20.0, TAG_FLOAT)), ((1.0, TAG_FLOAT), (10.0, TAG_FLOAT))];
        let changed: &[((f64, i32), (f64, i32))] =
            &[((1.0, TAG_FLOAT), (10.0, TAG_FLOAT)), ((2.0, TAG_FLOAT), (99.0, TAG_FLOAT))];
        let dicts = install_dicts(&[ab, ba, changed]);

        // Key order does not matter; a differing value does.
        assert!(equal((dicts[0], TAG_DICT), (dicts[1], TAG_DICT)));
        assert!(!equal((dicts[0], TAG_DICT), (dicts[2], TAG_DICT)));
        assert!(
            equal((dicts[0], TAG_DICT), (dicts[0], TAG_DICT)),
            "identical id"
        );
    }

    /// The one obligation `pyib_hash_value` owes `pyib_deep_equal`.
    ///
    /// Dict lookup probes by hash and only then compares, so equal values that
    /// hash apart are a lookup that silently misses -- a wrong answer, not a
    /// slow one. The converse is free: a collision only costs a comparison.
    ///
    /// Checked over every pair of a representative set rather than on chosen
    /// examples, because the arms that can break this are exactly the ones where
    /// equality crosses a representation boundary: `True == 1` spans two tags,
    /// `0.0 == -0.0` two bit patterns, and equal strings or tuples two ids.
    #[test]
    fn hash_agrees_with_deep_equal() {
        let _tables = tables();
        let hello = unsafe { pyib_str_new(b"hello".as_ptr(), 5) };
        let hello_again = unsafe { pyib_str_new(b"hello".as_ptr(), 5) };
        let world = unsafe { pyib_str_new(b"world".as_ptr(), 5) };
        assert_ne!(hello, hello_again, "the same text under two ids");

        let one_two: &[(f64, i32)] = &[(1.0, TAG_FLOAT), (2.0, TAG_FLOAT)];
        let one_two_again: &[(f64, i32)] = &[(1.0, TAG_FLOAT), (2.0, TAG_FLOAT)];
        let one_three: &[(f64, i32)] = &[(1.0, TAG_FLOAT), (3.0, TAG_FLOAT)];
        // A bool element beside the number it equals, so the numeric rule has to
        // hold inside a sequence too and not just at the top level.
        let true_two: &[(f64, i32)] = &[(1.0, TAG_BOOL), (2.0, TAG_FLOAT)];
        let seqs = install_lists(&[one_two, one_two_again, one_three, true_two]);

        let pairs: &[((f64, i32), (f64, i32))] =
            &[((1.0, TAG_FLOAT), (10.0, TAG_FLOAT))];
        let dicts = install_dicts(&[pairs, pairs]);

        let values: Vec<(f64, i32)> = vec![
            (1.0, TAG_FLOAT),
            (1.0, TAG_BOOL),
            (0.0, TAG_FLOAT),
            (-0.0, TAG_FLOAT),
            (0.0, TAG_BOOL),
            (2.0, TAG_FLOAT),
            (-1.5, TAG_FLOAT),
            (1e308, TAG_FLOAT),
            (0.0, TAG_NONE),
            (hello, TAG_STRING),
            (hello_again, TAG_STRING),
            (world, TAG_STRING),
            (seqs[0], TAG_LIST),
            (seqs[1], TAG_LIST),
            (seqs[2], TAG_LIST),
            (seqs[3], TAG_LIST),
            (seqs[0], TAG_TUPLE),
            (seqs[1], TAG_TUPLE),
            (dicts[0], TAG_DICT),
            (dicts[1], TAG_DICT),
        ];

        let hash = |value: (f64, i32)| unsafe { pyib_hash_value(value.0, value.1) };

        let mut equal_pairs = 0;
        for lhs in &values {
            // Reflexive, so a value always finds itself in its own dict.
            assert_eq!(hash(*lhs), hash(*lhs));
            for rhs in &values {
                if equal(*lhs, *rhs) {
                    equal_pairs += 1;
                    assert_eq!(
                        hash(*lhs),
                        hash(*rhs),
                        "{lhs:?} == {rhs:?} but they hash apart, so a dict \
                         keyed by one would not find the other"
                    );
                }
            }
        }
        // The set really does contain cross-representation equalities; without
        // this the loop above would pass on a set where nothing is equal.
        assert!(
            equal_pairs > values.len(),
            "expected equal pairs beyond the reflexive ones, got {equal_pairs}"
        );
    }

    /// Allocation and the three growth policies in `containers.c`.
    ///
    /// These were emitted logic until now, and the only way to reach them was to
    /// compile a program that happened to allocate enough. The policies differ
    /// between the id table and the element buffers, and the difference is easy
    /// to get wrong in a way no small program notices.
    #[test]
    fn container_growth() {
        let _tables = tables();
        // Past the initial id-table capacity of 256, so the outer arrays have to
        // realloc while ids keep resolving.
        //
        // Contiguous, not merely increasing: `pyib_list_new` hands ids out one
        // at a time, and holding the table lock means no other test is
        // allocating in between. This used to assert only `id > previous`,
        // because the string tests build lists for `join` and whichever thread
        // lost the race saw a gap -- the weakened assertion was a symptom of
        // the race the lock now removes, so it goes back to the stronger one.
        // Compared as *rows*, since the id also carries a generation. Nothing
        // is released in this test, so every row here is a fresh one and the
        // free list stays empty -- which is what makes them contiguous.
        let first = unsafe { pyib_list_new() };
        let mut previous = row(first);
        for _ in 0..400 {
            let id = unsafe { pyib_list_new() };
            assert_eq!(row(id), previous + 1, "rows are handed out one at a time");
            // Generation 0: nothing has been released, and Task 3 is what
            // bumps a generation on the way out.
            assert_eq!(id as u64 >> 32, 0, "a fresh row is at generation 0");
            previous = row(id);
        }
        // The first list is still readable after all that reallocation.
        unsafe {
            assert_eq!(*pyib_list_lengths.add(row(first)), 0);
            assert!(!(*pyib_list_value_ptrs.add(row(first))).is_null());
        }

        // A list grows past double in one step. The initial capacity is 8, so
        // reserving index 100 cannot be reached by doubling from the request --
        // this is the case `pyib_list_reserve` takes `max(2*cap, index+1)` for,
        // and a plain doubling would silently under-allocate.
        let big = unsafe { pyib_list_new() };
        unsafe {
            pyib_list_reserve(big, 100);
            let values = *pyib_list_value_ptrs.add(row(big));
            let tags = *pyib_list_tag_ptrs.add(row(big));
            for index in 0..=100usize {
                *values.add(index) = index as f64;
                *tags.add(index) = TAG_FLOAT;
            }
            *pyib_list_lengths.add(row(big)) = 101;
            assert_eq!(*values.add(100), 100.0);
        }
        // A structural compare walks all 101 elements, so a short buffer would
        // show up here rather than as a quiet out-of-bounds read.
        assert!(equal((big, TAG_LIST), (big, TAG_LIST)));

        // Dicts only ever grow one entry at a time, so plain doubling is enough
        // -- but it has to actually happen at the boundary.
        let dict = unsafe { pyib_dict_new() };
        let at = row(dict);
        unsafe {
            for index in 0..40 {
                pyib_dict_reserve(dict, index);
                *(*pyib_dict_key_values.add(at)).add(index as usize) = index as f64;
                *(*pyib_dict_key_tags.add(at)).add(index as usize) = TAG_FLOAT;
                *(*pyib_dict_values.add(at)).add(index as usize) = index as f64 * 2.0;
                *(*pyib_dict_value_tags.add(at)).add(index as usize) = TAG_FLOAT;
                *pyib_dict_lengths.add(at) = index + 1;
            }
            assert_eq!(*(*pyib_dict_values.add(at)).add(39), 78.0);
        }
    }

    /// A released row is handed out again, and a double release does not hand
    /// it out twice.
    ///
    /// The generation is bumped on release, so the id a row was handed out
    /// under stops naming it once it is recycled. The double-release guard
    /// matters regardless.
    #[test]
    fn released_rows_are_handed_back_once() {
        let _tables = tables();
        let first = unsafe { pyib_list_new() };
        unsafe { pyib_list_release(first) };
        let second = unsafe { pyib_list_new() };
        assert_eq!(row(first), row(second), "the row is handed out again");
        assert_ne!(first, second, "but not under the same id");

        // A double release must not put the row on the free list twice: two
        // holders of one row is the failure this guards.
        unsafe {
            pyib_list_release(second);
            pyib_list_release(second);
        }
        let third = unsafe { pyib_list_new() };
        let fourth = unsafe { pyib_list_new() };
        assert_ne!(row(third), row(fourth), "one release, one row back");
    }

    /// The generation a packed id carries, matching `pyib_id_gen_of`.
    fn gen_of(id: f64) -> u32 {
        ((id as u64) >> 32) as u32
    }

    /// Assert that a stale id no longer names its row: the row's generation
    /// column has moved on, which is the exact mismatch `pyib_id_index_checked`
    /// compares and traps on. Checked here rather than by calling the checked
    /// accessor, because the accessor is a `static inline` that would `exit(1)`
    /// the test process on the very trap it is proving exists.
    unsafe fn assert_stale(gens: *mut u32, stale: f64, index: usize) {
        assert_ne!(
            *gens.add(index),
            gen_of(stale),
            "the stale id still matches its row's generation, so the check would not catch it"
        );
    }

    /// One per recycling table: allocate, release, allocate again -- the row
    /// comes back, the id does not, and the stale id would be trapped. Before
    /// the generation bumps landed (Tasks 1-3) this failed vacuously, because
    /// the recycled row wore the same generation the stale id was issued with.
    #[test]
    fn a_stale_list_id_is_caught() {
        let _tables = tables();
        let first = unsafe { pyib_list_new() };
        unsafe { pyib_list_release(first) };
        let second = unsafe { pyib_list_new() };
        assert_eq!(row(first), row(second), "the row is handed out again");
        assert_ne!(first, second, "but not under the same id");
        unsafe { assert_stale(pyib_list_gens, first, row(first)) };
    }

    #[test]
    fn a_stale_dict_id_is_caught() {
        let _tables = tables();
        let first = unsafe { pyib_dict_new() };
        unsafe { pyib_dict_release(first) };
        let second = unsafe { pyib_dict_new() };
        assert_eq!(row(first), row(second), "the row is handed out again");
        assert_ne!(first, second, "but not under the same id");
        unsafe { assert_stale(pyib_dict_gens, first, row(first)) };
    }

    #[test]
    fn a_stale_slots_id_is_caught() {
        let _tables = tables();
        let first = unsafe { pyib_slots_new(3) };
        unsafe { pyib_slots_release(first) };
        let second = unsafe { pyib_slots_new(3) };
        assert_eq!(row(first), row(second), "the row is handed out again");
        assert_ne!(first, second, "but not under the same id");
        unsafe { assert_stale(pyib_slot_gens, first, row(first)) };
    }

    /// The newest recycling table, and the one that until recently had no
    /// generation at all: the object table was the generated module's, so a
    /// dead instance kept its row forever and a stale object id named exactly
    /// the instance it was issued for. Releasing an instance releases its slots
    /// too, which is why this asserts on both columns.
    #[test]
    fn a_stale_object_id_is_caught() {
        let _tables = tables();
        let first = unsafe { pyib_object_new(1, 3) };
        let attrs = unsafe { *pyib_object_attrs.add(row(first)) };
        unsafe { pyib_object_release(first) };
        let second = unsafe { pyib_object_new(1, 3) };
        assert_eq!(row(first), row(second), "the row is handed out again");
        assert_ne!(first, second, "but not under the same id");
        unsafe { assert_stale(pyib_object_gens, first, row(first)) };
        // The instance's storage went back with it, so the slots id the dead
        // instance held is stale as well -- releasing the row alone would leak
        // the buffers that are the bulk of what an instance costs.
        unsafe { assert_stale(pyib_slot_gens, attrs, row(attrs)) };
    }

    #[test]
    fn a_stale_string_id_is_caught() {
        let _tables = tables();
        let first = unsafe { pyib_str_new(b"stale".as_ptr(), 5) };
        unsafe { pyib_str_release(first) };
        let second = unsafe { pyib_str_new(b"fresh".as_ptr(), 5) };
        assert_eq!(row(first), row(second), "the row is handed out again");
        assert_ne!(first, second, "but not under the same id");
        unsafe { assert_stale(pyib_string_gens, first, row(first)) };
    }

    /// A row's cached hash belongs to its *occupant*, not to the row.
    ///
    /// `pyib_hash_value` keeps a string's hash in a column of the string table
    /// so a dict probe does not walk the bytes again, which is sound only
    /// because a buffer is never rewritten in place. A *recycled* row is the one
    /// way the content behind an index changes, so the answer has to change with
    /// it -- a stale hash here is a dict that cannot find a key it holds.
    #[test]
    fn a_recycled_row_hashes_its_new_content() {
        let _tables = tables();
        let first = unsafe { pyib_str_new(b"stale".as_ptr(), 5) };
        let stale_hash = unsafe { pyib_hash_value(first, TAG_STRING) };
        unsafe { pyib_str_release(first) };
        let second = unsafe { pyib_str_new(b"fresh".as_ptr(), 5) };
        assert_eq!(row(first), row(second), "the row is handed out again");
        let fresh_hash = unsafe { pyib_hash_value(second, TAG_STRING) };
        // Its own content, and the same answer a string built anywhere else
        // gives -- which is the property the dict actually depends on.
        let elsewhere = unsafe { pyib_str_new(b"fresh".as_ptr(), 5) };
        assert_eq!(fresh_hash, unsafe { pyib_hash_value(elsewhere, TAG_STRING) });
        assert_ne!(
            fresh_hash, stale_hash,
            "the recycled row kept the previous occupant's hash"
        );
    }

    /// The emitter looks functions up by name, so a duplicate row would make
    /// one of them unreachable and the shadowed signature silently wrong.
    #[test]
    fn signature_names_are_unique() {
        let mut names: Vec<&str> = RUNTIME_API.iter().map(|entry| entry.name).collect();
        names.sort_unstable();
        let count = names.len();
        names.dedup();
        assert_eq!(names.len(), count, "duplicate name in RUNTIME_API");
    }

    /// The column counterpart of the function link guard.
    ///
    /// A function missing or mistyped on either side of the ABI is a link error;
    /// a column cannot be checked that way -- C names a global without its
    /// element type -- so the header's `extern` declaration is parsed and
    /// compared against [`COLUMNS`] here. The 53cfd2d bug (widen on the emitter,
    /// still `int32_t` in the header and its readers) is exactly what this
    /// catches: change the header's spelling and this names the column.
    #[test]
    fn columns_match_the_runtime_header() {
        let header = include_str!("../runtime/core/pyib_rt.h");
        for column in COLUMNS {
            // The declaration the header actually carries, in whichever of the
            // two shapes it is written -- so a column declared with the *wrong*
            // one is found here and compared, rather than missed and skipped.
            let declared = header.lines().find_map(|line| {
                let rest = line.trim().strip_prefix("extern ")?;
                let rest = rest.split(';').next()?.trim();
                if let Some(head) = rest.strip_suffix(&format!("*{}", column.name)) {
                    return Some((Shape::Pointer, head.trim()));
                }
                rest.strip_suffix(&format!("{}[]", column.name))
                    .map(|head| (Shape::Array, head.trim()))
            });
            // Register-only columns have no `extern`: their width is pinned by
            // the typed parameter of the `pyib_gc_register_*` call that reaches
            // them, not by a declaration here.
            let Some((shape, ty)) = declared else {
                assert_ne!(
                    column.shape,
                    Shape::Array,
                    "{} is an Array column, so runtime/pyib_rt.h must declare it \
                     as `{} {}[]` -- there is no register call to pin it instead",
                    column.name,
                    column.elem.c_type(),
                    column.name
                );
                continue;
            };
            assert_eq!(
                shape, column.shape,
                "{} is declared {} in runtime/pyib_rt.h but COLUMNS says {:?}. \
                 The two link either way and disagree at the first read.",
                column.name,
                match shape {
                    Shape::Pointer => "as a pointer",
                    Shape::Array => "as an array",
                },
                column.shape
            );
            // `const` is the header's business, not the ABI's: a column the
            // runtime only reads may be declared const on that side whether or
            // not the emitter marks the global constant.
            let ty = ty.strip_prefix("const ").unwrap_or(ty);
            let want = column.elem.c_type();
            let want = want.strip_prefix("const ").unwrap_or(want);
            assert_eq!(
                ty, want,
                "{} is declared as {ty} in runtime/pyib_rt.h but COLUMNS says {want}",
                column.name,
            );
        }
    }
}
