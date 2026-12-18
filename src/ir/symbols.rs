//! What a bare name in one module refers to across the whole program.
//!
//! Split out of `CompilerState` so the whole-program IR pipeline can run without
//! an LLVM context. Every field here was already a `CompilerState` field, and
//! every one of them is a pure analysis result computed before the emitter
//! exists -- the only reason name resolution lived on the emitter's state was
//! that the state was where facts went.
//!
//! `CompilerState::resolve_symbol` now delegates here, so there is one
//! implementation rather than one per consumer.

use super::tags::Tag;
use std::collections::{HashMap, HashSet};

/// What a member of a *builtin* module is, as far as lowering has to care.
///
/// The registry in `src/compiler/stdlib.rs` is the authority and keeps the
/// emitters, the arities and the availability rules; this is the shape of the
/// answer, carried here so the lowerer can decide whether `os.path.join` is a
/// callable without an LLVM context in reach.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum MemberShape {
    /// A constant or a value built where it is read: `os.sep`, `os.environ`.
    Value(Tag),
    /// A callable, with the tag every call yields, or `Top` where it depends on
    /// the arguments.
    Callable(Tag),
}

/// The program's name bindings, as the tag pipeline needs to see them.
///
/// Built once per compile, after pruning and after the analysis passes that
/// produce each field, and read-only from then on.
#[derive(Debug, Default)]
pub struct Symbols {
    /// `from m import f` bindings: `importer:f` -> `m:f`.
    aliases: HashMap<String, String>,
    /// Qualified names of every unit that is a function.
    function_names: HashSet<String>,
    /// Qualified names of every class.
    class_names: HashSet<String>,
    /// Qualified names of every module-level variable.
    module_globals: HashSet<String>,
    /// Qualified module globals some `del` unbinds (`lower::deleted_globals`).
    deleted_globals: HashSet<String>,
    /// Qualified names of every generator function.
    generators: HashSet<String>,
    /// Bare method names whose *every* implementation is a generator.
    ///
    /// A method call cannot be resolved to one unit -- that is what dispatch is
    /// -- so "does this build a generator" is only answerable for the name as a
    /// whole. It matters because the answer decides which loop shape drives the
    /// result, and dispatch otherwise merges its branches into an untagged
    /// value: the emitter puts the tag back for exactly this reason.
    generator_methods: HashSet<String>,
    /// Qualified names of every unit that gets an emitted function -- which is
    /// every unit except a class body, plus the synthesised main body.
    emitted_units: HashSet<String>,
    /// `import m` bindings: `importer:m` -> the module `m` names. Distinct from
    /// `aliases`, which binds a *member*; this binds the module itself, and the
    /// `LOAD_ATTR` that follows is what picks a member out of it.
    module_refs: HashMap<String, String>,
    /// Every module a reference can name: the local ones compiled alongside the
    /// script, and pyib's builtin ones.
    known_modules: HashSet<String>,
    /// Members of the builtin modules, keyed `os.path.join`. Only the available
    /// ones: a member this target does not have must not resolve.
    builtin_members: HashMap<String, MemberShape>,
    /// Bare names of the builtin exception classes.
    builtin_exceptions: HashSet<String>,
    /// Qualified names of user-defined exception classes.
    custom_exceptions: HashSet<String>,
    /// Every enum member name (including aliases) for `Tag::Enum` inference.
    /// `Color.RED` is `GetAttr` on `Class` with `RED`; without this the lattice
    /// leaves the result `Top` and `Color.RED.name` sees `Top` rather than `Enum`.
    enum_members: HashSet<String>,
    /// Names a class body binds as a method, a property, or a class-level
    /// constant -- everything an attribute read could resolve to that is not
    /// an instance attribute. `infer_attr_tags` may not claim one.
    class_members: HashSet<String>,
    /// Bare names declared `@staticmethod` or `@classmethod`.
    ///
    /// What they change is what the call binds first: a static method binds
    /// nothing and a classmethod binds the receiver's *class*, where an
    /// ordinary method binds the receiver itself. `Program::closed_methods`
    /// therefore may not claim one -- its rule is that a method call's receiver
    /// fills parameter 0, which for these two is not true.
    unbound_methods: HashSet<String>,
    /// Names needing descriptor-aware assignment dispatch. Unrelated classes
    /// can still use the same name for an ordinary instance field.
    property_names: HashSet<String>,
    string_classes: HashSet<String>,
    tuple_classes: HashSet<String>,
    opaque_methods: HashSet<String>,
}

impl Symbols {
    pub fn new(
        aliases: HashMap<String, String>,
        function_names: HashSet<String>,
        class_names: HashSet<String>,
        module_globals: HashSet<String>,
        generators: HashSet<String>,
        emitted_units: HashSet<String>,
    ) -> Self {
        Symbols {
            aliases,
            function_names,
            class_names,
            module_globals,
            generators,
            emitted_units,
            generator_methods: HashSet::new(),
            deleted_globals: HashSet::new(),
            module_refs: HashMap::new(),
            known_modules: HashSet::new(),
            builtin_members: HashMap::new(),
            builtin_exceptions: HashSet::new(),
            custom_exceptions: HashSet::new(),
            enum_members: HashSet::new(),
            class_members: HashSet::new(),
            unbound_methods: HashSet::new(),
            property_names: HashSet::new(),
            string_classes: HashSet::new(),
            tuple_classes: HashSet::new(),
            opaque_methods: HashSet::new(),
        }
    }

    /// The module tables, added separately because they answer a different
    /// question from the rest: not "what does this name mean" but "which names
    /// are modules at all".
    pub fn with_modules(
        mut self,
        module_refs: HashMap<String, String>,
        known_modules: HashSet<String>,
        builtin_members: HashMap<String, MemberShape>,
    ) -> Self {
        self.module_refs = module_refs;
        self.known_modules = known_modules;
        self.builtin_members = builtin_members;
        self
    }

    /// Which names are exception classes.
    ///
    /// Two sets because they are keyed differently, exactly as the emitter's
    /// lookup is: a builtin is written bare (`ValueError`) and a user-defined
    /// subclass is qualified (`mymod:BadInput`). The emitter keeps the table
    /// itself, because what it reads out of it is the class *code*, which is
    /// assigned over the whole compile; this only has to answer whether a name
    /// is one at all.
    pub fn with_exceptions(
        mut self,
        builtin_exceptions: HashSet<String>,
        custom_exceptions: HashSet<String>,
    ) -> Self {
        self.builtin_exceptions = builtin_exceptions;
        self.custom_exceptions = custom_exceptions;
        self
    }

    /// Whether the bare `name`, read inside `module`, is an exception class.
    pub fn is_exception_class(&self, module: &str, name: &str) -> bool {
        self.builtin_exceptions.contains(name)
            || self.custom_exceptions.contains(&self.resolve(module, name))
    }

    /// The module `name` refers to inside `module`, for `import m` and friends.
    pub fn module_ref(&self, module: &str, name: &str) -> Option<&str> {
        self.module_refs.get(&qualify(module, name)).map(String::as_str)
    }

    /// Whether the program can hold NumPy arrays at all -- the same test as
    /// the emitter's `uses_arrays`. Only then can an untyped comparison be
    /// elementwise.
    pub fn uses_arrays(&self) -> bool {
        self.known_modules.contains("numpy") || self.known_modules.contains("pyib_capi")
    }

    pub fn is_module(&self, name: &str) -> bool {
        self.known_modules.contains(name)
    }

    /// `os.path.join`, if this target provides it.
    pub fn builtin_member(&self, qualified: &str) -> Option<MemberShape> {
        self.builtin_members.get(qualified).copied()
    }

    /// Whether `qualname` names a module-level variable with storage.
    pub fn is_module_global(&self, qualname: &str) -> bool {
        self.module_globals.contains(qualname)
    }

    pub fn with_deleted_globals(mut self, names: HashSet<String>) -> Self {
        self.deleted_globals = names;
        self
    }

    pub fn is_deleted_global(&self, qualname: &str) -> bool {
        self.deleted_globals.contains(qualname)
    }

    pub fn is_class(&self, qualname: &str) -> bool {
        self.class_names.contains(qualname)
    }

    /// Whether `qualname` is a generator function, which is *built* at its call
    /// site rather than called.
    pub fn is_generator(&self, qualname: &str) -> bool {
        self.generators.contains(qualname)
    }

    /// Method names every class implements with a generator.
    pub fn with_generator_methods(mut self, names: HashSet<String>) -> Self {
        self.generator_methods = names;
        self
    }

    /// Whether `obj.name(...)` builds a generator whichever class `obj` is.
    ///
    /// Deliberately all-or-nothing: one non-generator implementation and the
    /// result is a value whose kind the receiver decides, which no compile-time
    /// tag can stand for.
    pub fn is_generator_method(&self, name: &str) -> bool {
        self.generator_methods.contains(name)
    }

    pub fn with_enum_members(mut self, members: HashSet<String>) -> Self {
        self.enum_members = members;
        self
    }

    /// Names a class body binds as something other than an instance attribute.
    ///
    /// What `infer_attr_tags` has to exclude. An attribute's type is joined
    /// from the stores to it, and none of a method, a property, or a class
    /// constant is a store: `p.name` on a class with a `name` property reads a
    /// *call*, and the join would answer with the type of some unrelated
    /// `self.name = ...` in another class. A name in here is refused rather
    /// than guessed.
    pub fn with_unbound_methods(mut self, names: HashSet<String>) -> Self {
        self.unbound_methods = names;
        self
    }

    /// Whether `name` is declared `@staticmethod` or `@classmethod` anywhere.
    pub fn is_unbound_method(&self, name: &str) -> bool {
        self.unbound_methods.contains(name)
    }

    pub fn with_class_members(mut self, names: HashSet<String>) -> Self {
        self.class_members = names;
        self
    }

    pub fn is_class_member(&self, name: &str) -> bool {
        self.class_members.contains(name)
    }

    /// Whether some class overrides `__setattr__`. Then `obj.x = v` is the
    /// call `type(obj).__setattr__(obj, "x", v)` it is in Python, and lowers
    /// to one (see `lower_attribute_store`); without one every store is the
    /// raw slot write `object.__setattr__` makes, and keeps its fast path.
    pub fn has_setattr_hook(&self) -> bool {
        self.class_members.contains("__setattr__")
    }

    /// Whether some class is a context manager. Then `with m:` calls
    /// `m.__enter__()` and `m.__exit__(...)` as Python does (see `BEFORE_WITH`
    /// in lowering); without one the only manager is a file, which needs
    /// neither call.
    pub fn has_context_managers(&self) -> bool {
        self.class_members.contains("__enter__") || self.class_members.contains("__exit__")
    }

    pub fn with_properties(mut self, names: HashSet<String>) -> Self {
        self.property_names = names;
        self
    }

    pub fn is_property_name(&self, name: &str) -> bool {
        self.property_names.contains(name)
    }

    pub fn with_string_classes(mut self, names: HashSet<String>) -> Self {
        self.string_classes = names;
        self
    }

    pub fn constructed_tag(&self, module: &str, name: &str) -> Tag {
        let resolved = if name.contains(':') { self.resolve_key(name) } else { self.resolve(module, name) };
        if self.string_classes.contains(&resolved) { Tag::Str }
        else if self.tuple_classes.contains(&resolved) { Tag::Tuple }
        else { Tag::Object }
    }

    pub fn with_tuple_classes(mut self, names: HashSet<String>) -> Self {
        self.tuple_classes = names;
        self
    }

    pub fn has_tuple_classes(&self) -> bool { !self.tuple_classes.is_empty() }

    pub fn dynamic_class_result(&self) -> Tag {
        if self.string_classes.is_empty() && self.tuple_classes.is_empty() { Tag::Object } else { Tag::Top }
    }

    pub fn is_enum_member(&self, name: &str) -> bool {
        self.enum_members.contains(name)
    }

    /// The key a bare name refers to inside `module`.
    ///
    /// A definition in the module itself wins over an import of the same name,
    /// matching the common case where a `def` follows the import and rebinds it.
    /// pyib resolves names without tracking statement order, so the reverse
    /// ordering -- importing over an earlier local definition -- is not modelled.
    pub fn resolve(&self, module: &str, name: &str) -> String {
        self.resolve_key(&qualify(module, name))
    }

    /// `resolve` for a key that is already qualified.
    pub fn resolve_key(&self, start: &str) -> String {
        let mut key = start.to_owned();
        // Aliases chain whenever a package re-exports: the script's `from pkg
        // import f` reaches `pkg:f`, and the package's own `from .api import f`
        // carries it the rest of the way to `pkg.api:f`. Bounded by the number
        // of aliases so a cycle cannot spin.
        for _ in 0..=self.aliases.len() {
            if self.function_names.contains(&key)
                || self.class_names.contains(&key)
                || self.module_globals.contains(&key)
            {
                return key;
            }
            match self.aliases.get(&key) {
                Some(next) => key = next.clone(),
                None => return key,
            }
        }
        key
    }

    /// Whether `qualname` names a unit this compile emits at all -- a plain
    /// function, a class's method, or a generator. `is_static_callee` answers
    /// the narrower call-graph question and deliberately excludes generators;
    /// name *resolution* wants both, because a genexp inside a genexp has to
    /// find the inner unit by its qualname.
    pub fn names_unit(&self, qualname: &str) -> bool {
        self.emitted_units.contains(qualname)
    }

    /// Whether `qualname` is a function a static call can seed parameters for.
    ///
    /// A generator is excluded deliberately: it is built with a different shape
    /// and the IR path refuses it, so seeding its parameters would claim a fact
    /// about a unit this path never emits.
    pub fn with_opaque_methods(mut self, names: HashSet<String>) -> Self {
        self.opaque_methods = names;
        self
    }

    pub fn is_opaque_method(&self, name: &str) -> bool { self.opaque_methods.contains(name) }

    pub fn is_raw_method(&self, name: &str) -> bool {
        self.function_names.contains(name) && name.rsplit_once('.')
            .is_some_and(|(class, _)| self.class_names.contains(class))
    }

    pub fn is_static_callee(&self, qualname: &str) -> bool {
        self.emitted_units.contains(qualname) && !self.generators.contains(qualname)
    }
}

/// `module:name`, the key shape every table here is written in.
fn qualify(module: &str, name: &str) -> String {
    format!("{module}:{name}")
}
