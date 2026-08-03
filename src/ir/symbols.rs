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

use std::collections::{HashMap, HashSet};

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
    /// Qualified names of every generator function.
    generators: HashSet<String>,
    /// Qualified names of every unit that gets an emitted function -- which is
    /// every unit except a class body, plus the synthesised main body.
    emitted_units: HashSet<String>,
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
        }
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

    /// Whether `qualname` is a function a static call can seed parameters for.
    ///
    /// A generator is excluded deliberately: it is built with a different shape
    /// and the IR path refuses it, so seeding its parameters would claim a fact
    /// about a unit this path never emits.
    pub fn is_static_callee(&self, qualname: &str) -> bool {
        self.emitted_units.contains(qualname) && !self.generators.contains(qualname)
    }
}

/// `module:name`, the key shape every table here is written in.
fn qualify(module: &str, name: &str) -> String {
    format!("{module}:{name}")
}
