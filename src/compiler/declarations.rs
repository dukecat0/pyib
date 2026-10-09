//! Frontend adapters normalize declarations once, after module pruning.
//! Downstream consumers read this snapshot rather than rescanning opcodes.
use super::*;

#[derive(Clone, Debug)]
pub(crate) struct Signature {
    pub name: String,
    pub parameters: Vec<String>,
    pub generator: bool,
    pub location: Location,
}
#[derive(Clone, Debug)]
pub(crate) enum Location {
    Source(crate::frontend::hir::Span),
    Bytecode(Vec<usize>),
}
pub(crate) struct Declarations {
    pub classes: HashMap<String, ClassInfo>,
    pub signatures: Vec<Signature>,
    pub function_names: HashSet<String>,
    pub defaults: HashMap<String, Vec<JsonValue>>,
    pub globals: BTreeSet<String>,
    pub string_ids: HashMap<String, usize>,
    pub strings: Vec<String>,
    pub capabilities: (bool, bool, bool),
}
impl Declarations {
    pub fn from_frontend(
        units: &[CodeUnit],
        source: Option<&crate::frontend::SourceProgram>,
        imported: &HashSet<String>,
    ) -> Self {
        let _timer = crate::telemetry::Span::new("declarations");
        let classes = collect_classes(units);
        let function_names = units
            .iter()
            .filter(|u| !u.is_module_body)
            .map(|u| u.name.clone())
            .collect();
        let signatures = units
            .iter()
            .filter(|u| !u.is_module_body && !classes.contains_key(&u.name))
            .map(|u| Signature {
                name: u.name.clone(),
                parameters: u.varnames.iter().take(u.arg_count).cloned().collect(),
                generator: u.is_generator,
                location: source
                    .and_then(|s| s.locations.get(&u.name))
                    .copied()
                    .map(Location::Source)
                    .unwrap_or_else(|| {
                        Location::Bytecode(u.instructions.iter().map(|i| i.offset).collect())
                    }),
            })
            .collect();
        let mut globals = collect_module_globals(units, &function_names, &classes, imported);
        let (mut string_ids, mut strings) = collect_string_constants(units);
        let mut capabilities = scan_list_dict_usage(units);
        if let Some(source) = source {
            globals.extend(source.globals.iter().cloned());
            for s in &source.strings {
                intern_string(&mut string_ids, &mut strings, s);
            }
            capabilities.0 |= source.uses_list;
            capabilities.1 |= source.uses_dict;
            capabilities.2 |= source.uses_set;
        }
        Self {
            classes,
            signatures,
            function_names,
            defaults: collect_function_defaults(units),
            globals,
            string_ids,
            strings,
            capabilities,
        }
    }
}
