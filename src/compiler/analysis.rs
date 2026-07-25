use super::*;

pub(crate) fn validate_supported_unit(unit: &CodeUnit) -> Result<(), String> {
    for instruction in &unit.instructions {
        if !is_supported_opcode(&instruction.opname) {
            return Err(error_at(
                instruction,
                "opcode is not supported by native lowering",
            ));
        }
        if instruction.opname == "LOAD_CONST" {
            validate_const(instruction)?;
        }
    }
    Ok(())
}

pub(crate) fn validate_const(instruction: &PyInstruction) -> Result<(), String> {
    match &instruction.argval {
        JsonValue::String(_) => Ok(()),
        JsonValue::Array(values) => values
            .iter()
            .try_for_each(|value| validate_json_const(instruction, value)),
        _ => const_number(instruction).map(|_| ()),
    }
}

pub(crate) fn validate_json_const(instruction: &PyInstruction, value: &JsonValue) -> Result<(), String> {
    match value {
        JsonValue::String(_) | JsonValue::Number(_) | JsonValue::Bool(_) | JsonValue::Null => {
            Ok(())
        }
        _ => Err(error_at(instruction, "constant type is not supported")),
    }
}

pub(crate) fn const_number(instruction: &PyInstruction) -> Result<f64, String> {
    match &instruction.argval {
        JsonValue::Number(number) => number
            .as_f64()
            .ok_or_else(|| error_at(instruction, "numeric constant is not supported")),
        JsonValue::Bool(value) => Ok(if *value { 1.0 } else { 0.0 }),
        JsonValue::Null => Ok(0.0),
        JsonValue::String(value) if value.starts_with("<code object ") => Ok(0.0),
        JsonValue::String(_) => Err(error_at(instruction, "internal error: expected string ID")),
        _ => Err(error_at(instruction, "constant type is not supported")),
    }
}

pub(crate) fn const_runtime_value<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
) -> Result<RuntimeValue<'ctx>, String> {
    if let JsonValue::String(value) = &instruction.argval {
        if !value.starts_with("<code object ") {
            let id = *state.string_ids.get(value).ok_or_else(|| {
                error_at(instruction, "string constant missing from string table")
            })?;
            return Ok(RuntimeValue {
                value: state.f64_type.const_float(id as f64),
                tag: tag_const(state, TAG_STRING),
            });
        }
    }

    Ok(RuntimeValue {
        value: state.f64_type.const_float(const_number(instruction)?),
        tag: tag_const(state, const_tag(instruction)),
    })
}

pub(crate) fn const_array_values<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
) -> Result<Vec<RuntimeValue<'ctx>>, String> {
    let values = instruction
        .argval
        .as_array()
        .ok_or_else(|| error_at(instruction, "LIST_EXTEND source constant is not an array"))?;
    values
        .iter()
        .map(|value| const_json_runtime_value(state, instruction, value))
        .collect()
}

pub(crate) fn const_json_runtime_value<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
    value: &JsonValue,
) -> Result<RuntimeValue<'ctx>, String> {
    match value {
        JsonValue::Number(number) => {
            Ok(RuntimeValue {
                value: state.f64_type.const_float(number.as_f64().ok_or_else(|| {
                    error_at(instruction, "numeric list constant is not supported")
                })?),
                tag: tag_const(state, TAG_NUMBER),
            })
        }
        JsonValue::Bool(value) => Ok(RuntimeValue {
            value: state.f64_type.const_float(if *value { 1.0 } else { 0.0 }),
            tag: tag_const(state, TAG_BOOL),
        }),
        JsonValue::Null => Ok(RuntimeValue {
            value: state.f64_type.const_float(0.0),
            tag: tag_const(state, TAG_NONE),
        }),
        JsonValue::String(text) => {
            let id = *state.string_ids.get(text).ok_or_else(|| {
                error_at(
                    instruction,
                    "string list constant missing from string table",
                )
            })?;
            Ok(RuntimeValue {
                value: state.f64_type.const_float(id as f64),
                tag: tag_const(state, TAG_STRING),
            })
        }
        JsonValue::Array(_) | JsonValue::Object(_) => Err(error_at(
            instruction,
            "nested constant list extension is not supported",
        )),
    }
}

pub(crate) fn const_tag(instruction: &PyInstruction) -> u64 {
    match instruction.argval {
        JsonValue::Bool(_) => TAG_BOOL,
        JsonValue::Null => TAG_NONE,
        JsonValue::String(ref value) if !value.starts_with("<code object ") => TAG_STRING,
        _ => TAG_NUMBER,
    }
}

pub(crate) fn tag_const<'ctx>(state: &CompilerState<'ctx>, tag: u64) -> IntValue<'ctx> {
    state.i32_type.const_int(tag, false)
}

pub(crate) fn none_value<'ctx>(state: &CompilerState<'ctx>) -> RuntimeValue<'ctx> {
    RuntimeValue {
        value: state.f64_type.const_float(0.0),
        tag: tag_const(state, TAG_NONE),
    }
}

/// Return tag per function, or `None` where the returns disagree.
///
/// This is only a hint: the tag itself travels at runtime in the `{payload,
/// tag}` return struct. Call sites use the hint to keep compile-time dispatch
/// when a function's type is unambiguous, and fall back to the runtime tag when
/// it isn't. Seeding with `None` (rather than a concrete tag) keeps the fixpoint
/// conservative for mutually recursive functions.
pub(crate) fn infer_function_return_tags(units: &[CodeUnit]) -> HashMap<String, Option<u64>> {
    let mut tags = units
        .iter()
        .filter(|unit| !unit.is_module_body)
        .map(|unit| (unit.name.clone(), None))
        .collect::<HashMap<_, _>>();

    loop {
        let mut changed = false;
        for unit in units.iter().filter(|unit| !unit.is_module_body) {
            let tag = infer_unit_return_tag(unit, &tags);
            if tags.get(&unit.name).copied() != Some(tag) {
                tags.insert(unit.name.clone(), tag);
                changed = true;
            }
        }

        if !changed {
            break;
        }
    }

    tags
}

pub(crate) fn infer_unit_return_tag(
    unit: &CodeUnit,
    function_return_tags: &HashMap<String, Option<u64>>,
) -> Option<u64> {
    let mut stack: Vec<Option<u64>> = Vec::new();
    let mut locals: HashMap<String, Option<u64>> = HashMap::new();
    let mut call_targets: Vec<CallTarget> = Vec::new();
    let mut return_tags = Vec::new();

    for instruction in &unit.instructions {
        match instruction.opname.as_str() {
            "LOAD_CONST" => {
                let tag = if instruction.argval.as_array().is_some() {
                    TAG_TUPLE
                } else {
                    const_tag(instruction)
                };
                stack.push(Some(tag));
            }
            "LOAD_SMALL_INT" => stack.push(Some(TAG_NUMBER)),
            "LOAD_NAME" | "LOAD_FAST" | "LOAD_GLOBAL" => {
                if instruction.opname != "LOAD_FAST" {
                    if let Some(name) = extract_name(instruction) {
                        if let Some(target) = infer_call_target(&name, function_return_tags) {
                            call_targets.push(target);
                            continue;
                        }
                        stack.push(locals.get(&name).copied().flatten());
                        continue;
                    }
                }

                let tag =
                    extract_name(instruction).and_then(|name| locals.get(&name).copied().flatten());
                stack.push(tag);
            }
            "STORE_NAME" | "STORE_FAST" | "STORE_GLOBAL" => {
                let value = stack.pop().flatten();
                if let Some(name) = extract_name(instruction) {
                    locals.insert(name, value);
                }
            }
            "UNARY_NEGATIVE" => {
                let _ = stack.pop();
                stack.push(Some(TAG_NUMBER));
            }
            "UNARY_NOT" => {
                let _ = stack.pop();
                stack.push(Some(TAG_BOOL));
            }
            "COPY" => {
                let depth = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let copied = (depth >= 1 && depth <= stack.len())
                    .then(|| stack[stack.len() - depth])
                    .flatten();
                stack.push(copied);
            }
            "BINARY_OP" => {
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                stack.push(infer_binary_result_tag(
                    instruction.argrepr.as_str(),
                    lhs,
                    rhs,
                ));
            }
            "BINARY_ADD" => {
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                stack.push(infer_binary_result_tag("+", lhs, rhs));
            }
            "INPLACE_ADD" => {
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                stack.push(infer_binary_result_tag("+=", lhs, rhs));
            }
            "BINARY_MODULO" => {
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                stack.push(infer_binary_result_tag("%", lhs, rhs));
            }
            "BINARY_SUBTRACT" | "BINARY_MULTIPLY" | "INPLACE_MULTIPLY" | "BINARY_FLOOR_DIVIDE" => {
                let _ = stack.pop();
                let _ = stack.pop();
                stack.push(Some(TAG_NUMBER));
            }
            "COMPARE_OP" | "CONTAINS_OP" | "IS_OP" => {
                let _ = stack.pop();
                let _ = stack.pop();
                stack.push(Some(TAG_BOOL));
            }
            "FORMAT_VALUE" => {
                let _ = stack.pop();
                stack.push(Some(TAG_STRING));
            }
            "BUILD_STRING" => {
                let count = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                for _ in 0..count {
                    let _ = stack.pop();
                }
                stack.push(Some(TAG_STRING));
            }
            "BUILD_LIST" | "BUILD_TUPLE" => {
                let count = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                for _ in 0..count {
                    let _ = stack.pop();
                }
                stack.push(Some(if instruction.opname == "BUILD_TUPLE" {
                    TAG_TUPLE
                } else {
                    TAG_LIST
                }));
            }
            "UNPACK_SEQUENCE" => {
                let count = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let _ = stack.pop();
                for _ in 0..count {
                    stack.push(None);
                }
            }
            "SWAP" => {
                let depth = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let len = stack.len();
                if depth >= 2 && depth <= len {
                    stack.swap(len - 1, len - depth);
                }
            }
            "BUILD_MAP" => {
                let count = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                for _ in 0..(count * 2) {
                    let _ = stack.pop();
                }
                stack.push(Some(TAG_DICT));
            }
            "BUILD_CONST_KEY_MAP" => {
                let count = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let _ = stack.pop();
                for _ in 0..count {
                    let _ = stack.pop();
                }
                stack.push(Some(TAG_DICT));
            }
            "LIST_EXTEND" => {
                let _ = stack.pop();
                let _ = stack.pop();
                stack.push(Some(TAG_LIST));
            }
            "BUILD_SLICE" => {
                let argc = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                for _ in 0..argc {
                    let _ = stack.pop();
                }
                stack.push(Some(TAG_SLICE));
            }
            "BINARY_SLICE" => {
                let _ = stack.pop();
                let _ = stack.pop();
                let _ = stack.pop();
                stack.push(Some(TAG_LIST));
            }
            "BINARY_SUBSCR" => {
                let index_tag = stack.pop().flatten();
                let container_tag = stack.pop().flatten();
                if index_tag == Some(TAG_SLICE) {
                    stack.push(Some(TAG_LIST));
                } else {
                    stack.push((container_tag == Some(TAG_STRING)).then_some(TAG_STRING));
                }
            }
            "STORE_SUBSCR" => {
                let _ = stack.pop();
                let _ = stack.pop();
                let _ = stack.pop();
            }
            "LOAD_ATTR" | "LOAD_METHOD" => {
                let receiver_tag = stack.pop().flatten();
                if let Some(name) = extract_name(instruction) {
                    match name.as_str() {
                        "append" | "pop" | "count" | "index" | "sort" | "reverse" => {
                            stack.push(receiver_tag);
                            call_targets.push(CallTarget::ListMethod(name));
                        }
                        _ if is_string_method(&name) => {
                            stack.push(receiver_tag);
                            call_targets.push(CallTarget::StringMethod(name));
                        }
                        "format" => {
                            stack.push(receiver_tag);
                            call_targets.push(CallTarget::Format);
                        }
                        _ => stack.push(None),
                    }
                } else {
                    stack.push(None);
                }
            }
            "CALL" | "CALL_FUNCTION" | "CALL_METHOD" => {
                let argc = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let mut args = Vec::with_capacity(argc);
                for _ in 0..argc {
                    args.push(stack.pop().flatten());
                }
                args.reverse();

                let result_tag = match call_targets.pop() {
                    Some(CallTarget::Print)
                    | Some(CallTarget::Len)
                    | Some(CallTarget::Sum)
                    | Some(CallTarget::Abs)
                    | Some(CallTarget::Int)
                    | Some(CallTarget::Float) => Some(TAG_NUMBER),
                    // min/max return an *element*, so the result tag is
                    // whatever the sequence holds, not necessarily a number.
                    Some(CallTarget::Min) | Some(CallTarget::Max) => None,
                    Some(CallTarget::Range) => Some(TAG_RANGE),
                    Some(CallTarget::List) | Some(CallTarget::Reversed) => Some(TAG_LIST),
                    Some(CallTarget::Tuple) => Some(TAG_TUPLE),
                    Some(CallTarget::Str) => Some(TAG_STRING),
                    Some(CallTarget::Exit) => None,
                    Some(CallTarget::Format) => {
                        let _ = stack.pop();
                        Some(TAG_STRING)
                    }
                    Some(CallTarget::UserFunction(name)) => {
                        function_return_tags.get(&name).copied().flatten()
                    }
                    Some(CallTarget::ListMethod(name)) => {
                        let _ = stack.pop();
                        match name.as_str() {
                            "append" | "count" | "index" | "sort" | "reverse" => Some(TAG_NUMBER),
                            "pop" => None,
                            _ => None,
                        }
                    }
                    // Constructing an instance yields TAG_OBJECT. A method's
                    // return tag is not resolved here, since the receiver's
                    // class is a runtime property.
                    Some(CallTarget::Class(_)) => Some(TAG_OBJECT),
                    Some(CallTarget::Method(_)) => {
                        let _ = stack.pop();
                        None
                    }
                    Some(CallTarget::BuildClass) => Some(TAG_NUMBER),
                    Some(CallTarget::ModuleRef(_)) => None,
                    // Every `os.path` function returns a string.
                    Some(CallTarget::Builtin(_)) => Some(TAG_STRING),
                    // `.get()` may return the default, of any type.
                    Some(CallTarget::DictMethod(_)) => {
                        let _ = stack.pop();
                        None
                    }
                    Some(CallTarget::StringMethod(name)) => {
                        // Pops the receiver the LOAD_ATTR pushed back.
                        let _ = stack.pop();
                        match name.as_str() {
                            "startswith" | "endswith" => Some(TAG_BOOL),
                            "split" => Some(TAG_LIST),
                            _ => Some(TAG_STRING),
                        }
                    }
                    None => None,
                };

                stack.push(result_tag);
            }
            "POP_TOP" => {
                let _ = stack.pop();
            }
            "RETURN_CONST" => return_tags.push(const_tag(instruction)),
            "RETURN_VALUE" => {
                if let Some(tag) = stack.pop().flatten() {
                    return_tags.push(tag);
                }
            }
            _ => {}
        }
    }

    // `None` here means "unknown", and the call site reads the tag the callee
    // actually returned. Disagreeing returns land there; so does a unit with no
    // return opcode at all, which 3.12 does not emit (falling off the end
    // compiles to `RETURN_CONST None`) but which costs nothing to be safe about.
    let first_tag = return_tags.first().copied()?;
    return_tags
        .iter()
        .all(|tag| *tag == first_tag)
        .then_some(first_tag)
}

pub(crate) fn infer_call_target(
    name: &str,
    function_return_tags: &HashMap<String, Option<u64>>,
) -> Option<CallTarget> {
    match name {
        "print" => Some(CallTarget::Print),
        "range" => Some(CallTarget::Range),
        "len" => Some(CallTarget::Len),
        "sum" => Some(CallTarget::Sum),
        "min" => Some(CallTarget::Min),
        "max" => Some(CallTarget::Max),
        "abs" => Some(CallTarget::Abs),
        "int" => Some(CallTarget::Int),
        "float" => Some(CallTarget::Float),
        "str" => Some(CallTarget::Str),
        "list" => Some(CallTarget::List),
        "tuple" => Some(CallTarget::Tuple),
        "reversed" => Some(CallTarget::Reversed),
        "exit" | "quit" => Some(CallTarget::Exit),
        _ if function_return_tags.contains_key(name) => {
            Some(CallTarget::UserFunction(name.to_owned()))
        }
        _ => None,
    }
}

pub(crate) fn infer_binary_result_tag(symbol: &str, lhs: Option<u64>, rhs: Option<u64>) -> Option<u64> {
    match symbol {
        "+" | "+=" if lhs == Some(TAG_STRING) || rhs == Some(TAG_STRING) => Some(TAG_STRING),
        "%" | "%=" if lhs == Some(TAG_STRING) => Some(TAG_STRING),
        // `/` joins when the left side is a Path, so it only yields a number
        // when the left side is known to be one. Claiming TAG_NUMBER regardless
        // made a function returning `Path(a) / b` report a number, and the
        // caller then rendered the path's string id as a float.
        "/" | "/=" if lhs == Some(TAG_PATH) => Some(TAG_PATH),
        "/" | "/=" => (lhs == Some(TAG_NUMBER)).then_some(TAG_NUMBER),
        "+" | "+=" | "-" | "-=" | "*" | "*=" | "//" | "//=" | "%" | "%=" => Some(TAG_NUMBER),
        _ => None,
    }
}

/// Names bound at module level that need to live in LLVM globals.
///
/// Module-level variables used to be allocas in `py_main`, so a function
/// reading one got a fresh zeroed local instead: `LIMIT = 5` followed by `def
/// f(): return LIMIT` evaluated `LIMIT` as 0. Functions and classes are excluded
/// because they are already resolved by name at their load site, so their
/// `STORE_NAME` only ever writes a placeholder.
pub(crate) fn collect_module_globals(
    units: &[CodeUnit],
    function_names: &HashSet<String>,
    classes: &HashMap<String, ClassInfo>,
    imported: &HashSet<String>,
) -> BTreeSet<String> {
    let mut names = BTreeSet::new();
    for unit in units {
        for instruction in &unit.instructions {
            // A module body binds with STORE_NAME; a function that declares
            // `global x` binds the same variable with STORE_GLOBAL, and may be
            // the only place it is ever assigned.
            let binds = match instruction.opname.as_str() {
                "STORE_NAME" => unit.is_module_body,
                "STORE_GLOBAL" => true,
                _ => false,
            };
            if !binds {
                continue;
            }
            let Some(name) = extract_name(instruction) else {
                continue;
            };
            let key = qualify(&unit.module, &name);
            // An import binds with STORE_NAME too, but the name lives in the
            // exporting module; giving the importer its own global would shadow
            // the real one with an uninitialised copy.
            if function_names.contains(&key) || classes.contains_key(&key) || imported.contains(&key)
            {
                continue;
            }
            names.insert(key);
        }
    }
    names
}

/// Names this unit reaches as module-level globals rather than as its own
/// locals. CPython has already made the decision: inside a function a global
/// read is `LOAD_GLOBAL` and a local is `LOAD_FAST`, so the opcode is exact.
pub(crate) fn collect_unit_global_names(unit: &CodeUnit) -> BTreeSet<String> {
    let module_level = unit.is_module_body;
    let mut names = BTreeSet::new();
    for instruction in &unit.instructions {
        let is_global_access = match instruction.opname.as_str() {
            "LOAD_GLOBAL" | "STORE_GLOBAL" => true,
            "LOAD_NAME" | "STORE_NAME" => module_level,
            _ => false,
        };
        if is_global_access {
            if let Some(name) = extract_name(instruction) {
                names.insert(name);
            }
        }
    }
    names
}

pub(crate) fn collect_variable_names(unit: &CodeUnit) -> BTreeSet<String> {
    let mut vars = BTreeSet::new();
    for instruction in &unit.instructions {
        if matches!(
            instruction.opname.as_str(),
            "LOAD_NAME" | "STORE_NAME" | "LOAD_FAST" | "STORE_FAST" | "LOAD_GLOBAL"
                | "STORE_GLOBAL"
        ) {
            if let Some(name) = extract_name(instruction) {
                if !matches!(
                    name.as_str(),
                    "print"
                        | "range"
                        | "len"
                        | "sum"
                        | "min"
                        | "max"
                        | "abs"
                        | "int"
                        | "float"
                        | "str"
                        | "list"
                        | "tuple"
                        | "reversed"
                        | "exit"
                        | "quit"
                ) && !name.is_empty()
                {
                    vars.insert(name);
                }
            }
        }
    }
    vars
}

pub(crate) fn collect_fast_index_names(unit: &CodeUnit) -> BTreeMap<usize, String> {
    unit.varnames
        .iter()
        .enumerate()
        .map(|(index, name)| (index, name.clone()))
        .collect()
}

/// A symbol's key: every function, class, and module global is stored under
/// `module:name` so two modules can define the same name.
pub(crate) fn qualify(module: &str, name: &str) -> String {
    format!("{module}:{name}")
}

/// Split a qualified unit name into `(module, scope)`. Unit names are
/// `<module>:<qualname>`, e.g. `mymod:Greeter.hello`.
pub(crate) fn split_unit_name(name: &str) -> (&str, &str) {
    match name.split_once(':') {
        Some(parts) => parts,
        None => ("__main__", name),
    }
}

/// `co_name` out of a code object's repr, e.g. `<code object f at 0x...>` -> `f`.
/// The bridge stringifies code objects that way (`normalize` in
/// `python_bridge.rs`), and units are keyed by `co_name`.
pub(crate) fn code_object_name(repr: &str) -> Option<&str> {
    repr.strip_prefix("<code object ")?.split(' ').next()
}

/// Import bindings, read off each module body.
///
/// Returns `(aliases, module_refs)`: `from m import f` binds `importer:f` to
/// `m:f`, while `import m` binds `importer:m` to the module `m` so a later
/// `m.f` can be resolved. Both are compile-time only -- no module object exists
/// at runtime -- which is why an import of something pyib cannot see (a stdlib
/// module) leaves no binding and fails at the use site instead.
pub(crate) fn collect_import_aliases(
    units: &[CodeUnit],
    known_modules: &HashSet<String>,
) -> (HashMap<String, String>, HashMap<String, String>) {
    let mut aliases = HashMap::new();
    let mut module_refs = HashMap::new();

    for unit in units {
        let significant: Vec<&PyInstruction> = unit
            .instructions
            .iter()
            .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
            .collect();
        let mut imported: Option<String> = None;
        for (index, instruction) in significant.iter().enumerate() {
            match instruction.opname.as_str() {
                "IMPORT_NAME" => {
                    let source = extract_name(instruction).unwrap_or_default();
                    imported = known_modules.contains(&source).then_some(source);
                    // `import m` binds the module itself, so a STORE_NAME
                    // directly after belongs to the module, not to a member.
                    // `import os.path` binds only `os`, and the submodule is
                    // then reached by attribute access, so the binding names the
                    // root package rather than the dotted module.
                    if let (Some(source), Some(next)) = (&imported, significant.get(index + 1)) {
                        if next.opname == "STORE_NAME" {
                            if let Some(local) = extract_name(next) {
                                let root = source.split('.').next().unwrap_or(source);
                                let bound = if local == root { root } else { source };
                                module_refs
                                    .insert(qualify(&unit.module, &local), bound.to_owned());
                            }
                        }
                    }
                }
                "IMPORT_FROM" => {
                    let (Some(source), Some(member)) = (&imported, extract_name(instruction))
                    else {
                        continue;
                    };
                    // The binding name comes from the STORE_NAME that follows,
                    // which is what `as` changes.
                    let Some(local) = significant
                        .get(index + 1)
                        .filter(|next| next.opname == "STORE_NAME")
                        .and_then(|next| extract_name(next))
                    else {
                        continue;
                    };
                    aliases.insert(qualify(&unit.module, &local), qualify(source, &member));
                }
                _ => {}
            }
        }
    }

    (aliases, module_refs)
}

/// Reject a name that is both imported and bound again in the same module.
///
/// Python rebinds such a name at runtime, so which binding is live depends on
/// where you are in the module body. pyib resolves names statically and has no
/// notion of that ordering, so either choice would be wrong somewhere. Failing
/// is the only answer that is never silently wrong.
pub(crate) fn check_import_shadowing(
    units: &[CodeUnit],
    aliases: &HashMap<String, String>,
    module_refs: &HashMap<String, String>,
    function_names: &HashSet<String>,
    classes: &HashMap<String, ClassInfo>,
) -> Result<(), String> {
    let imported = |key: &str| aliases.contains_key(key) || module_refs.contains_key(key);

    for unit in units {
        if !unit.is_module_body {
            continue;
        }
        let significant: Vec<&PyInstruction> = unit
            .instructions
            .iter()
            .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
            .collect();
        for (index, instruction) in significant.iter().enumerate() {
            if instruction.opname != "STORE_NAME" {
                continue;
            }
            let Some(name) = extract_name(instruction) else {
                continue;
            };
            let key = qualify(&unit.module, &name);
            if !imported(&key) {
                continue;
            }
            // The import's own binding is the STORE_NAME right after it.
            let is_the_import = significant
                .get(index.wrapping_sub(1))
                .is_some_and(|prev| matches!(prev.opname.as_str(), "IMPORT_FROM" | "IMPORT_NAME"));
            if is_the_import {
                continue;
            }
            let kind = if function_names.contains(&key) {
                "a function"
            } else if classes.contains_key(&key) {
                "a class"
            } else {
                "a variable"
            };
            return Err(error_at(
                instruction,
                format!(
                    "'{name}' is imported and also defined as {kind} in module \
                     '{}'; pyib resolves names without statement order, so it cannot \
                     tell which binding is live",
                    unit.module
                ),
            ));
        }
    }
    Ok(())
}

/// Classes defined in the program, by name.
///
/// A class definition compiles to `LOAD_BUILD_CLASS` / `LOAD_CONST <class body
/// code object>` / `MAKE_FUNCTION` / `LOAD_CONST '<name>'` / `CALL 2`. The class
/// body is never executed here: it is a code unit whose qualname is the class
/// name, and its `STORE_NAME` instructions name the methods. Since unit
/// qualnames are `Class.method`, that is enough to build the method table.
pub(crate) fn collect_classes(units: &[CodeUnit]) -> HashMap<String, ClassInfo> {
    let unit_names: HashSet<&str> = units.iter().map(|unit| unit.name.as_str()).collect();
    let mut classes: HashMap<String, ClassInfo> = HashMap::new();

    for unit in units {
        let significant: Vec<&PyInstruction> = unit
            .instructions
            .iter()
            .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
            .collect();
        for (index, instruction) in significant.iter().enumerate() {
            if instruction.opname != "LOAD_BUILD_CLASS" {
                continue;
            }
            // Everything up to the matching CALL belongs to this class: the
            // body code object, the name constant, then one LOAD per base.
            let tail: Vec<&&PyInstruction> = significant
                .iter()
                .skip(index + 1)
                .take_while(|later| !later.opname.starts_with("CALL"))
                .collect();
            let name = tail.iter().find_map(|later| match &later.argval {
                JsonValue::String(text) if !text.starts_with("<code object ") => Some(text.clone()),
                _ => None,
            });
            // Classes are keyed by module, matching the class body's unit name.
            let Some(name) = name.map(|text| qualify(&unit.module, &text)) else {
                continue;
            };
            if classes.contains_key(&name) {
                continue;
            }
            // Bases are pushed after the name constant. A base named in another
            // module is resolved later, once import aliases are known.
            let bases: Vec<String> = tail
                .iter()
                .filter(|later| matches!(later.opname.as_str(), "LOAD_NAME" | "LOAD_GLOBAL"))
                .filter_map(|later| extract_name(later))
                .map(|base| qualify(&unit.module, &base))
                .collect();
            let next_index = classes.len() as u64;
            classes.insert(
                name,
                ClassInfo {
                    index: next_index,
                    methods: HashMap::new(),
                    properties: HashMap::new(),
                    bases,
                    unsupported: HashSet::new(),
                },
            );
        }
    }

    // Methods: every `STORE_NAME m` in the class body whose value came from a
    // MAKE_FUNCTION, paired with the `Class.m` unit.
    let bodies: HashMap<&str, &CodeUnit> = units
        .iter()
        .map(|unit| (unit.name.as_str(), unit))
        .collect();
    for (class_name, info) in classes.iter_mut() {
        let Some(body) = bodies.get(class_name.as_str()) else {
            continue;
        };
        let significant: Vec<&PyInstruction> = body
            .instructions
            .iter()
            .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
            .collect();
        for (index, instruction) in significant.iter().enumerate() {
            if instruction.opname != "STORE_NAME" {
                continue;
            }
            let Some(member) = extract_name(instruction) else {
                continue;
            };
            // Emitted by the compiler for every class body, not user members.
            if matches!(member.as_str(), "__module__" | "__qualname__" | "__doc__") {
                continue;
            }
            let defines_function = significant
                .get(index.wrapping_sub(1))
                .is_some_and(|previous| previous.opname == "MAKE_FUNCTION");
            let qualname = format!("{class_name}.{member}");
            let has_unit = unit_names.contains(qualname.as_str());
            if defines_function && has_unit {
                info.methods.insert(member, qualname);
            } else if has_unit && decorator_before(&significant, index) == Some("property") {
                // `@property` stores the decorator's return value, so the
                // STORE_NAME follows a CALL rather than a MAKE_FUNCTION. The
                // underlying function is still a normal unit; it is just read as
                // an attribute instead of called.
                info.properties.insert(member, qualname);
            } else {
                // Any other decorated definition, or a class variable.
                info.unsupported.insert(member);
            }
        }
    }

    classes
}

/// The decorator applied to the definition stored at `store_index`, if the
/// shape is a single undecorated-call decorator.
///
/// A decorated method compiles to `LOAD_NAME <decorator>` / `LOAD_CONST <code>`
/// / `MAKE_FUNCTION` / `CALL` / `STORE_NAME`, so walking back from the store
/// past the call and the function build lands on the decorator's load. Stacked
/// or parameterised decorators (`@lru_cache(maxsize=1)`) do not match this shape
/// and fall through to `unsupported`.
pub(crate) fn decorator_before<'a>(significant: &[&'a PyInstruction], store_index: usize) -> Option<&'a str> {
    let call = significant.get(store_index.wrapping_sub(1))?;
    if !call.opname.starts_with("CALL") {
        return None;
    }
    let make = significant.get(store_index.wrapping_sub(2))?;
    if make.opname != "MAKE_FUNCTION" {
        return None;
    }
    let code = significant.get(store_index.wrapping_sub(3))?;
    if code.opname != "LOAD_CONST" {
        return None;
    }
    let load = significant.get(store_index.wrapping_sub(4))?;
    if !matches!(load.opname.as_str(), "LOAD_NAME" | "LOAD_GLOBAL") {
        return None;
    }
    load.argval.as_str()
}

/// Default argument values per function, read off the `MAKE_FUNCTION` that
/// builds it.
///
/// 3.12 emits `LOAD_CONST <defaults tuple>` / `LOAD_CONST <code object>` /
/// `MAKE_FUNCTION 0x01`, so the tuple sits two constants back. Only constant
/// defaults are recorded; a computed default (`def f(x=g())`) never reaches
/// `MAKE_FUNCTION` as a constant and is rejected at the call site instead, where
/// the parameter shows up as unfilled.
pub(crate) fn collect_function_defaults(units: &[CodeUnit]) -> HashMap<String, Vec<JsonValue>> {
    let unit_names: HashSet<&str> = units.iter().map(|unit| unit.name.as_str()).collect();
    // A code object's repr only carries `co_name`, but everything is keyed by
    // qualname. Rebuild it from the enclosing unit: a method is `Class.m`, a
    // nested function is `outer.<locals>.inner`, and a top-level function is
    // just its name.
    let resolve = |enclosing: &str, simple: &str| -> Option<String> {
        let (module, scope) = split_unit_name(enclosing);
        let candidates = if scope == "<module>" {
            vec![format!("{module}:{simple}")]
        } else {
            vec![
                format!("{module}:{scope}.{simple}"),
                format!("{module}:{scope}.<locals>.{simple}"),
            ]
        };
        candidates
            .into_iter()
            .find(|name| unit_names.contains(name.as_str()))
    };

    let mut defaults = HashMap::new();
    for unit in units {
        let loads: Vec<&PyInstruction> = unit
            .instructions
            .iter()
            .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
            .collect();
        for (index, instruction) in loads.iter().enumerate() {
            if instruction.opname != "MAKE_FUNCTION" {
                continue;
            }
            let flags = instruction.arg.unwrap_or(0);
            if flags & 0x01 == 0 {
                continue;
            }
            let Some(code_const) = loads.get(index.wrapping_sub(1)) else {
                continue;
            };
            let Some(name) = code_const
                .argval
                .as_str()
                .and_then(code_object_name)
                .and_then(|simple| resolve(&unit.name, simple))
            else {
                continue;
            };
            let Some(values) = loads
                .get(index.wrapping_sub(2))
                .and_then(|i| i.argval.as_array())
            else {
                continue;
            };
            defaults.insert(name, values.clone());
        }
    }
    defaults
}

pub(crate) fn collect_string_constants(units: &[CodeUnit]) -> (HashMap<String, usize>, Vec<String>) {
    let mut ids = HashMap::new();
    let mut values = Vec::new();
    for unit in units {
        collect_unit_string_constants(unit, &mut ids, &mut values);
    }
    (ids, values)
}

pub(crate) fn collect_unit_string_constants(
    unit: &CodeUnit,
    ids: &mut HashMap<String, usize>,
    values: &mut Vec<String>,
) {
    let mut stack: Vec<Option<String>> = Vec::new();
    let mut locals: HashMap<String, Option<String>> = HashMap::new();
    for instruction in &unit.instructions {
        match instruction.opname.as_str() {
            "LOAD_CONST" => {
                match &instruction.argval {
                    JsonValue::String(value) => {
                        if value.starts_with("<code object ") {
                            stack.push(None);
                        } else {
                            intern_string(ids, values, value);
                            stack.push(Some(value.clone()));
                        }
                    }
                    // Constant-folded tuple/list literals carry their elements
                    // inline, so any string element needs interning too --
                    // otherwise `["a", 1]` (folded to a const tuple plus
                    // LIST_EXTEND) fails to resolve its string ids.
                    JsonValue::Array(elements) => {
                        for element in elements {
                            if let JsonValue::String(value) = element {
                                intern_string(ids, values, value);
                            }
                        }
                        stack.push(None);
                    }
                    _ => stack.push(None),
                }
            }
            // Attribute names become dict keys in the instance's attribute
            // map, so they have to be interned like any other string constant.
            // Deliberately no stack effect: these opcodes were already unmodeled
            // by this best-effort constant tracker.
            "STORE_ATTR" => {
                if let Some(name) = extract_name(instruction) {
                    intern_string(ids, values, &name);
                }
            }
            // `return "text"` compiles to RETURN_CONST, not LOAD_CONST, so its
            // operand needs interning here too or the constant is missing from
            // the table when the return is lowered.
            "RETURN_CONST" => {
                if let JsonValue::String(value) = &instruction.argval {
                    if !value.starts_with("<code object ") {
                        intern_string(ids, values, value);
                    }
                }
            }
            "LOAD_NAME" | "LOAD_FAST" | "LOAD_GLOBAL" => {
                let value = extract_name(instruction)
                    .and_then(|name| locals.get(&name).cloned())
                    .flatten();
                stack.push(value);
            }
            "FORMAT_VALUE" => {}
            "BUILD_STRING" => {
                let count = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let mut parts = Vec::new();
                for _ in 0..count {
                    parts.push(stack.pop().flatten());
                }
                parts.reverse();
                if parts.iter().all(Option::is_some) {
                    let rendered = parts.into_iter().flatten().collect::<String>();
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "BINARY_OP" if matches!(instruction.argrepr.as_str(), "+" | "+=") => {
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                if let (Some(lhs), Some(rhs)) = (lhs, rhs) {
                    let rendered = format!("{lhs}{rhs}");
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "BINARY_ADD" | "INPLACE_ADD" => {
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                if let (Some(lhs), Some(rhs)) = (lhs, rhs) {
                    let rendered = format!("{lhs}{rhs}");
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "BINARY_OP" if matches!(instruction.argrepr.as_str(), "%" | "%=") => {
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                if let (Some(lhs), Some(rhs)) = (lhs, rhs) {
                    let rendered = lhs.replace("%s", &rhs);
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "BINARY_MODULO" => {
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                if let (Some(lhs), Some(rhs)) = (lhs, rhs) {
                    let rendered = lhs.replace("%s", &rhs);
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            // Attribute names become dict keys in an instance's attribute map,
            // so they need interning like any other string constant.
            "LOAD_ATTR" | "LOAD_METHOD" => {
                if let Some(name) = extract_name(instruction) {
                    intern_string(ids, values, &name);
                }
            }
            "CALL" | "CALL_FUNCTION" | "CALL_METHOD" => {
                let argc = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let mut args = Vec::new();
                for _ in 0..argc {
                    args.push(stack.pop().flatten());
                }
                args.reverse();
                let template = stack.pop().flatten();
                if let (Some(template), Some(Some(arg))) = (template, args.first()) {
                    let rendered = template.replacen("{}", arg, 1);
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "STORE_NAME" | "STORE_FAST" | "STORE_GLOBAL" => {
                let value = stack.pop().flatten();
                if let Some(name) = extract_name(instruction) {
                    locals.insert(name, value);
                }
            }
            "BUILD_TUPLE" => {
                let count = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                for _ in 0..count {
                    let _ = stack.pop();
                }
                stack.push(None);
            }
            "UNPACK_SEQUENCE" => {
                let count = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let _ = stack.pop();
                for _ in 0..count {
                    stack.push(None);
                }
            }
            "SWAP" => {
                let depth = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let len = stack.len();
                if depth >= 2 && depth <= len {
                    stack.swap(len - 1, len - depth);
                }
            }
            "POP_TOP" => {
                let _ = stack.pop();
            }
            _ => {}
        }
    }
}

pub(crate) fn intern_string(ids: &mut HashMap<String, usize>, values: &mut Vec<String>, value: &str) -> usize {
    if let Some(id) = ids.get(value) {
        return *id;
    }
    let id = values.len();
    ids.insert(value.to_owned(), id);
    values.push(value.to_owned());
    id
}

pub(crate) fn build_cfg_leaders(
    instructions: &[PyInstruction],
    exc_table: &[ExceptionEntry],
) -> BTreeSet<usize> {
    let mut leaders = BTreeSet::new();
    if let Some(first) = instructions.first() {
        leaders.insert(first.offset);
    }

    // Every exception handler is the head of its own block.
    for entry in exc_table {
        leaders.insert(entry.target);
    }

    for (index, instruction) in instructions.iter().enumerate() {
        if (is_conditional_jump(&instruction.opname)
            || is_unconditional_jump(&instruction.opname)
            || instruction.opname == "FOR_ITER")
            && jump_target(instruction).is_ok()
        {
            if let Ok(target) = jump_target(instruction) {
                leaders.insert(target);
            }
        }

        if is_conditional_jump(&instruction.opname)
            || is_unconditional_jump(&instruction.opname)
            || instruction.opname == "FOR_ITER"
            || instruction.opname == "RETURN_VALUE"
            || instruction.opname == "RETURN_CONST"
            || is_raise_terminator(&instruction.opname)
        {
            if let Some(next) = instructions.get(index + 1) {
                leaders.insert(next.offset);
            }
        }
    }
    leaders
}

/// Offsets that are reached by a jump or exception edge (loop headers, branch
/// merges, handler entries). Compile-time constant tracking for locals is only
/// sound within straight-line code, so it must be reset when entering one of
/// these blocks.
pub(crate) fn collect_jump_targets(
    instructions: &[PyInstruction],
    exc_table: &[ExceptionEntry],
) -> HashSet<usize> {
    let mut targets = HashSet::new();
    for instruction in instructions {
        if (is_conditional_jump(&instruction.opname)
            || is_unconditional_jump(&instruction.opname)
            || instruction.opname == "FOR_ITER")
            && jump_target(instruction).is_ok()
        {
            if let Ok(target) = jump_target(instruction) {
                targets.insert(target);
            }
        }
    }
    for entry in exc_table {
        targets.insert(entry.target);
    }
    targets
}

pub(crate) fn collect_get_iter_successors(instructions: &[PyInstruction]) -> HashMap<usize, usize> {
    let mut out = HashMap::new();
    for (index, instruction) in instructions.iter().enumerate() {
        if instruction.opname == "GET_ITER" {
            if let Some(next) = instructions[index + 1..]
                .iter()
                .find(|candidate| candidate.opname == "FOR_ITER")
            {
                out.insert(instruction.offset, next.offset);
            }
        }
    }
    out
}

pub(crate) fn split_blocks(
    instructions: &[PyInstruction],
    leaders: &BTreeSet<usize>,
) -> Vec<Vec<PyInstruction>> {
    let mut blocks = Vec::new();
    let mut current = Vec::new();
    for (index, instruction) in instructions.iter().enumerate() {
        if index > 0 && leaders.contains(&instruction.offset) && !current.is_empty() {
            blocks.push(current);
            current = Vec::new();
        }
        current.push(instruction.clone());
    }
    if !current.is_empty() {
        blocks.push(current);
    }
    blocks
}

pub(crate) fn extract_name(instruction: &PyInstruction) -> Option<String> {
    if let Some(name) = instruction.argval.as_str() {
        if let Some(name) = parse_code_object_name(name) {
            return Some(name);
        }
        return Some(normalize_symbol_name(name));
    }

    let argrepr = instruction.argrepr.trim();
    if !argrepr.is_empty() {
        return Some(normalize_symbol_name(argrepr));
    }
    None
}

pub(crate) fn parse_code_object_name(code_repr: &str) -> Option<String> {
    let trimmed = code_repr.trim();
    let prefix = "<code object ";
    let rest = trimmed.strip_prefix(prefix)?;
    let end = rest.find(" at ")?;
    let name = &rest[..end];
    (!name.is_empty()).then(|| name.to_owned())
}

pub(crate) fn normalize_symbol_name(name: &str) -> String {
    let mut out = name.trim().to_owned();
    if let Some(name) = out.strip_prefix("NULL + ") {
        out = name.trim().to_owned();
    }
    if let Some(name) = out.strip_prefix("NULL|self + ") {
        out = name.trim().to_owned();
    }
    out
}

pub(crate) fn sanitize_ident(name: &str) -> String {
    let mut out = String::with_capacity(name.len());
    for ch in name.chars() {
        if ch.is_ascii_alphanumeric() || ch == '_' {
            out.push(ch);
        } else {
            out.push('_');
        }
    }
    if out.is_empty() {
        "unnamed".to_owned()
    } else if out.as_bytes()[0].is_ascii_digit() {
        format!("v_{out}")
    } else {
        out
    }
}

pub(crate) fn jump_target(instruction: &PyInstruction) -> Result<usize, String> {
    if let Some(target) = instruction.argval.as_u64() {
        return usize::try_from(target)
            .map_err(|_| error_at(instruction, "jump target is out of range"));
    }
    instruction
        .argrepr
        .split_whitespace()
        .last()
        .and_then(|value| value.parse::<usize>().ok())
        .ok_or_else(|| error_at(instruction, "unable to resolve jump target"))
}

pub(crate) fn is_conditional_jump(opname: &str) -> bool {
    matches!(
        opname,
        "POP_JUMP_IF_FALSE"
            | "POP_JUMP_FORWARD_IF_FALSE"
            | "POP_JUMP_BACKWARD_IF_FALSE"
            | "POP_JUMP_IF_TRUE"
            | "POP_JUMP_FORWARD_IF_TRUE"
            | "POP_JUMP_BACKWARD_IF_TRUE"
            | "POP_JUMP_IF_NONE"
            | "POP_JUMP_IF_NOT_NONE"
    )
}

pub(crate) fn is_unconditional_jump(opname: &str) -> bool {
    matches!(opname, "JUMP_FORWARD" | "JUMP_BACKWARD" | "JUMP_ABSOLUTE")
}

pub(crate) fn is_supported_opcode(opname: &str) -> bool {
    matches!(
        opname,
        "CACHE"
            | "EXTENDED_ARG"
            | "NOP"
            | "RESUME"
            | "PUSH_NULL"
            | "LOAD_SMALL_INT"
            | "LOAD_CONST"
            | "BUILD_SLICE"
            | "BINARY_SLICE"
            | "LOAD_FAST"
            | "LOAD_NAME"
            | "LOAD_GLOBAL"
            | "STORE_FAST"
            | "STORE_NAME"
            | "UNARY_NEGATIVE"
            | "UNARY_NOT"
            | "BINARY_OP"
            | "BINARY_ADD"
            | "INPLACE_ADD"
            | "BINARY_SUBTRACT"
            | "BINARY_MULTIPLY"
            | "INPLACE_MULTIPLY"
            | "BINARY_FLOOR_DIVIDE"
            | "BINARY_MODULO"
            | "COMPARE_OP"
            | "CONTAINS_OP"
            | "FORMAT_VALUE"
            | "BUILD_STRING"
            | "BUILD_LIST"
            | "BUILD_TUPLE"
            | "UNPACK_SEQUENCE"
            | "SWAP"
            | "BUILD_MAP"
            | "BUILD_CONST_KEY_MAP"
            | "LIST_EXTEND"
            | "BINARY_SUBSCR"
            | "STORE_SUBSCR"
            | "LOAD_ATTR"
            | "LOAD_METHOD"
            | "GET_ITER"
            | "FOR_ITER"
            | "END_FOR"
            | "PRECALL"
            | "MAKE_FUNCTION"
            | "KW_NAMES"
            | "STORE_ATTR"
            | "LOAD_BUILD_CLASS"
            | "STORE_GLOBAL"
            | "IMPORT_NAME"
            | "IMPORT_FROM"
            | "CALL"
            | "CALL_FUNCTION"
            | "CALL_METHOD"
            | "POP_TOP"
            | "POP_JUMP_IF_FALSE"
            | "POP_JUMP_FORWARD_IF_FALSE"
            | "POP_JUMP_BACKWARD_IF_FALSE"
            | "POP_JUMP_IF_TRUE"
            | "POP_JUMP_FORWARD_IF_TRUE"
            | "POP_JUMP_BACKWARD_IF_TRUE"
            | "POP_JUMP_IF_NONE"
            | "POP_JUMP_IF_NOT_NONE"
            | "IS_OP"
            | "JUMP_FORWARD"
            | "JUMP_BACKWARD"
            | "JUMP_ABSOLUTE"
            | "RETURN_VALUE"
            | "RETURN_CONST"
            | "PUSH_EXC_INFO"
            | "CHECK_EXC_MATCH"
            | "POP_EXCEPT"
            | "RERAISE"
            | "RAISE_VARARGS"
            | "COPY"
            | "DELETE_NAME"
            | "DELETE_FAST"
            | "LOAD_ASSERTION_ERROR"
    )
}

pub(crate) fn is_raise_terminator(opname: &str) -> bool {
    matches!(opname, "RAISE_VARARGS" | "RERAISE")
}

pub(crate) fn block_has_terminator(state: &CompilerState<'_>) -> bool {
    state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_terminator())
        .is_some()
}

pub(crate) fn error_at(instruction: &PyInstruction, message: impl AsRef<str>) -> String {
    format!(
        "offset {} ({}): {}",
        instruction.offset,
        instruction.opname,
        message.as_ref()
    )
}

pub(crate) fn builder_error(err: BuilderError) -> String {
    format!("LLVM builder error: {err}")
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::compiler::testing::{function, instruction};
    use serde_json::json;

    fn return_tag(unit: &CodeUnit) -> Option<u64> {
        infer_unit_return_tag(unit, &HashMap::new())
    }

    #[test]
    fn return_const_takes_the_tag_of_the_constant() {
        let unit = function("f", vec![instruction("RETURN_CONST").val(json!("hi"))]);
        assert_eq!(return_tag(&unit), Some(TAG_STRING));
    }

    #[test]
    fn agreeing_returns_collapse_to_one_tag() {
        let unit = function(
            "f",
            vec![
                instruction("RETURN_CONST").val(json!(1)),
                instruction("RETURN_CONST").val(json!(2)),
            ],
        );
        assert_eq!(return_tag(&unit), Some(TAG_NUMBER));
    }

    #[test]
    fn disagreeing_returns_have_no_static_tag() {
        let unit = function(
            "f",
            vec![
                instruction("RETURN_CONST").val(json!(1)),
                instruction("RETURN_CONST").val(json!("two")),
            ],
        );
        assert_eq!(return_tag(&unit), None);
    }

    #[test]
    fn a_unit_with_no_return_opcode_has_no_tag() {
        let unit = function("f", vec![instruction("NOP")]);
        assert_eq!(return_tag(&unit), None);
    }

    #[test]
    fn a_tag_survives_a_round_trip_through_a_local() {
        let unit = function(
            "f",
            vec![
                instruction("LOAD_CONST").val(json!("hi")),
                instruction("STORE_FAST").val(json!("x")),
                instruction("LOAD_FAST").val(json!("x")),
                instruction("RETURN_VALUE"),
            ],
        );
        assert_eq!(return_tag(&unit), Some(TAG_STRING));
    }

    #[test]
    fn concatenating_onto_a_string_stays_a_string() {
        // `return "a" + n`: the right operand is unknown, but `+` with a known
        // string on either side can only produce a string.
        let unit = function(
            "f",
            vec![
                instruction("LOAD_CONST").val(json!("a")),
                instruction("LOAD_FAST").val(json!("n")),
                instruction("BINARY_OP").repr("+"),
                instruction("RETURN_VALUE"),
            ],
        );
        assert_eq!(return_tag(&unit), Some(TAG_STRING));
    }

    #[test]
    fn a_comparison_returns_a_bool() {
        let unit = function(
            "f",
            vec![
                instruction("LOAD_CONST").val(json!(1)),
                instruction("LOAD_CONST").val(json!(2)),
                instruction("COMPARE_OP").repr("<"),
                instruction("RETURN_VALUE"),
            ],
        );
        assert_eq!(return_tag(&unit), Some(TAG_BOOL));
    }

    #[test]
    fn len_returns_a_number() {
        let unit = function(
            "f",
            vec![
                instruction("LOAD_GLOBAL").val(json!("len")),
                instruction("LOAD_FAST").val(json!("xs")),
                instruction("CALL").count(1),
                instruction("RETURN_VALUE"),
            ],
        );
        assert_eq!(return_tag(&unit), Some(TAG_NUMBER));
    }

    #[test]
    fn min_returns_an_element_so_it_has_no_static_tag() {
        let unit = function(
            "f",
            vec![
                instruction("LOAD_GLOBAL").val(json!("min")),
                instruction("LOAD_FAST").val(json!("xs")),
                instruction("CALL").count(1),
                instruction("RETURN_VALUE"),
            ],
        );
        assert_eq!(return_tag(&unit), None);
    }

    #[test]
    fn the_fixpoint_propagates_a_callee_tag_to_its_caller() {
        // `f` is listed before `g`, so the first pass sees `g` as still
        // unknown; only the second pass can settle `f`.
        let units = vec![
            function(
                "f",
                vec![
                    instruction("LOAD_GLOBAL").val(json!("g")),
                    instruction("CALL").count(0),
                    instruction("RETURN_VALUE"),
                ],
            ),
            function("g", vec![instruction("RETURN_CONST").val(json!(1))]),
        ];

        let tags = infer_function_return_tags(&units);
        assert_eq!(tags.get("f"), Some(&Some(TAG_NUMBER)));
        assert_eq!(tags.get("g"), Some(&Some(TAG_NUMBER)));
    }

    #[test]
    fn a_self_recursive_function_stays_unknown_rather_than_guessing() {
        // Seeding the fixpoint with `None` is what keeps this conservative: a
        // seed of "number" would settle on a tag no return actually justifies.
        let units = vec![function(
            "f",
            vec![
                instruction("LOAD_GLOBAL").val(json!("f")),
                instruction("CALL").count(0),
                instruction("RETURN_VALUE"),
            ],
        )];

        assert_eq!(infer_function_return_tags(&units).get("f"), Some(&None));
    }

    #[test]
    fn addition_is_a_string_when_either_side_is() {
        assert_eq!(
            infer_binary_result_tag("+", Some(TAG_STRING), None),
            Some(TAG_STRING)
        );
        assert_eq!(
            infer_binary_result_tag("+", None, Some(TAG_STRING)),
            Some(TAG_STRING)
        );
        assert_eq!(
            infer_binary_result_tag("+", Some(TAG_NUMBER), Some(TAG_NUMBER)),
            Some(TAG_NUMBER)
        );
    }

    #[test]
    fn percent_formats_only_when_the_left_side_is_a_string() {
        assert_eq!(
            infer_binary_result_tag("%", Some(TAG_STRING), Some(TAG_NUMBER)),
            Some(TAG_STRING)
        );
        assert_eq!(
            infer_binary_result_tag("%", Some(TAG_NUMBER), Some(TAG_STRING)),
            Some(TAG_NUMBER)
        );
    }

    #[test]
    fn division_joins_paths_and_only_divides_known_numbers() {
        // `Path(a) / b` is a join, not a division. Reporting TAG_NUMBER here
        // made callers render the path's string id as a float.
        assert_eq!(
            infer_binary_result_tag("/", Some(TAG_PATH), Some(TAG_STRING)),
            Some(TAG_PATH)
        );
        assert_eq!(
            infer_binary_result_tag("/", Some(TAG_NUMBER), Some(TAG_NUMBER)),
            Some(TAG_NUMBER)
        );
        assert_eq!(infer_binary_result_tag("/", None, Some(TAG_NUMBER)), None);
    }
}
