//! What each builtin type's methods and attributes are, in one table.
//!
//! Adding a builtin type used to mean editing it into every place that asks a
//! question about one, and `Path` is the measurement: 38 sites across 12 files.
//! Three of those sites ask the *same* question in different words -- which code
//! handles `(receiver tag, member name)` -- and when they disagreed the compiler
//! broke in the two ways this file exists to prevent:
//!
//! * the lattice and the emitter disagreeing about a result type, so a chained
//!   call falls back over a receiver the first call had already proved;
//! * `can_emit` and the emitter disagreeing about coverage. Relaxed too far, a
//!   proven path reached `emit_method_call` and failed with "no class defines a
//!   method named 'mkdir'" -- during emission, where refusing is no longer an
//!   option. Left too strict, whole units keep the emitter path for a method the
//!   emitter handles perfectly well.
//!
//! So the answer lives once, here, and the three consumers read it. It sits in
//! `src/ir/` rather than beside the emitters for the reason everything here
//! does: this is a fact about the language, it depends on nothing but `std`, and
//! the emitter is a consumer of facts rather than their owner.
//!
//! What is deliberately *not* here: how to emit any of it. The table says a
//! `Path` has `mkdir` and that it evaluates to `Top`; `emit_path_method` says
//! what `mkdir` does. Names and types are the language's; code generation is the
//! back end's.

use super::tags::Tag;

/// One method of a builtin type.
pub struct Method {
    pub name: &'static str,
    /// What a call to it evaluates to. `Top` where the answer depends on the
    /// receiver's contents -- `list.pop` returns an element, and nothing tracks
    /// what a list holds.
    pub returns: Tag,
}

/// One builtin type's members.
pub struct BuiltinType {
    pub tag: Tag,
    pub methods: &'static [Method],
    /// Attributes read rather than called, with what they evaluate to.
    pub attributes: &'static [(&'static str, Tag)],
}

const fn method(name: &'static str, returns: Tag) -> Method {
    Method { name, returns }
}

/// `str`. `count` and `index` are shared with `list`: a receiver whose tag is
/// settled reaches the string versions, and one that is not stays on the list
/// path, which is where an unknown receiver has always gone.
static STR: BuiltinType = BuiltinType {
    tag: Tag::Str,
    methods: &[
        method("startswith", Tag::Bool),
        method("endswith", Tag::Bool),
        method("removeprefix", Tag::Str),
        method("removesuffix", Tag::Str),
        method("casefold", Tag::Str),
        method("expandtabs", Tag::Str),
        method("translate", Tag::Str),
        method("isidentifier", Tag::Bool),
        method("find", Tag::Int),
        method("rfind", Tag::Int),
        method("rindex", Tag::Int),
        method("lower", Tag::Str),
        method("upper", Tag::Str),
        method("title", Tag::Str),
        method("capitalize", Tag::Str),
        method("swapcase", Tag::Str),
        method("isalpha", Tag::Bool),
        method("isdecimal", Tag::Bool),
        method("isdigit", Tag::Bool),
        method("isnumeric", Tag::Bool),
        method("isalnum", Tag::Bool),
        method("isspace", Tag::Bool),
        method("islower", Tag::Bool),
        method("isupper", Tag::Bool),
        method("istitle", Tag::Bool),
        method("isascii", Tag::Bool),
        method("isprintable", Tag::Bool),
        method("strip", Tag::Str),
        method("lstrip", Tag::Str),
        method("rstrip", Tag::Str),
        method("split", Tag::List),
        method("join", Tag::Str),
        method("replace", Tag::Str),
        method("partition", Tag::Tuple),
        method("rpartition", Tag::Tuple),
        method("zfill", Tag::Str),
        method("center", Tag::Str),
        method("ljust", Tag::Str),
        method("rjust", Tag::Str),
        method("splitlines", Tag::List),
        method("rsplit", Tag::List),
        method("count", Tag::Number),
        method("index", Tag::Number),
        method("encode", Tag::Bytes),
    ],
    attributes: &[],
};

/// `list`, and `tuple`, which shares its two counting methods. A method that
/// mutates in place or returns an element answers `Top`: nothing tracks what a
/// container holds.
static LIST: BuiltinType = BuiltinType {
    tag: Tag::List,
    methods: &[
        method("append", Tag::Top),
        method("pop", Tag::Top),
        method("count", Tag::Number),
        method("index", Tag::Number),
        method("sort", Tag::Top),
        method("reverse", Tag::Top),
        method("insert", Tag::Top),
        method("remove", Tag::Top),
        method("clear", Tag::Top),
        method("extend", Tag::Top),
        method("copy", Tag::List),
    ],
    attributes: &[],
};

static DICT: BuiltinType = BuiltinType {
    tag: Tag::Dict,
    methods: &[
        // `.get`, `.setdefault` and `.pop` return a *value*, which is not
        // tracked; the views are lists, built fresh by
        // `emit_dict_keys_or_values` and `emit_dict_items`.
        method("get", Tag::Top),
        method("setdefault", Tag::Top),
        method("pop", Tag::Top),
        method("update", Tag::None),
        method("keys", Tag::List),
        method("values", Tag::List),
        method("items", Tag::List),
        method("popitem", Tag::Tuple),
        method("copy", Tag::Dict),
        method("clear", Tag::None),
        // `DICT_MERGE`'s update, which takes only a mapping.
        method("$merge", Tag::None),
        // Counter's and OrderedDict's (`collections_builtins.rs`).
        method("most_common", Tag::List),
        method("elements", Tag::List),
        method("total", Tag::Number),
        method("subtract", Tag::None),
        method("move_to_end", Tag::None),
    ],
    attributes: &[],
};

/// `set`. Every mutator answers `Top` because none of them produces anything a
/// caller uses; the four that build a new set answer `Set`, which is what lets
/// `a.union(b) | c` stay resolved rather than falling to a runtime dispatch.
static SET: BuiltinType = BuiltinType {
    tag: Tag::Set,
    methods: &[
        method("add", Tag::None),
        method("discard", Tag::None),
        method("remove", Tag::None),
        method("clear", Tag::None),
        method("update", Tag::None),
        method("union", Tag::Set),
        method("intersection", Tag::Set),
        method("difference", Tag::Set),
        method("symmetric_difference", Tag::Set),
        method("issubset", Tag::Bool),
        method("issuperset", Tag::Bool),
        method("copy", Tag::Set),
        method("__contains__", Tag::Bool),
    ],
    attributes: &[],
};

/// `pathlib.Path`. `open` reads the file in full, so what comes back is a
/// snapshot rather than a handle -- and it is the only thing `with` accepts.
static PATH: BuiltinType = BuiltinType {
    tag: Tag::Path,
    methods: &[
        method("mkdir", Tag::Top),
        method("exists", Tag::Bool),
        method("open", Tag::File),
        method("read_bytes", Tag::Bytes),
        method("read_text", Tag::Str),
    ],
    // `parent` chains: `p.parent.parent` stays a path all the way down, which is
    // what keeps the second read off the instance-attribute path.
    attributes: &[("parent", Tag::Path), ("name", Tag::Str)],
};

/// An open file being read, which for pyib is its contents: `.read()` is a
/// retag and `.close()` has nothing to release.
static FILE: BuiltinType = BuiltinType {
    tag: Tag::File,
    methods: &[method("read", Tag::Str), method("close", Tag::None)],
    attributes: &[],
};

/// A file open for writing. No `read`: the handle is write-only, and a `.read()`
/// that returned the empty string would be a fabricated answer rather than a
/// missing feature.
///
/// `write` answers the character count, which is what CPython returns and what
/// a program can compare against `len()` — not the byte count that actually
/// went to the stream.
static WFILE: BuiltinType = BuiltinType {
    tag: Tag::WFile,
    methods: &[
        method("write", Tag::Int),
        method("writelines", Tag::None),
        method("close", Tag::None),
        method("flush", Tag::None),
        method("fileno", Tag::Int),
        method("isatty", Tag::Bool),
    ],
    attributes: &[],
};

/// `csv.writer` and `csv.DictWriter`.
///
/// One table for both, because the tag does not distinguish them — the runtime
/// row does, by whether it carries field names. Calling `writeheader` on a
/// plain writer is therefore a runtime error rather than a compile one, which
/// is the price of one tag; the alternative was a second tag whose only job was
/// to make that one mistake earlier.
/// A compiled pattern, and one match from it.
///
/// `p.match(s)` and `p.search(s)` answer a match *or* `None`, which is not one
/// tag -- `Tag::Top` is the honest lattice answer and the emitter builds the
/// pair. `m.group()` is the same one level down, for a group that did not take
/// part.
static PATTERN: BuiltinType = BuiltinType {
    tag: Tag::Pattern,
    methods: &[
        method("search", Tag::Top),
        method("match", Tag::Top),
        method("fullmatch", Tag::Top),
        method("findall", Tag::List),
        method("sub", Tag::Str),
        method("subn", Tag::Tuple),
        method("split", Tag::List),
    ],
    attributes: &[],
};

static MATCH: BuiltinType = BuiltinType {
    tag: Tag::Match,
    methods: &[
        method("group", Tag::Top),
        method("groups", Tag::Tuple),
        method("start", Tag::Int),
        method("end", Tag::Int),
        method("span", Tag::Tuple),
    ],
    attributes: &[],
};

static CSVWRITER: BuiltinType = BuiltinType {
    tag: Tag::CsvWriter,
    methods: &[
        method("writerow", Tag::None),
        method("writerows", Tag::None),
        method("writeheader", Tag::None),
    ],
    attributes: &[],
};

/// How a `Path.open(mode)` call means to use the file.
///
/// Only the modes pyib can honour are here. `"r+"`, `"w+"` and `"x"` are absent
/// rather than approximated: the first two need a handle that reads *and*
/// writes, which the two file tags deliberately cannot express, and `"x"` needs
/// an exclusive-create failure to be catchable, which needs `OSError`. Naming
/// one is a compile error, which is information; treating it as `"w"` would
/// silently truncate a file the program meant to protect.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum OpenMode {
    Read,
    Write,
    Append,
}

impl OpenMode {
    /// The tag a file opened this way wears.
    pub fn tag(self) -> Tag {
        match self {
            OpenMode::Read => Tag::File,
            OpenMode::Write | OpenMode::Append => Tag::WFile,
        }
    }
}

/// The mode a `Path.open` argument names, or `None` if pyib does not model it.
///
/// `"b"` and `"t"` are accepted; the suffix is stripped rather than matched
/// exactly so `"rb"` and `"br"` both work, as they do in CPython. The two do
/// not collapse to the same behaviour, though: `open_binary` reads the `b`
/// back out, and a text-mode read translates newlines where a binary one does
/// not.
pub fn open_mode(text: &str) -> Option<OpenMode> {
    let base: String = text.chars().filter(|c| *c != 'b' && *c != 't').collect();
    match base.as_str() {
        "" | "r" => Some(OpenMode::Read),
        "w" => Some(OpenMode::Write),
        "a" => Some(OpenMode::Append),
        _ => None,
    }
}

/// Whether a mode string asks for *binary*, so a read must not translate
/// newlines. The one fact `open_mode` deliberately drops: a string is bytes
/// either way, but text mode turns `\r\n` into `\n` on the way in.
pub fn open_binary(text: &str) -> bool {
    text.contains('b')
}

/// `argparse.ArgumentParser`. Both methods are emitted from a compile-time
/// registry indexed by the parser's id rather than called, which is why the tag
/// alone is not enough to route them -- see `can_emit`.
static ARGPARSER: BuiltinType = BuiltinType {
    tag: Tag::Argparser,
    methods: &[
        method("add_argument", Tag::None),
        method("parse_args", Tag::Top),
    ],
    attributes: &[],
};

/// An exception instance. Two attributes, both fixed: the args tuple is built
/// when the instance is, and `__cause__` is an instance or `None`.
static EXCEPTION: BuiltinType = BuiltinType {
    tag: Tag::Exception,
    methods: &[],
    attributes: &[("args", Tag::Tuple), ("__cause__", Tag::Top), ("value", Tag::Top)],
};

/// `numpy.ndarray`, the v0 subset. DESIGN.md *Arrays* has the scope.
///
/// Array views, element scalars and reductions share the Array descriptor tag.
/// `.item()` alone extracts a Python number; shape/strides are tuples and dtype
/// metadata is an immutable NumpyDtype value.
static ARRAY: BuiltinType = BuiltinType {
    tag: Tag::Array,
    methods: &[
        method("sum", Tag::Array),
        method("mean", Tag::Array),
        method("min", Tag::Array),
        method("max", Tag::Array),
        method("copy", Tag::Array),
        method("round", Tag::Array),
        method("tolist", Tag::Top),
        method("astype", Tag::Array),
        method("item", Tag::Number),
        method("reshape", Tag::Array),
        // Boolean reductions retain their NumPy scalar dtype and shape.
        method("any", Tag::Array),
        method("all", Tag::Array),
        method("argmax", Tag::Array),
        method("argmin", Tag::Array),
        method("transpose", Tag::Array),
        method("swapaxes", Tag::Array),
        method("squeeze", Tag::Array),
        method("var", Tag::Array),
        method("std", Tag::Array),
    ],
    attributes: &[
        ("shape", Tag::Tuple),
        ("strides", Tag::Tuple),
        ("itemsize", Tag::Int),
        ("ndim", Tag::Int),
        ("size", Tag::Int),
        ("dtype", Tag::NumpyDtype),
        ("T", Tag::Array),
    ],
};

/// A Tk widget: what `tkinter.Tk()`/`Label`/`Button` return. `DESIGN.md#tkinter` Stage 1.
static WIDGET: BuiltinType = BuiltinType {
    tag: Tag::Widget,
    methods: &[
        method("pack", Tag::None),
        method("grid", Tag::None),
        method("place", Tag::None),
        method("pack_forget", Tag::None),
        method("grid_forget", Tag::None),
        method("place_forget", Tag::None),
        method("mainloop", Tag::None),
        method("invoke", Tag::None),
        method("destroy", Tag::None),
        method("get", Tag::Str),
        method("cget", Tag::Str),
        method("configure", Tag::None),
        method("config", Tag::None),
        method("insert", Tag::None),
        method("delete", Tag::None),
        method("icursor", Tag::None),
        method("see", Tag::None),
        method("curselection", Tag::List),
        method("size", Tag::Int),
        method("create_line", Tag::Int),
        method("create_rectangle", Tag::Int),
        method("create_oval", Tag::Int),
        method("create_text", Tag::Int),
        method("coords", Tag::Str),
        method("move", Tag::None),
        method("add_command", Tag::None),
        method("add_cascade", Tag::None),
        method("add_separator", Tag::None),
        method("title", Tag::None),
        method("geometry", Tag::None),
        method("minsize", Tag::None),
        method("maxsize", Tag::None),
        method("resizable", Tag::None),
        method("withdraw", Tag::None),
        method("deiconify", Tag::None),
        method("overrideredirect", Tag::None),
        method("protocol", Tag::None),
        method("after", Tag::Str),
        method("after_cancel", Tag::None),
        method("bind", Tag::None),
        method("unbind", Tag::None),
        method("winfo_width", Tag::Int),
        method("winfo_height", Tag::Int),
        method("winfo_toplevel", Tag::Str),
        method("winfo_children", Tag::List),
        method("winfo_class", Tag::Str),
        method("winfo_exists", Tag::Bool),
        method("winfo_ismapped", Tag::Bool),
        method("winfo_x", Tag::Str),
        method("winfo_y", Tag::Str),
        method("winfo_rootx", Tag::Str),
        method("winfo_rooty", Tag::Str),
        method("lift", Tag::None),
        method("tkraise", Tag::None),
        method("lower", Tag::None),
        method("update", Tag::None),
        method("update_idletasks", Tag::None),
        method("after_idle", Tag::None),
        method("transient", Tag::None),
        method("iconify", Tag::None),
        method("state", Tag::Str),
        method("attributes", Tag::None),
        method("bell", Tag::None),
        method("clipboard_clear", Tag::None),
        method("clipboard_append", Tag::None),
        method("clipboard_get", Tag::Str),
        method("selection_clear", Tag::None),
        method("selection_get", Tag::Str),
        method("focus_set", Tag::None),
        method("grab_set", Tag::None),
        method("add", Tag::None),
        method("forget", Tag::None),
        method("selection_set", Tag::None),
        method("selection_includes", Tag::Bool),
        method("nearest", Tag::Int),
        method("activate", Tag::None),
        method("bbox", Tag::Str),
        method("index", Tag::Int),
        method("set", Tag::None),
        method("mark_set", Tag::None),
        method("mark_get", Tag::Str),
        method("mark_names", Tag::List),
        method("tag_add", Tag::None),
        method("tag_configure", Tag::None),
        method("tag_remove", Tag::None),
        method("tag_names", Tag::List),
        method("tag_ranges", Tag::List),
        method("search", Tag::Str),
        method("create_image", Tag::Int),
        method("create_polygon", Tag::Int),
        method("itemcget", Tag::Str),
        method("itemconfigure", Tag::None),
        method("tag_bind", Tag::None),
        method("find_all", Tag::List),
        method("add_checkbutton", Tag::None),
        method("add_radiobutton", Tag::None),
        method("entrycget", Tag::Str),
        method("entryconfigure", Tag::None),
        method("post", Tag::None),
        method("unpost", Tag::None),
        method("panecget", Tag::Str),
        method("paneconfigure", Tag::None),
        method("pack_info", Tag::Str),
        method("grid_info", Tag::Str),
        method("place_info", Tag::Str),
        method("grid_columnconfigure", Tag::None),
        method("grid_rowconfigure", Tag::None),
        method("grid_propagate", Tag::None),
        method("bind_all", Tag::None),
        method("bind_class", Tag::None),
        method("bindtags", Tag::List),
        method("nametowidget", Tag::Widget),
        method("register", Tag::Str),
        method("deletecommand", Tag::None),
        method("send", Tag::Str),
        method("winfo_viewable", Tag::Bool),
        method("winfo_parent", Tag::Str),
        method("winfo_manager", Tag::Str),
        method("winfo_reqwidth", Tag::Int),
        method("winfo_reqheight", Tag::Int),
        method("winfo_geometry", Tag::Str),
        method("createfilehandler", Tag::None),
        method("deletefilehandler", Tag::None),
    ],
    attributes: &[],
};

/// A Tk variable (`StringVar` etc.).
static VAR: BuiltinType = BuiltinType {
    tag: Tag::Var,
    methods: &[
        method("get", Tag::Top),
        method("set", Tag::None),
        method("trace_add", Tag::Str),
        method("trace_remove", Tag::None),
        method("trace_info", Tag::List),
    ],
    attributes: &[],
};

static IMAGE: BuiltinType = BuiltinType {
    tag: Tag::Image,
    methods: &[
        method("width", Tag::Int),
        method("height", Tag::Int),
        method("type", Tag::Str),
        method("copy", Tag::Top),
        method("zoom", Tag::Top),
        method("subsample", Tag::Top),
        method("get", Tag::Str),
        method("put", Tag::None),
        method("write", Tag::None),
    ],
    attributes: &[("width", Tag::Int), ("height", Tag::Int)],
};

/// A Python `complex`: the two attributes only. Everything else -- arithmetic,
/// `abs()` -- is an operator or a builtin, not a method of the type.
static COMPLEX: BuiltinType = BuiltinType {
    tag: Tag::Complex,
    methods: &[],
    attributes: &[("real", Tag::Float), ("imag", Tag::Float)],
};

/// A suspended generator. `send` is a step that delivers a value to the
/// `yield` it resumes, so it evaluates to whatever comes back out -- `Top`,
/// like `next()`. `close` evaluates to `None`, and `throw` never evaluates to
/// anything at all: it leaves with an exception in flight.
static GENERATOR: BuiltinType = BuiltinType {
    tag: Tag::Generator,
    methods: &[
        method("send", Tag::Top),
        method("close", Tag::None),
        method("throw", Tag::Top),
    ],
    attributes: &[],
};

static NUMPY_DTYPE: BuiltinType = BuiltinType {
    tag: Tag::NumpyDtype,
    methods: &[method("type", Tag::Array)],
    attributes: &[("name", Tag::Str), ("kind", Tag::Str), ("char", Tag::Str), ("str", Tag::Str),
        ("byteorder", Tag::Str), ("itemsize", Tag::Int), ("alignment", Tag::Int), ("num", Tag::Int),
        ("type", Tag::NumpyDtype), ("isnative", Tag::Bool), ("hasobject", Tag::Bool),
        ("__name__", Tag::Str), ("__module__", Tag::Str)],
};

/// `bytes`: what `str.encode`, `bytes(...)` and `Path.read_bytes` give back.
/// Indexing, iteration and `len` are the list machinery it is stored in;
/// `decode` is its one method.
static BYTES: BuiltinType = BuiltinType {
    tag: Tag::Bytes,
    methods: &[method("decode", Tag::Str)],
    attributes: &[],
};

static BYTEARRAY: BuiltinType = BuiltinType {
    tag: Tag::Bytearray,
    methods: &[
        method("decode", Tag::Str),
        method("append", Tag::None),
        method("extend", Tag::None),
        method("pop", Tag::Int),
        method("clear", Tag::None),
        method("copy", Tag::Bytearray),
        method("reverse", Tag::None),
    ],
    attributes: &[],
};

static MEMORYVIEW: BuiltinType = BuiltinType {
    tag: Tag::Memoryview,
    methods: &[
        method("tobytes", Tag::Bytes),
        method("tolist", Tag::List),
        method("release", Tag::None),
    ],
    attributes: &[
        ("readonly", Tag::Bool),
        ("nbytes", Tag::Int),
        ("itemsize", Tag::Int),
        ("ndim", Tag::Int),
        ("format", Tag::Str),
        ("obj", Tag::Top),
        ("shape", Tag::Tuple),
        ("strides", Tag::Tuple),
    ],
};

static TYPES: &[&BuiltinType] = &[
    &BYTES, &BYTEARRAY, &MEMORYVIEW, &STR, &LIST, &DICT, &SET, &PATH, &FILE, &WFILE, &CSVWRITER, &ARGPARSER, &EXCEPTION, &ARRAY,
    &WIDGET, &VAR, &IMAGE, &COMPLEX, &GENERATOR, &PATTERN, &MATCH, &NUMPY_DTYPE,
];

/// The table for a settled receiver tag, if it names a builtin type.
///
/// `Tuple` reads `list`'s: the two share storage and every method a tuple
/// supports is one of the counting pair.
pub fn type_of(tag: Tag) -> Option<&'static BuiltinType> {
    let tag = match tag {
        Tag::Tuple => Tag::List,
        other => other,
    };
    TYPES.iter().copied().find(|builtin| builtin.tag == tag)
}

/// The method `receiver.name(...)` resolves to, where the receiver is settled.
pub fn method_of(receiver: Tag, name: &str) -> Option<&'static Method> {
    // Tuple storage shares the list table, but tuple instances only inherit
    // count/index. In particular a NamedTuple's own `extend` must never reach
    // the mutating list implementation.
    if receiver == Tag::Tuple && !matches!(name, "count" | "index") {
        return None;
    }
    type_of(receiver)?.methods.iter().find(|method| method.name == name)
}

/// What `receiver.name` evaluates to, for an attribute rather than a method.
pub fn attribute_of(receiver: Tag, name: &str) -> Option<Tag> {
    type_of(receiver)?
        .attributes
        .iter()
        .find(|(attribute, _)| *attribute == name)
        .map(|(_, tag)| *tag)
}

/// Whether any builtin type has a member of this name.
///
/// The question a guard asks about an *unsettled* receiver: a name that some
/// builtin claims cannot be sent to the instance-attribute path on a receiver
/// the lattice could not settle, because the two are not interchangeable.
pub fn any_type_has_member(name: &str) -> bool {
    TYPES.iter().any(|builtin| {
        builtin.methods.iter().any(|method| method.name == name)
            || builtin.attributes.iter().any(|(attribute, _)| *attribute == name)
    })
}

/// Whether any builtin type reads a member of this name as an *attribute*.
///
/// Narrower than `any_type_has_member` on purpose, and the difference is what
/// `infer_attr_tags` needs. A method name is never produced by a `GetAttr` --
/// `s.upper()` lowers to a `CallMethod`, receiver and all -- so a class
/// attribute called `items` is not in danger of being confused with `dict.items`
/// by an attribute *read*. An attribute name is: `p.name` on a `Path` the
/// lattice could not settle is a real read, and the builtins table owns its
/// answer.
pub fn any_type_has_attribute(name: &str) -> bool {
    TYPES
        .iter()
        .any(|builtin| builtin.attributes.iter().any(|(attribute, _)| *attribute == name))
}

/// Method names of one builtin type, for the emitter's own predicates.
pub fn has_method(tag: Tag, name: &str) -> bool {
    method_of(tag, name).is_some()
}
