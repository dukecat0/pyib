use super::*;






pub(crate) fn const_json_runtime_value<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
    value: &JsonValue,
) -> Result<RuntimeValue<'ctx>, String> {
    if let Some(decimal) = value.get("__pyib_bigint__").and_then(JsonValue::as_str) {
        return emit_bigint_literal(state, decimal);
    }
    match value {
        JsonValue::Number(number) => {
            // `[1, 2.0]` is an int beside a float, and the bridge keeps them
            // apart -- so an element literal is tagged the same way a bare one
            // is by `const_tag`.
            let tag = if number.is_f64() { TAG_FLOAT } else { TAG_INT };
            Ok(RuntimeValue::new(
                state.f64_type.const_float(if tag == TAG_INT {
                    crate::numeric::json_integer_payload(number)
                        .map_err(|message| error_at(instruction, message))?
                } else {
                    number.as_f64().ok_or_else(|| {
                        error_at(instruction, "numeric list constant is not supported")
                    })?
                }),
                tag_const(state, tag),
            ))
        }
        JsonValue::Bool(value) => Ok(RuntimeValue::new(
            state.f64_type.const_float(if *value { 1.0 } else { 0.0 }),
            tag_const(state, TAG_BOOL),
        )),
        JsonValue::Null => Ok(RuntimeValue::new(
            state.f64_type.const_float(0.0),
            tag_const(state, TAG_NONE),
        )),
        JsonValue::String(text) => {
            let id = *state.string_ids.get(text).ok_or_else(|| {
                error_at(
                    instruction,
                    "string list constant missing from string table",
                )
            })?;
            Ok(RuntimeValue::new(
                state.f64_type.const_float(id as f64),
                tag_const(state, TAG_STRING),
            ))
        }
        JsonValue::Array(_) | JsonValue::Object(_) => {
            Err(error_at(instruction, "constant type is not supported"))
        }
    }
}

/// The tag a bytecode constant carries.
///
/// `dis` hands the constant over as Python wrote it and the JSON bridge keeps
/// int and float apart, so `1` arrives as an integer and `1.0` as a float --
/// which is why this is the one place the distinction never had to be inferred.
/// It was discarded while there was a single number tag; it is the seed every
/// other `int` in a program grows from now.
pub(crate) fn const_tag(instruction: &PyInstruction) -> u64 {
    if instruction.argval.get("__pyib_bigint__").is_some() {
        return TAG_BIGINT;
    }
    match instruction.argval {
        JsonValue::Bool(_) => TAG_BOOL,
        JsonValue::Null => TAG_NONE,
        JsonValue::String(ref value) if !value.starts_with("<code object ") => TAG_STRING,
        JsonValue::Number(ref number) if !number.is_f64() => TAG_INT,
        _ => TAG_FLOAT,
    }
}

pub(crate) fn tag_const<'ctx>(state: &CompilerState<'ctx>, tag: u64) -> IntValue<'ctx> {
    state.i32_type.const_int(tag, false)
}

/// Literal digits never travel through JSON/i64/f64. Only the allocated table
/// handle uses the existing f64 ABI; the magnitude remains exact in the runtime.
pub(crate) fn emit_bigint_literal<'ctx>(
    state: &CompilerState<'ctx>,
    decimal: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let length = u32::try_from(decimal.len()).map_err(|_| "integer literal is too long")?;
    if length > i32::MAX as u32 {
        return Err("integer literal is too long".to_owned());
    }
    let data = state.builder.build_global_string_ptr(decimal, "bigint_digits")
        .map_err(builder_error)?;
    let value = state.builder.build_call(
        state.rt.get("pyib_bigint_from_decimal"),
        &[data.as_pointer_value().into(), state.i32_type.const_int(length as u64, false).into()],
        "bigint_literal",
    ).map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or_else(|| "pyib_bigint_from_decimal returned void".to_owned())?.into_float_value();
    Ok(RuntimeValue::new(value, tag_const(state, TAG_BIGINT)))
}

pub(crate) fn none_value<'ctx>(state: &CompilerState<'ctx>) -> RuntimeValue<'ctx> {
    RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_NONE))
}

/// Return tag per function, or `None` where the returns disagree.
///
/// This is only a hint: the tag itself travels at runtime in the `{payload,
/// tag}` return struct. Call sites use the hint to keep compile-time dispatch
/// when a function's type is unambiguous, and fall back to the runtime tag when
/// it isn't. Seeding with `None` (rather than a concrete tag) keeps the fixpoint
/// conservative for mutually recursive functions.
pub(crate) fn infer_function_return_tags(units: &[CodeUnit]) -> HashMap<String, Option<u64>> {
    // How many times the fixpoint may go round. The lattice here is two levels
    // deep -- "no tag" and one tag -- so a well-formed program settles in far
    // fewer; the bound is a backstop, matching `analyze_unit` and the IR's
    // `MAX_PASSES`. It is what stops a *hang*, and the join below is what stops
    // the oscillation the hang came from.
    const MAX_PASSES: usize = 64;

    let mut tags = units
        .iter()
        .filter(|unit| !unit.is_module_body)
        .map(|unit| (unit.name.clone(), None))
        .collect::<HashMap<_, _>>();

    for _ in 0..MAX_PASSES {
        // Built fresh each round and *joined* across units, rather than written
        // through one at a time. Two units can share a qualname -- a class that
        // defines a name twice, which is exactly what `@property` plus
        // `@x.setter` compiles to -- and writing through meant the second
        // overwrote the first's answer every round, so `changed` was true
        // forever and the compile never terminated. It spun silently: no
        // output, no exit. 15 of 198 stdlib modules reach that shape.
        //
        // Joining says what is actually true of a name with two definitions:
        // they agree, or there is no single tag. Both are stable, so the round
        // that computes them is the round it settles.
        let mut next: HashMap<String, Option<u64>> = HashMap::new();
        for unit in units.iter().filter(|unit| !unit.is_module_body) {
            let tag = infer_unit_return_tag(unit, &tags);
            match next.get(&unit.name) {
                None => {
                    next.insert(unit.name.clone(), tag);
                }
                Some(seen) if *seen == tag => {}
                // Disagreement is "no compile-time tag", which is what `None`
                // already means to every consumer: the tag travels at runtime in
                // the `{payload, tag}` pair instead.
                Some(_) => {
                    next.insert(unit.name.clone(), None);
                }
            }
        }

        if next == tags {
            break;
        }
        tags = next;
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
            "LOAD_SMALL_INT" => stack.push(Some(TAG_INT)),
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
                // Negation keeps its operand's kind, so `-1` is still an int.
                let value = stack.pop().flatten();
                stack.push(match value {
                    Some(TAG_BOOL) => Some(TAG_INT),
                    Some(TAG_INT) | Some(TAG_BIGINT) => None,
                    Some(TAG_FLOAT) => Some(TAG_FLOAT),
                    Some(TAG_ARRAY) => Some(TAG_ARRAY),
                    _ => None,
                });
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
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                let symbol = match instruction.opname.as_str() {
                    "BINARY_SUBTRACT" => "-",
                    "BINARY_FLOOR_DIVIDE" => "//",
                    _ => "*",
                };
                stack.push(infer_binary_result_tag(symbol, lhs, rhs));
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
            // The comprehension pair: one saves a local, the other consumes an
            // element and leaves the list it was appended to in place.
            "LOAD_FAST_AND_CLEAR" => stack.push(None),
            "LIST_APPEND" => {
                let _ = stack.pop();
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
            // Targets after the star, then the star's list, then the ones
            // before it -- the order `emit_unpack_ex` pushes them in.
            "UNPACK_EX" => {
                let arg = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let _ = stack.pop();
                for _ in 0..(arg >> 8) {
                    stack.push(None);
                }
                stack.push(Some(TAG_LIST));
                for _ in 0..(arg & 0xFF) {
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
                let source = stack.pop().flatten();
                // A tuple slice is a tuple, so the result tag follows the
                // source rather than always being TAG_LIST -- claiming
                // TAG_LIST for a tuple would send it down the wrong path at
                // any site that dispatches on the compile-time tag.
                stack.push(match source {
                    Some(TAG_TUPLE) => Some(TAG_TUPLE),
                    Some(TAG_LIST) => Some(TAG_LIST),
                    _ => None,
                });
            }
            "BINARY_SUBSCR" => {
                let index_tag = stack.pop().flatten();
                let container_tag = stack.pop().flatten();
                if container_tag == Some(TAG_ARRAY) {
                    stack.push(Some(TAG_ARRAY));
                } else if index_tag == Some(TAG_SLICE) {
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
            // `xs[a:b] = v`: value, container, start, end on the stack, and
            // nothing comes back.
            "STORE_SLICE" => {
                let _ = stack.pop();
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
                    | Some(CallTarget::Abs)
                    | Some(CallTarget::Int)
                    | Some(CallTarget::Float) => Some(TAG_FLOAT),
                    // Summation can promote to a heap-backed integer.
                    Some(CallTarget::Sum) => None,
                    Some(CallTarget::Bool) => Some(TAG_BOOL),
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
                            "append" | "count" | "index" | "sort" | "reverse" => Some(TAG_FLOAT),
                            "pop" => None,
                            _ => None,
                        }
                    }
                    Some(CallTarget::ModuleRef) => None,
                    // Declared per function in the stdlib registry: most return
                    // a string, `isabs`/`exists` a bool, `splitext` a tuple,
                    // and `getenv` whatever default it was handed.
                    Some(CallTarget::Builtin(name)) => builtin_return_tag(&name),
                    Some(CallTarget::StringMethod(name)) => {
                        // Pops the receiver the LOAD_ATTR pushed back.
                        let _ = stack.pop();
                        match name.as_str() {
                            "startswith" | "endswith" | "isidentifier" | "isalpha" | "isdecimal"
                            | "isdigit" | "isnumeric" | "isalnum" | "isspace" | "islower"
                            | "isupper" | "istitle" | "isascii" | "isprintable" => Some(TAG_BOOL),
                            "find" | "rfind" | "rindex" => Some(TAG_INT),
                            "split" | "rsplit" | "splitlines" => Some(TAG_LIST),
                            "partition" | "rpartition" => Some(TAG_TUPLE),
                            _ => Some(TAG_STRING),
                        }
                    }
                    None => None,
                };

                stack.push(result_tag);
            }
            "SOURCE_MAKE_GENERATOR" => {
                for _ in 0..instruction.arg.unwrap_or(0).max(0) {
                    stack.pop();
                }
                stack.push(Some(TAG_GENERATOR));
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
        "bool" => Some(CallTarget::Bool),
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
        // when the left side is known to be one. Claiming TAG_FLOAT regardless
        // made a function returning `Path(a) / b` report a number, and the
        // caller then rendered the path's string id as a float.
        "/" | "/=" if lhs == Some(TAG_PATH) => Some(TAG_PATH),
        // True division answers a float whatever it divides, so `4 / 2` is
        // `2.0` -- but only once the left side is known to be numeric at all.
        "/" | "/=" => matches!(lhs, Some(TAG_FLOAT) | Some(TAG_INT)).then_some(TAG_FLOAT),
        // `int ** int` is an int or a float depending on the exponent's *sign*,
        // which this pass does not track, so only a float operand warrants a
        // claim -- everything else stays unsettled rather than guessing an int.
        "**" | "**=" if lhs == Some(TAG_FLOAT) || rhs == Some(TAG_FLOAT) => Some(TAG_FLOAT),
        "**" | "**=" => None,
        // Everything else follows its operands: two ints give an int, a float
        // anywhere gives a float, and an operand whose tag never settled leaves
        // the result unsettled. Claiming TAG_FLOAT unconditionally is what made
        // a function returning `a + b` on two ints report a float.
        // Small integer arithmetic may promote: no single return tag is sound.
        "+" | "+=" | "-" | "-=" | "*" | "*=" | "//" | "//=" | "%" | "%="
            if matches!(lhs, Some(TAG_INT) | Some(TAG_BOOL))
                && matches!(rhs, Some(TAG_INT) | Some(TAG_BOOL)) => None,
        "+" | "+=" | "-" | "-=" | "*" | "*=" | "//" | "//=" | "%" | "%=" => {
            match (lhs?, rhs?) {
                (TAG_INT, TAG_INT) | (TAG_INT, TAG_BOOL) | (TAG_BOOL, TAG_INT)
                | (TAG_BOOL, TAG_BOOL) => Some(TAG_INT),
                (TAG_FLOAT, TAG_FLOAT) | (TAG_FLOAT, TAG_INT) | (TAG_INT, TAG_FLOAT)
                | (TAG_FLOAT, TAG_BOOL) | (TAG_BOOL, TAG_FLOAT) => Some(TAG_FLOAT),
                _ => None,
            }
        }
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
    // A `def` whose name is assigned again -- `@decorator` -- binds an
    // ordinary variable rather than naming the unit, so it needs storage like
    // any other global. Shared with `function_names`, which drops the same
    // units from the set of names that resolve to a unit: one helper, so the
    // two cannot disagree about which names are still `def`s.
    let rebound = crate::ir::lower::rebound_functions(units);
    let runtime_classes = crate::ir::lower::runtime_class_bindings(units);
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
            if (function_names.contains(&key) && !rebound.contains(&key) && !runtime_classes.contains(&key))
                || classes.contains_key(&key) && !runtime_classes.contains(&key)
                || imported.contains(&key)
            {
                continue;
            }
            names.insert(key);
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
/// The absolute module name behind every `IMPORT_NAME`, keyed by
/// `(unit name, offset)`.
///
/// `IMPORT_NAME` carries the name as *written*, so `from .api import X` says
/// only `api`. Resolving that once, here, is what keeps the alias pass and the
/// lowering from disagreeing about which module an import names.
pub(crate) fn collect_import_names(units: &[CodeUnit]) -> HashMap<(String, usize), String> {
    let mut names = HashMap::new();
    for unit in units {
        let significant: Vec<&PyInstruction> = unit
            .instructions
            .iter()
            .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
            .collect();
        for (index, instruction) in significant.iter().enumerate() {
            if instruction.opname != "IMPORT_NAME" {
                continue;
            }
            let raw = extract_name(instruction).unwrap_or_default();
            let level = import_level(&significant, index);
            names.insert(
                (unit.name.clone(), instruction.offset),
                resolve_import_name(unit, level, &raw),
            );
        }
    }
    names
}

/// The qualified symbol each `IMPORT_FROM` names, keyed `(unit name, offset)`.
///
/// A module-level import binds through the alias map and never needs a value.
/// Inside a *function* it is an ordinary local, stored by `STORE_FAST` and read
/// by `LOAD_FAST`, neither of which consults aliases -- so the value has to be
/// real. `platformdirs._set_platform_dir_class` is the case that needs it: it
/// imports a class inside the function and returns it.
pub(crate) fn collect_import_from_symbols(units: &[CodeUnit]) -> HashMap<(String, usize), String> {
    let mut symbols = HashMap::new();
    for unit in units {
        let significant: Vec<&PyInstruction> = unit
            .instructions
            .iter()
            .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
            .collect();
        let mut source: Option<String> = None;
        let mut module_chain = false;
        for (index, instruction) in significant.iter().enumerate() {
            match instruction.opname.as_str() {
                "IMPORT_NAME" => {
                    let raw = extract_name(instruction).unwrap_or_default();
                    let level = import_level(&significant, index);
                    let absolute = resolve_import_name(unit, level, &raw);
                    module_chain = import_has_no_fromlist(&significant, index);
                    source = Some(if module_chain {
                        absolute.split('.').next().unwrap_or(&absolute).to_owned()
                    } else {
                        absolute
                    });
                }
                "IMPORT_FROM" => {
                    if let (Some(parent), Some(member)) = (&source, extract_name(instruction)) {
                        symbols.insert(
                            (unit.name.clone(), instruction.offset),
                            qualify(parent, &member),
                        );
                        if module_chain {
                            let nested = format!("{parent}.{member}");
                            // A dotted `import ... as ...` walks from the root
                            // package, advancing at each IMPORT_FROM.
                            source = Some(nested);
                        }
                    }
                }
                _ => {}
            }
        }
    }
    symbols
}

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
        let mut module_chain = false;
        for (index, instruction) in significant.iter().enumerate() {
            match instruction.opname.as_str() {
                "IMPORT_NAME" => {
                    let raw = extract_name(instruction).unwrap_or_default();
                    let level = import_level(&significant, index);
                    let source = resolve_import_name(unit, level, &raw);
                    // Recorded even when the module is one pyib cannot build.
                    // The binding has to exist and has to say where it came
                    // from, or a read of the name falls through to an
                    // uninitialised local and evaluates to 0 -- see the
                    // unavailable-module check in `emit_load`, which turns it
                    // into a trap naming the module instead.
                    module_chain = import_has_no_fromlist(&significant, index);
                    imported = Some(source.clone());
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
                    if module_chain {
                        imported = Some(source.split('.').next().unwrap_or(&source).to_owned());
                    }
                }
                "IMPORT_FROM" => {
                    let (Some(source), Some(member)) = (&imported, extract_name(instruction))
                    else {
                        continue;
                    };
                    let submodule = if source.is_empty() {
                        member.clone()
                    } else {
                        format!("{source}.{member}")
                    };
                    let symbol = qualify(source, &member);
                    if module_chain {
                        imported = Some(submodule.clone());
                    }
                    // The binding name comes from the STORE_NAME that follows,
                    // which is what `as` changes.
                    let Some(local) = significant
                        .get(index + 1)
                        .filter(|next| next.opname == "STORE_NAME")
                        .and_then(|next| extract_name(next))
                    else {
                        continue;
                    };
                    // `from pkg import sub` names a *submodule*, not a member of
                    // `pkg`, whenever `pkg.sub` is itself compiled. It has to
                    // bind like `import pkg.sub` or the following `sub.f` would
                    // look for a member `f` of the package.
                    if module_chain || known_modules.contains(&submodule) {
                        module_refs.insert(qualify(&unit.module, &local), submodule);
                        continue;
                    }
                    aliases.insert(qualify(&unit.module, &local), symbol);
                }
                _ => {}
            }
        }
    }

    (aliases, module_refs)
}

/// The `level` operand of an `IMPORT_NAME`: the number of leading dots on a
/// relative import, 0 for an absolute one. The compiler pushes it as a constant
/// two instructions before the import (`level`, then the fromlist tuple).
fn import_level(significant: &[&PyInstruction], import_index: usize) -> usize {
    significant
        .get(import_index.wrapping_sub(2))
        .filter(|instruction| instruction.opname == "LOAD_CONST")
        .and_then(|instruction| instruction.argval.as_u64())
        .and_then(|level| usize::try_from(level).ok())
        .unwrap_or(0)
}

fn import_has_no_fromlist(significant: &[&PyInstruction], import_index: usize) -> bool {
    significant.get(import_index.wrapping_sub(1)).is_some_and(|instruction| {
        instruction.opname == "LOAD_CONST" && instruction.argval.is_null()
    })
}

/// The absolute module name an `IMPORT_NAME` refers to.
///
/// `IMPORT_NAME` carries the name as *written*, so `from .api import X` gives
/// `api` and the package has to be put back. `from . import x` gives an empty
/// name, which resolves to the package itself.
fn resolve_import_name(unit: &CodeUnit, level: usize, raw: &str) -> String {
    if level == 0 {
        return raw.to_owned();
    }
    let mut parts: Vec<&str> = if unit.module == "__main__" {
        Vec::new()
    } else {
        unit.module.split('.').collect()
    };
    // The first dot means "the package I am in": for a submodule that is its
    // parent, for a package's own `__init__` it is the package itself.
    if !unit.is_package {
        parts.pop();
    }
    for _ in 1..level {
        parts.pop();
    }
    if !raw.is_empty() {
        parts.push(raw);
    }
    parts.join(".")
}

/// Reject descriptor-building expressions the source extractor could not resolve.
/// Direct same-class `@x.setter` and `@x.deleter` pairs have already become
/// distinct accessor units. Forms still loading `.setter` or `.deleter` here
/// need a runtime property object (for example `@Base.x.setter`); treating their
/// last function as the getter would silently change both reads and writes.
pub(crate) fn check_property_setters(units: &[CodeUnit], classes: &HashMap<String, ClassInfo>) -> Result<(), String> {
    for unit in units {
        if !classes.contains_key(&unit.name) {
            continue;
        }
        for instruction in &unit.instructions {
            if !matches!(instruction.opname.as_str(), "LOAD_ATTR" | "LOAD_METHOD") {
                continue;
            }
            // `argrepr` carries a method bit in 3.12, so the name is the last
            // word rather than the whole string.
            let member = instruction.argrepr.rsplit(' ').next().unwrap_or("").trim();
            if matches!(member, "setter" | "deleter") {
                let class = unit.name.rsplit(':').next().unwrap_or(&unit.name);
                return Err(format!(
                    "class '{class}' defines an unresolved property {member}; \
                     native accessors currently require @property and matching \
                     @name.setter/@name.deleter definitions in the same class"
                ));
            }
        }
    }
    Ok(())
}

pub(crate) fn check_enum_subclassing(classes: &HashMap<String, ClassInfo>) -> Result<(), String> {
    for (class_name, info) in classes {
        for base in &info.bases {
            if let Some(base_info) = classes.get(base) {
                if base_info.enum_kind.is_some() {
                    let sub_simple = class_name.rsplit(':').next().unwrap_or(class_name);
                    let base_simple = base.rsplit(':').next().unwrap_or(base);
                    return Err(format!(
                        "TypeError: <enum '{sub_simple}'> cannot extend <enum '{base_simple}'>"
                    ));
                }
            }
        }
    }
    Ok(())
}

pub(crate) fn check_enum_dynamic_hooks(classes: &HashMap<String, ClassInfo>) -> Result<(), String> {
    for (class_name, info) in classes {
        if info.enum_kind.is_none() {
            continue;
        }
        let simple = class_name.rsplit(':').next().unwrap_or(class_name);
        if info.methods.contains_key("_generate_next_value_") {
            return Err(format!(
                "enum '{simple}' defines '_generate_next_value_', which pyib cannot model (use auto() instead)"
            ));
        }
        if info.methods.contains_key("__new__") {
            return Err(format!(
                "enum '{simple}' defines '__new__', which pyib cannot model"
            ));
        }
        // `_missing_` is handled at the lookup site (can_emit for Construct)
        // so the error names the call rather than the class, matching CPython's
        // hook semantics. No early error here.
    }
    Ok(())
}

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
            // A module docstring (`__doc__ = "..."`) followed by `from _mod import __doc__`
            // is benign in CPython stdlib wrappers (e.g. csv.py).
            if name == "__doc__"
                && significant.get(index.wrapping_sub(1)).is_some_and(|prev| {
                    prev.opname == "LOAD_CONST" && prev.argval.is_string()
                })
            {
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
            // module is resolved later, once import aliases are known. Handles
            // dotted bases like `enum.Enum` (`LOAD_NAME enum` + `LOAD_ATTR Enum`)
            // and generic bases like `Protocol[_T]` or `Mapping[K, V]` without
            // pulling subscript type arguments into `info.bases`.
            let mut base_stack: Vec<Option<String>> = Vec::new();
            let mut kw_count: usize = 0;
            let mut seen_class_name = false;
            for instr in &tail {
                if !seen_class_name {
                    if let JsonValue::String(text) = &instr.argval {
                        if !text.starts_with("<code object ") {
                            seen_class_name = true;
                        }
                    }
                    continue;
                }
                match instr.opname.as_str() {
                    "LOAD_NAME" | "LOAD_GLOBAL" => {
                        let qualified = extract_name(instr).map(|b| qualify(&unit.module, &b));
                        base_stack.push(qualified);
                    }
                    "LOAD_ATTR" => {
                        if let (Some(Some(top)), Some(attr)) = (base_stack.last_mut(), extract_name(instr)) {
                            top.push('.');
                            top.push_str(&attr);
                        }
                    }
                    "BINARY_SUBSCR" => {
                        // Pop the subscript argument (`_T`, `(K, V)`, ...), keep the base.
                        let _arg = base_stack.pop();
                    }
                    "BUILD_TUPLE" | "BUILD_LIST" => {
                        let count = instr.arg.unwrap_or(0);
                        for _ in 0..count {
                            base_stack.pop();
                        }
                        base_stack.push(None);
                    }
                    "LOAD_CONST" => {
                        base_stack.push(None);
                    }
                    "KW_NAMES" => {
                        kw_count = instr.argval.as_array().map(|items| items.len()).unwrap_or(0);
                    }
                    _ => {}
                }
            }
            if kw_count > 0 {
                base_stack.truncate(base_stack.len().saturating_sub(kw_count));
            }
            let bases: Vec<String> = base_stack.into_iter().flatten().collect();
            let next_index = classes.len() as u64;
            classes.insert(
                name,
                ClassInfo {
                    index: next_index,
                    methods: HashMap::new(),
                    properties: HashMap::new(),
                    statics: HashSet::new(),
                    classmethods: HashSet::new(),
                    bases,
                    unsupported: HashSet::new(),
                    class_consts: std::collections::BTreeMap::new(),
                    class_globals: std::collections::BTreeMap::new(),
                    enum_kind: None,
                    native_str: false,
                    dict_base: false,
                    list_base: false,
                    tuple_base: false,
                    ordered_base: false,
                    dict_kind: 0,
                    native_tuple_fields: None,
                    native_local: false,
                    enum_members: Vec::new(),
                    enum_aliases: std::collections::BTreeMap::new(),
                    enum_all_names: Vec::new(),
                    // Filled by `assign_attribute_slots`, once bases are
                    // resolved and the MRO can be walked.
                    attr_slots: Vec::new(),
                    declared_slots: None,
                    slot_restricted: false,
                    abstract_methods: None,
                    metaclass: None,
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
        // Detect `Enum` and friends before walking the body — a member is an
        // enum member rather than a `class_const` when the class is an enum.
        if info.enum_kind.is_none() {
            info.enum_kind = detect_enum_kind(&info.bases);
        }
        let significant: Vec<&PyInstruction> = body
            .instructions
            .iter()
            .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
            .collect();
        // Per-enum state for `auto()` and alias detection, reset per class.
        let mut next_auto: i64 = 1;
        let mut next_flag_bit: i64 = 0;
        let mut value_to_index: std::collections::BTreeMap<String, usize> = std::collections::BTreeMap::new();
        let mut name_to_index: std::collections::BTreeMap<String, usize> = std::collections::BTreeMap::new();
        for (index, instruction) in significant.iter().enumerate() {
            if instruction.opname != "STORE_NAME" {
                continue;
            }
            let Some(member) = extract_name(instruction) else {
                continue;
            };
            if member == "$pyib$namedtuple_layout$" {
                if let Some(text) = significant.get(index.wrapping_sub(1)).and_then(|i| i.argval.as_str()) {
                    info.native_tuple_fields = Some(text.split('\n').skip(1).map(str::to_owned).collect());
                    info.class_consts.insert(member, JsonValue::String(text.to_owned()));
                }
                continue;
            }
            if member == "$pyib$slots$" {
                if let Some(text) = significant.get(index.wrapping_sub(1)).and_then(|i| i.argval.as_str()) {
                    info.declared_slots = Some(if text.is_empty() {
                        Vec::new()
                    } else {
                        text.split('\n').map(str::to_owned).collect()
                    });
                }
                continue;
            }
            if member == "$pyib$abstract$" {
                if let Some(text) = significant.get(index.wrapping_sub(1)).and_then(|i| i.argval.as_str()) {
                    info.abstract_methods = Some(if text.is_empty() {
                        Vec::new()
                    } else {
                        text.split('\n').map(str::to_owned).collect()
                    });
                }
                continue;
            }
            if member == "$pyib$metaclass$" {
                if let Some(text) = significant.get(index.wrapping_sub(1)).and_then(|i| i.argval.as_str()) {
                    if !text.is_empty() && text != "ABCMeta" {
                        info.metaclass = Some(qualify(&body.module, text));
                    }
                }
                continue;
            }
            if member == "__slots__" {
                if let Some(previous) = significant.get(index.wrapping_sub(1)) {
                    if previous.opname == "LOAD_CONST" {
                        if let Some(text) = previous.argval.as_str() {
                            info.declared_slots = Some(vec![text.to_owned()]);
                        } else if let Some(items) = previous.argval.as_array() {
                            if let Some(names) = items
                                .iter()
                                .map(|v| v.as_str().map(str::to_owned))
                                .collect::<Option<Vec<_>>>()
                            {
                                info.declared_slots = Some(names);
                            }
                        }
                    }
                }
            }
            // Preserve the implicit qualname for ordinary-class attribute
            // lookup, without turning it into an Enum member.
            if member == "__qualname__" {
                if info.enum_kind.is_none() {
                    if let Some(previous) = significant.get(index.wrapping_sub(1)) {
                        if previous.opname == "LOAD_CONST" && previous.argval.is_string() {
                            info.class_consts.insert(member, previous.argval.clone());
                        }
                    }
                }
                continue;
            }
            // Emitted by the compiler for every class body, not user members.
            if matches!(member.as_str(), "__module__" | "__doc__"
                | "__firstlineno__" | "__static_attributes__" | "__classdictcell__") {
                continue;
            }
            // `boundary=` decides what a Flag does with a bit no member claims
            // (`DESIGN.md#enums` Stage 4): accepting and silently picking one policy
            // would be a subtly different answer for a program that asked for
            // another. Refuse the name -- accessing it reports, and the class
            // itself never carries the keyword.
            if member == "boundary" && info.enum_kind.is_some() {
                info.unsupported.insert(member.clone());
                continue;
            }
            let defines_function = significant
                .get(index.wrapping_sub(1))
                .is_some_and(|previous| previous.opname == "MAKE_FUNCTION");
            let method_alias = significant.get(index.wrapping_sub(1))
                .filter(|previous| matches!(previous.opname.as_str(), "LOAD_NAME" | "LOAD_GLOBAL"))
                .and_then(|previous| extract_name(previous))
                .and_then(|target| info.methods.get(&target).cloned());
            if info.enum_kind.is_none() {
                // A class namespace rebinds in source order. In particular a
                // fresh @property replaces the old descriptor, including its
                // setter/deleter; a plain method or constant masks it as well.
                info.methods.remove(&member);
                info.properties.remove(&member);
                info.class_consts.remove(&member);
                info.class_globals.remove(&member);
                info.unsupported.remove(&member);
                info.statics.remove(&member);
                info.classmethods.remove(&member);
                info.methods.remove(&format!("$pyib$set${member}"));
                info.methods.remove(&format!("$pyib$del${member}"));
            }
            let qualname = format!("{class_name}.{member}");
            let has_unit = unit_names.contains(qualname.as_str());
            if defines_function && has_unit {
                if matches!(
                    member.as_str(),
                    "__init_subclass__" | "__prepare__" | "__instancecheck__" | "__subclasscheck__"
                ) {
                    info.classmethods.insert(member.clone());
                } else if member == "__new__" {
                    info.statics.insert(member.clone());
                }
                info.methods.insert(member, qualname);
                continue;
            }
            // `__rmul__ = __mul__`: a method bound under a second name in the
            // class body, which is how Python spells "these two are the same
            // method". The value is a plain load of a name the body has already
            // stored, so the alias resolves to whatever unit that name resolved
            // to and both names dispatch to one implementation.
            //
            // Codon's `chaos` needs it: `GVector.__rmul__ = __mul__` is what
            // makes `basis * point` work, and without the alias the reflected
            // operand had no method to reach and the multiplication was applied
            // to the instance's row id instead.
            //
            // Enums are left out: a bare name in an enum body is a *member*
            // alias, which the block below decides with its own rules.
            if !defines_function && info.enum_kind.is_none() {
                if let Some(target) = method_alias {
                    info.methods.insert(member, target);
                    continue;
                }
            }
            // Enum members vs class-level constants. An `Enum`'s `STORE_NAME`
            // is an enum member, not a `class_const`; a plain class's is the
            // latter. This is Stage 1 of `DESIGN.md#enums`.
            if info.enum_kind.is_some() {
                let mut member_value: Option<JsonValue> = None;
                let mut is_alias = false;
                let mut alias_target: Option<String> = None;
                if let Some(prev) = significant.get(index.wrapping_sub(1)) {
                    if prev.opname == "LOAD_CONST" || prev.opname == "LOAD_SMALL_INT" {
                        let is_eligible = match &prev.argval {
                            JsonValue::Number(_) => true,
                            JsonValue::Bool(_) => true,
                            JsonValue::Null => true,
                            JsonValue::String(text) => !text.starts_with("<code object "),
                            _ => false,
                        };
                        if is_eligible {
                            member_value = Some(prev.argval.clone());
                        }
                    } else if prev.opname == "CALL" {
                        let auto_detected = significant
                            .get(index.wrapping_sub(2))
                            .is_some_and(|load| {
                                if let Some(name) = extract_name(load) {
                                    name == "auto" || name.ends_with(".auto")
                                } else {
                                    false
                                }
                            });
                        if auto_detected {
                            let kind = info.enum_kind.as_ref().unwrap();
                            let auto_val = match kind {
                                EnumKind::Flag | EnumKind::IntFlag => {
                                    let v = 1i64 << next_flag_bit;
                                    next_flag_bit += 1;
                                    JsonValue::Number(serde_json::Number::from(v))
                                }
                                EnumKind::Str => {
                                    JsonValue::String(member.to_lowercase())
                                }
                                _ => {
                                    let v = next_auto;
                                    next_auto += 1;
                                    JsonValue::Number(serde_json::Number::from(v))
                                }
                            };
                            member_value = Some(auto_val);
                        }
                    } else if matches!(prev.opname.as_str(), "LOAD_NAME" | "LOAD_GLOBAL") {
                        if let Some(alias_name) = extract_name(prev) {
                            if name_to_index.contains_key(&alias_name) {
                                is_alias = true;
                                alias_target = Some(alias_name);
                            }
                        }
                    }
                }
                if let Some(val) = member_value.clone() {
                    let key = serde_json::to_string(&val).unwrap_or_default();
                    if let Some(&existing_idx) = value_to_index.get(&key) {
                        info.enum_aliases.insert(member.clone(), existing_idx);
                        name_to_index.insert(member.clone(), existing_idx);
                        // Namespace order, not name order: `__members__`
                        // iterates this (DESIGN.md#enums Stage 2).
                        info.enum_all_names.push((member.clone(), existing_idx));
                        continue;
                    }
                }
                if is_alias {
                    if let Some(target) = alias_target {
                        if let Some(&idx) = name_to_index.get(&target) {
                            info.enum_aliases.insert(member.clone(), idx);
                            name_to_index.insert(member.clone(), idx);
                            info.enum_all_names.push((member.clone(), idx));
                            continue;
                        }
                    }
                    info.unsupported.insert(member.clone());
                    continue;
                }
                if let Some(val) = member_value {
                    let idx = info.enum_members.len();
                    let key = serde_json::to_string(&val).unwrap_or_default();
                    value_to_index.insert(key, idx);
                    name_to_index.insert(member.clone(), idx);
                    info.enum_all_names.push((member.clone(), idx));
                    info.enum_members.push(EnumMember {
                        name: member.clone(),
                        value: val.clone(),
                    });
                    if matches!(info.enum_kind, Some(EnumKind::Flag) | Some(EnumKind::IntFlag)) {
                        next_flag_bit = info.enum_members.len() as i64;
                    } else if matches!(
                        info.enum_kind,
                        Some(EnumKind::Plain) | Some(EnumKind::Int) | Some(EnumKind::Str)
                    ) {
                        if let JsonValue::Number(n) = &val {
                            if let Some(v) = n.as_i64() {
                                if v >= next_auto {
                                    next_auto = v + 1;
                                }
                            }
                        }
                    }
                    continue;
                }
                // Not a recognized enum member shape — fall through to
                // decorator/unsupported handling so it refuses by name.
            } else {
                if let Some(global) = significant.get(index.wrapping_sub(1))
                    .filter(|prev| matches!(prev.opname.as_str(), "LOAD_NAME" | "LOAD_GLOBAL"))
                    .and_then(|prev| extract_name(prev))
                    .filter(|name| name.starts_with("$pyib$class_value$")) {
                    info.class_globals.insert(member.clone(), qualify(&body.module, &global));
                    continue;
                }
                // A class-level constant: `LOAD_CONST <value>` / `STORE_NAME`.
                // Only scalar constants that `const_tag` already folds are honest
                // to treat as immediates — an expression like `RED = 1 + other`
                // is not a `LOAD_CONST` and stays in `unsupported` with a named
                // error. This is Stage 0 of `DESIGN.md#enums`.
                if let Some(prev) = significant.get(index.wrapping_sub(1)) {
                    if prev.opname == "LOAD_CONST" || prev.opname == "LOAD_SMALL_INT" {
                        let is_eligible = match &prev.argval {
                            JsonValue::Number(_) => true,
                            JsonValue::Bool(_) => true,
                            JsonValue::Null => true,
                            JsonValue::String(text) => !text.starts_with("<code object "),
                            _ => false,
                        };
                        if is_eligible {
                            info.class_consts.insert(member.clone(), prev.argval.clone());
                            continue;
                        }
                    }
                }
            }
            // Decorators that change nothing pyib models drop out, so
            // `@property @abstractmethod` is read as a plain `@property` and a
            // bare `@abstractmethod` as a plain method.
            let effective = decorators_before(&significant, index).map(|names| {
                names
                    .into_iter()
                    .filter(|name| !is_identity_decorator(name))
                    .collect::<Vec<_>>()
            });
            match effective.as_deref() {
                // `@property` stores the decorator's return value, so the
                // STORE_NAME follows a CALL rather than a MAKE_FUNCTION. The
                // underlying function is still a normal unit; it is just read
                // as an attribute instead of called.
                // `enum.property` is the same — the synthetic `enum` module's
                // `property` (DESIGN.md#enums Stage 5). A qualified name ending in
                // `.property` is therefore treated the same as bare `property`.
                Some([single]) if has_unit && (single == "property" || single.ends_with(".property")) => {
                    info.properties.insert(member, qualname);
                }
                // Structural, exactly as `@property` above is: the decorator's
                // *name* is the whole of what pyib reads, and the function
                // underneath is an ordinary unit. What the two change is the
                // call, not the definition -- see `MemberBinding`.
                Some([single]) if has_unit && single == "staticmethod" => {
                    info.statics.insert(member.clone());
                    info.methods.insert(member, qualname);
                }
                Some([single]) if has_unit && single == "classmethod" => {
                    info.classmethods.insert(member.clone());
                    info.methods.insert(member, qualname);
                }
                Some([]) if has_unit => {
                    info.methods.insert(member, qualname);
                }
                // Any other decorated definition, or a class variable.
                _ => {
                    info.unsupported.insert(member);
                }
            }
        }
    }

    classes
}

/// Offsets of `LOAD_GLOBAL`s that carry their own call marker, keyed
/// `(unit name, offset)`.
///
/// Rewrite each class's bases to the key its base is actually stored under.
///
/// `collect_classes` can only qualify a base with the module that *names* it,
/// which is wrong the moment the base was imported: `class Unix(PlatformDirsABC)`
/// in `platformdirs/unix.py` records `platformdirs.unix:PlatformDirsABC`, but
/// the class lives at `platformdirs.api:PlatformDirsABC`. The MRO then stops at
/// the subclass and every inherited member -- `__init__` included -- looks like
/// it does not exist.
///
/// Follows alias chains for the same reason `resolve_symbol` does: a package
/// that re-exports its base takes two hops to get there.
pub(crate) fn resolve_class_bases(
    classes: &mut HashMap<String, ClassInfo>,
    aliases: &HashMap<String, String>,
    module_refs: &HashMap<String, String>,
) {
    let defined: HashSet<String> = classes.keys().cloned().collect();
    let resolve = |start: &String| -> String {
        let mut key = start.clone();
        for _ in 0..=aliases.len() + module_refs.len() {
            if defined.contains(&key) {
                return key;
            }
            if let Some(next) = aliases.get(&key) {
                key = next.clone();
                continue;
            }
            // Dotted base like `__main__:enum.Enum` where the prefix
            // `__main__:enum` is an alias for `enum` (from `import enum`).
            if let Some(dot) = key.split_once(':').and_then(|(_, name)| name.find('.')) {
                let dot = key.find(':').unwrap() + 1 + dot;
                let (prefix, suffix) = key.split_at(dot);
                let prefix = prefix.to_owned();
                if let Some(source) = module_refs.get(&prefix) {
                    let dotted = format!("{source}{suffix}");
                    if let Some((module, member)) = dotted.rsplit_once('.') {
                        key = qualify(module, member);
                        continue;
                    }
                }
                if let Some(next) = aliases.get(&prefix) {
                    key = format!("{next}{suffix}");
                    continue;
                }
            }
            return key;
        }
        key
    };
    for info in classes.values_mut() {
        info.bases = info.bases.iter().map(&resolve).collect();
        info.metaclass = info.metaclass.take().map(|m| resolve(&m));
    }
}

/// Class names from `class` up through its bases, over a bare class map.
///
/// Layouts, methods, properties and constants share Python's C3 order. Builtin
/// bases with separate native layouts are checked elsewhere and carry no user
/// members here.
pub(crate) fn mro_over(classes: &HashMap<String, ClassInfo>, class: &str) -> Vec<String> {
    class_mro(classes, class, &mut HashMap::new(), &mut HashSet::new())
        .expect("class hierarchies were validated before assigning layouts")
}

pub(crate) fn check_class_mros(classes: &HashMap<String, ClassInfo>) -> Result<(), String> {
    let mut cache = HashMap::new();
    for class in classes.keys() {
        class_mro(classes, class, &mut cache, &mut HashSet::new())?;
    }
    Ok(())
}

fn class_mro(
    classes: &HashMap<String, ClassInfo>,
    class: &str,
    cache: &mut HashMap<String, Vec<String>>,
    active: &mut HashSet<String>,
) -> Result<Vec<String>, String> {
    if let Some(order) = cache.get(class) {
        return Ok(order.clone());
    }
    let Some(info) = classes.get(class) else { return Ok(Vec::new()); };
    if !active.insert(class.to_owned()) {
        return Err(format!("cyclic class inheritance for '{class}'"));
    }
    let bases: Vec<String> = info.bases.iter().filter(|base| classes.contains_key(*base)).cloned().collect();
    let mut sequences = Vec::new();
    for base in &bases {
        sequences.push(class_mro(classes, base, cache, active)?);
    }
    sequences.push(bases);
    let mut order = vec![class.to_owned()];
    loop {
        sequences.retain(|sequence| !sequence.is_empty());
        if sequences.is_empty() { break; }
        let head = sequences.iter().map(|sequence| &sequence[0])
            .find(|head| sequences.iter().all(|sequence| !sequence[1..].contains(head)))
            .cloned()
            .ok_or_else(|| format!("inconsistent or repeated class bases for '{class}'"))?;
        order.push(head.clone());
        for sequence in &mut sequences {
            if sequence[0] == head { sequence.remove(0); }
        }
    }
    active.remove(class);
    cache.insert(class.to_owned(), order.clone());
    Ok(order)
}

/// The local a `STORE_ATTR` stores through, when the bytecode says so plainly.
///
/// `STORE_ATTR` takes its receiver off the stack, so the name is not on the
/// instruction. Two shapes account for every attribute store CPython emits for
/// the subset pyib compiles, and both are read here rather than simulated:
///
/// * `obj.x = v` ends `LOAD_FAST obj; STORE_ATTR x`, so the receiver is the
///   instruction before.
/// * `obj.x += v` ends `... SWAP 2; STORE_ATTR x`, and the receiver was pushed
///   at the head of the sequence: `LOAD_FAST obj; COPY 1; LOAD_ATTR x`.
///
/// Anything else -- a receiver that is itself an attribute, a subscript, a call
/// -- gets `None`, which is the answer that costs a slot rather than losing
/// one. `LOAD_FAST` is matched by prefix so the specialised forms
/// (`LOAD_FAST_CHECK`, `LOAD_FAST_BORROW`) count as the same load.
fn store_attr_receiver(instructions: &[PyInstruction], index: usize) -> Option<String> {
    let is_load_fast =
        |instruction: &PyInstruction| instruction.opname.starts_with("LOAD_FAST");
    let previous = instructions.get(index.checked_sub(1)?)?;
    if is_load_fast(previous) {
        return extract_name(previous);
    }
    if previous.opname != "SWAP" {
        return None;
    }
    // The augmented form. Walk back to the `LOAD_ATTR` of the same name that
    // opened the read-modify-write, and take the load feeding the `COPY` under
    // it. Stopping at the first match is right because a nested augmented
    // store of the same name cannot appear between the two.
    let name = extract_name(instructions.get(index)?)?;
    let mut cursor = index.checked_sub(2)?;
    loop {
        let instruction = instructions.get(cursor)?;
        if instruction.opname == "LOAD_ATTR" && extract_name(instruction).as_deref() == Some(&name)
        {
            let copy = instructions.get(cursor.checked_sub(1)?)?;
            let load = instructions.get(cursor.checked_sub(2)?)?;
            if copy.opname == "COPY" && is_load_fast(load) {
                return extract_name(load);
            }
            return None;
        }
        cursor = cursor.checked_sub(1)?;
    }
}

/// Give every class a fixed slot layout for its instance attributes.
///
/// The set of attributes an instance can hold is knowable here: `STORE_ATTR`
/// always carries a constant name, and pyib models no `setattr`. Fixing a slot
/// per name is what lets `emit_object_load_attr` index the attribute storage at a
/// constant rather than call `pyib_dict_find`, which scanned every entry through
/// `pyib_deep_equal` -- so an attribute read cost a string compare per attribute
/// the instance had.
///
/// A `STORE_ATTR` is attributed to `C` only when it is inside one of `C`'s
/// methods *and* stores through that method's own `self`. Every other one --
/// module level, a plain function taking an instance, and `other.x = 1` inside
/// a method -- names a receiver whose class is not known without tracking
/// values across calls, so it is added to every class. Over-wide is safe (a
/// spare slot costs one unused entry); missing a name would be a store with
/// nowhere to go.
///
/// The receiver used to go unread, so *any* store inside `C.method` was `C`'s.
/// Codon's `go` is the program that shows what that costs: `Board.useful` does
/// `neighbour_ref.temp_ledges = ...` on a `Square`, so `temp_ledges` became a
/// slot of `Board` and `Square` never got one -- and the store landed in the
/// slot-miss arm, which exits. A name attributed to the wrong class is a name
/// missing from the right one, which is why the conservative direction here is
/// *fewer* attributions rather than more.
///
/// The union runs over the MRO, because a subclass instance carries whatever the
/// base's `__init__` sets on it.
/// The hidden slot holding a dict subclass instance's dict.
pub(crate) const DICT_BASE_SLOT: &str = "$base";

/// The hidden slot holding an instance's dynamically named attributes.
pub(crate) const DYNAMIC_ATTRIBUTE_SLOT: &str = "$dict";
/// The hidden slot listing an instance's attributes in first-assignment
/// order, which is what `__dict__` iterates in.
pub(crate) const ATTRIBUTE_ORDER_SLOT: &str = "$order";

/// Whether the program names attributes at run time or reads `__dict__`.
///
/// A `__setattr__` override, or a call of it, counts: it receives the name as a
/// value and usually ends in `object.__setattr__(self, name, value)`, a store by
/// a name the slot layout may not have.
pub(crate) fn uses_dynamic_attributes(units: &[CodeUnit]) -> bool {
    units.iter().any(|unit| {
        unit.name.ends_with(".__setattr__")
            || unit.instructions.iter().any(|instr| match instr.opname.as_str() {
                "LOAD_GLOBAL" | "LOAD_NAME" => matches!(
                    instr.argrepr.rsplit(' ').next().unwrap_or("").trim(),
                    "setattr" | "getattr" | "hasattr" | "delattr" | "vars"
                ),
                "LOAD_ATTR" | "LOAD_METHOD" | "LOAD_SUPER_ATTR" => matches!(
                    instr.argrepr.rsplit(' ').next().unwrap_or("").trim(),
                    "__dict__" | "__setattr__"
                ),
                _ => false,
            })
    })
}

pub(crate) fn assign_attribute_slots(
    units: &[CodeUnit],
    classes: &mut HashMap<String, ClassInfo>,
) {
    if classes.is_empty() {
        return;
    }
    let class_names: Vec<String> = classes.keys().cloned().collect();
    let mut own: HashMap<String, BTreeSet<String>> = HashMap::new();
    let mut floating: BTreeSet<String> = BTreeSet::new();

    for unit in units {
        // The longest matching prefix wins, so a method of a nested class is
        // not claimed by the class enclosing it.
        let owner = class_names
            .iter()
            .filter(|name| unit.name.starts_with(&format!("{name}.")))
            .max_by_key(|name| name.len())
            .cloned();
        for (index, instruction) in unit.instructions.iter().enumerate() {
            if instruction.opname != "STORE_ATTR" {
                continue;
            }
            let Some(name) = extract_name(instruction) else {
                continue;
            };
            let claimed = owner.as_ref().filter(|class| {
                // A static method's first parameter is not a receiver, and a
                // classmethod's is the class rather than an instance; neither
                // can claim a name for the class it is written in.
                let bare = unit.name.rsplit_once('.').map_or("", |(_, bare)| bare);
                let plain = classes.get(*class).is_none_or(|info| {
                    !info.statics.contains(bare) && !info.classmethods.contains(bare)
                });
                let receiver = store_attr_receiver(&unit.instructions, index);
                plain
                    && unit.arg_count >= 1
                    && receiver.as_deref() == unit.varnames.first().map(String::as_str)
            });
            match claimed {
                Some(class) => {
                    own.entry(class.clone()).or_default().insert(name);
                }
                None => {
                    floating.insert(name);
                }
            }
        }
    }

    // A program that names attributes at run time (`setattr(self, key, v)`)
    // or reads `__dict__` gives every class one more slot, `$dict`: a dict of
    // the attributes no slot was laid out for (`runtime/protocol.c`).
    if uses_dynamic_attributes(units) {
        floating.insert(DYNAMIC_ATTRIBUTE_SLOT.to_owned());
        floating.insert(ATTRIBUTE_ORDER_SLOT.to_owned());
    }

    // Collected before any mutation, since the MRO walk reads the same map.
    // `BTreeSet` is what makes the slot order sorted and so stable across runs.
    let layouts: Vec<(String, Vec<String>, bool)> = class_names
        .iter()
        .map(|class| {
            let mro = mro_over(classes, class);
            let restricted = mro.iter().all(|ancestor| {
                classes.get(ancestor).is_some_and(|info| {
                    info.declared_slots
                        .as_ref()
                        .is_some_and(|slots| !slots.iter().any(|s| s == "__dict__"))
                })
            });
            let mut names = BTreeSet::new();
            if classes.get(class).is_some_and(|info| info.dict_base || info.list_base) {
                names.insert(DICT_BASE_SLOT.to_owned());
            }
            if restricted {
                for ancestor in mro {
                    if let Some(declared) = classes.get(&ancestor).and_then(|info| info.declared_slots.as_ref()) {
                        for slot in declared {
                            if slot != "__dict__" && slot != "__weakref__" {
                                names.insert(slot.clone());
                            }
                        }
                    }
                }
            } else {
                names.extend(floating.iter().cloned());
                for ancestor in mro {
                    if let Some(found) = own.get(&ancestor) {
                        names.extend(found.iter().cloned());
                    }
                    if let Some(declared) = classes.get(&ancestor).and_then(|info| info.declared_slots.as_ref()) {
                        for slot in declared {
                            if slot != "__dict__" && slot != "__weakref__" {
                                names.insert(slot.clone());
                            }
                        }
                    }
                }
            }
            (class.clone(), names.into_iter().collect(), restricted)
        })
        .collect();

    for (class, slots, restricted) in layouts {
        if let Some(info) = classes.get_mut(&class) {
            info.attr_slots = slots;
            info.slot_restricted = restricted;
        }
    }
}

/// Decorators that do nothing pyib needs to model, so a definition wearing one
/// is treated as if it were bare.
///
/// `abstractmethod` only marks a member as needing an override; the body it
/// decorates is a stub, and the concrete subclass is what any call resolves to
/// through the MRO. Divergence: CPython refuses to instantiate a class with an
/// unimplemented abstract member, and pyib will happily call the stub instead.
pub(crate) fn is_identity_decorator(name: &str) -> bool {
    name == "abstractmethod"
}

pub(crate) fn detect_enum_kind(bases: &[String]) -> Option<EnumKind> {
    for base in bases {
        let simple = base.rsplit(&[':', '.'][..]).next().unwrap_or(base.as_str());
        match simple {
            "Enum" => return Some(EnumKind::Plain),
            "IntEnum" => return Some(EnumKind::Int),
            "StrEnum" => return Some(EnumKind::Str),
            "Flag" => return Some(EnumKind::Flag),
            "IntFlag" => return Some(EnumKind::IntFlag),
            _ => {}
        }
    }
    None
}

/// The decorators applied to the definition stored at `store_index`, outermost
/// first, or `None` when the shape is not a decorated definition at all.
///
/// A decorated method compiles to one `LOAD_NAME` per decorator, then the
/// function build, then one `CALL` per decorator:
///
/// ```text
/// LOAD_NAME property        # outermost decorator, applied last
/// LOAD_NAME abstractmethod
/// LOAD_CONST ('return', 'str')   # only when the definition is annotated
/// LOAD_CONST <code object>
/// MAKE_FUNCTION 4
/// CALL                      # abstractmethod(f)
/// CALL                      # property(...)
/// STORE_NAME
/// ```
///
/// The annotations constant is what made this worth generalising: a library
/// that annotates its return types (`-> str`) pushes an extra `LOAD_CONST`, and
/// matching a fixed offset back from the store missed every one of them --
/// reporting an ordinary `@property` as an unsupported member.
///
/// A parameterised decorator (`@lru_cache(maxsize=1)`) has its own `CALL`
/// *before* `MAKE_FUNCTION`, so the walk lands on that call rather than on a
/// name load and reports `None`, which is what leaves it unsupported.
pub(crate) fn decorators_before(
    significant: &[&PyInstruction],
    store_index: usize,
) -> Option<Vec<String>> {
    // One trailing CALL per decorator applied.
    let mut count = 0usize;
    while significant
        .get(store_index.wrapping_sub(count + 1))
        .is_some_and(|instruction| instruction.opname.starts_with("CALL"))
    {
        count += 1;
    }
    if count == 0 {
        return None;
    }

    let make_idx = store_index.checked_sub(count + 1)?;
    let make = significant.get(make_idx)?;
    if make.opname != "MAKE_FUNCTION" {
        return None;
    }
    let flags = make.arg.unwrap_or(0);
    let code_idx = make_idx.checked_sub(1)?;
    let code = significant.get(code_idx)?;
    if code.opname != "LOAD_CONST" {
        return None;
    }
    // Defaults and annotations sit between decorator loads and the code
    // object. Walk their literal/hoisted expressions rather than mistaking
    // them for decorators or losing staticmethod/classmethod metadata.
    fn skip_expression(code: &[&PyInstruction], end: usize) -> Option<usize> {
        let at = end.checked_sub(1)?;
        let instruction = code.get(at)?;
        let inputs = match instruction.opname.as_str() {
            "LOAD_CONST" | "LOAD_NAME" | "LOAD_GLOBAL" | "LOAD_CLOSURE" => 0,
            "LOAD_ATTR" => 1,
            "BUILD_TUPLE" | "BUILD_LIST" => usize::try_from(instruction.arg?).ok()?,
            "BUILD_CONST_KEY_MAP" => usize::try_from(instruction.arg?).ok()? + 1,
            "BUILD_MAP" => usize::try_from(instruction.arg?).ok()? * 2,
            _ => return None,
        };
        let mut start = at;
        for _ in 0..inputs { start = skip_expression(code, start)?; }
        Some(start)
    }
    let mut loads_end = code_idx;
    for flag in [0x08, 0x04, 0x02, 0x01] {
        if flags & flag != 0 { loads_end = skip_expression(significant, loads_end)?; }
    }
    // Scan backwards for contiguous LOAD_NAME / LOAD_GLOBAL / LOAD_ATTR.
    let mut loads_start = loads_end;
    while loads_start > 0 {
        let op = significant.get(loads_start - 1)?.opname.as_str();
        if matches!(op, "LOAD_NAME" | "LOAD_GLOBAL" | "LOAD_ATTR") {
            loads_start -= 1;
        } else {
            break;
        }
    }
    if loads_start == loads_end {
        return None;
    }
    // Parse contiguous loads into qualified decorator names.
    // Each decorator is LOAD_NAME/GLOBAL followed by zero or more LOAD_ATTR.
    let mut names: Vec<String> = Vec::new();
    let mut i = loads_start;
    while i < loads_end {
        let first = significant.get(i)?;
        if !matches!(first.opname.as_str(), "LOAD_NAME" | "LOAD_GLOBAL") {
            return None;
        }
        let mut qual = first.argval.as_str()?.to_owned();
        i += 1;
        while i < loads_end && significant.get(i)?.opname == "LOAD_ATTR" {
            let attr = significant.get(i)?.argval.as_str()?;
            qual.push('.');
            qual.push_str(attr);
            i += 1;
        }
        names.push(qual);
    }
    if names.len() != count {
        return None;
    }
    Some(names)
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
            if flags & 0x01 == 0 || flags & 0x02 != 0 {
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
            // A closure's cells (`LOAD_CLOSURE ... BUILD_TUPLE n`, which a
            // method calling `super()` has for `__class__`) sit between the
            // defaults tuple and the code object.
            let mut position = index.wrapping_sub(2);
            if flags & 0x08 != 0 {
                let Some(cells) = loads.get(position).filter(|i| i.opname == "BUILD_TUPLE") else {
                    continue;
                };
                let count = cells.arg.and_then(|n| usize::try_from(n).ok()).unwrap_or(0);
                position = position.wrapping_sub(1 + count);
            }
            let Some(values) = loads
                .get(position)
                .and_then(|i| i.argval.as_array())
            else {
                continue;
            };
            defaults.insert(name, values.clone());
        }
    }
    defaults
}

/// Every name the program mentions, for deciding which stdlib constants have to
/// be interned before the string table freezes.
///
/// Deliberately coarse. A name here does not mean the program reaches that
/// stdlib member -- a local called `sep` looks the same as `os.sep` -- so this
/// over-includes, which costs a few bytes. Under-including would be the
/// dangerous direction, and it fails loudly rather than quietly: a constant
/// missing from the table makes `string_id` return "string value 'x' is missing
/// from string table", which fails the compile.
pub(crate) fn referenced_names(units: &[CodeUnit]) -> HashSet<String> {
    let mut names = HashSet::new();
    for unit in units {
        for instruction in &unit.instructions {
            let argrepr = match instruction.opname.as_str() {
                "LOAD_NAME" | "LOAD_GLOBAL" | "IMPORT_FROM" | "IMPORT_NAME" | "LOAD_ATTR"
                | "LOAD_METHOD" | "STORE_NAME" | "STORE_GLOBAL" => instruction.argrepr.trim(),
                _ => continue,
            };
            // A method-style load renders as `NULL|self + name`, and an import
            // as a dotted path; take the whole thing and each component, since
            // either spelling can be what names the member.
            names.insert(argrepr.to_owned());
            for part in argrepr.split([' ', '.', '|', '+']) {
                let part = part.trim();
                if !part.is_empty() {
                    names.insert(part.to_owned());
                }
            }
        }
    }
    names
}

pub(crate) fn collect_string_constants(units: &[CodeUnit]) -> (HashMap<String, usize>, Vec<String>) {
    let mut ids = HashMap::new();
    let mut values = Vec::new();
    for unit in units {
        collect_unit_string_constants(unit, &mut ids, &mut values);
    }
    (ids, values)
}

/// The bridge's tag for `...` (see `normalize` in python_bridge.rs).
fn is_ellipsis_marker(value: &JsonValue) -> bool {
    value.as_object().is_some_and(|map| map.len() == 1 && map.contains_key("__pyib_ellipsis__"))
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
                    // LIST_EXTEND) fails to resolve its string ids. The
                    // elements can be folded tuples *themselves* -- a list of
                    // pairs folds to one constant of nested arrays once there
                    // are enough of them -- so this walks rather than scans.
                    JsonValue::Array(elements) => {
                        intern_nested_strings(elements, ids, values);
                        if elements.iter().any(is_ellipsis_marker) {
                            intern_string(ids, values, "Ellipsis");
                        }
                        stack.push(None);
                    }
                    // `...` loads as the string CPython prints for it.
                    marker if is_ellipsis_marker(marker) => {
                        intern_string(ids, values, "Ellipsis");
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
            "KW_NAMES" => {
                if let JsonValue::Array(elements) = &instruction.argval {
                    intern_nested_strings(elements, ids, values);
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
            "UNPACK_SEQUENCE" | "UNPACK_EX" => {
                let count = match instruction.opname.as_str() {
                    // Two packed counts, plus the star's list.
                    "UNPACK_EX" => {
                        let arg = instruction
                            .arg
                            .and_then(|value| usize::try_from(value).ok())
                            .unwrap_or(0);
                        (arg & 0xFF) + (arg >> 8) + 1
                    }
                    _ => instruction
                        .arg
                        .and_then(|value| usize::try_from(value).ok())
                        .unwrap_or(0),
                };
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

/// Every string in a folded constant, however deeply the constants nest.
fn intern_nested_strings(
    elements: &[JsonValue],
    ids: &mut HashMap<String, usize>,
    values: &mut Vec<String>,
) {
    for element in elements {
        match element {
            JsonValue::String(value) => {
                intern_string(ids, values, value);
            }
            JsonValue::Array(nested) => intern_nested_strings(nested, ids, values),
            _ => {}
        }
    }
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
            || is_iteration_step(&instruction.opname))
            && jump_target(instruction).is_ok()
        {
            if let Ok(target) = jump_target(instruction) {
                leaders.insert(target);
            }
        }

        if is_conditional_jump(&instruction.opname)
            || is_unconditional_jump(&instruction.opname)
            || is_iteration_step(&instruction.opname)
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

// Reading a name off an instruction lives in `crate::ir::names`, because the IR
// pipeline needs it and must not reach into the emitter. Re-exported here so the
// call sites that grew up around it are unchanged.
pub(crate) use crate::ir::names::extract_name;

pub(crate) fn sanitize_ident(name: &str) -> String {
    let mut out = String::with_capacity(name.len());
    for ch in name.chars() {
        // '$' only occurs in extractor-generated identifiers. Preserve it so
        // `$pyib$set$x` cannot collide with the legal source name `_pyib_set_x`.
        if ch.is_ascii_alphanumeric() || ch == '_' || ch == '$' {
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
    matches!(
        opname,
        "JUMP_FORWARD" | "JUMP_BACKWARD" | "JUMP_ABSOLUTE" | "JUMP_BACKWARD_NO_INTERRUPT"
    )
}

/// Opcodes that step an iterator and branch on whether it produced anything:
/// `FOR_ITER` for a `for` loop, `SEND` for `yield from`. Both have two
/// successors -- the item path falls through, the exhausted path jumps -- so
/// both need the same block structure a conditional jump does.
pub(crate) fn is_iteration_step(opname: &str) -> bool {
    matches!(opname, "FOR_ITER" | "SEND")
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

/// A scratch slot in the current function's **entry** block, wherever the
/// builder happens to be standing.
///
/// `build_alloca` puts the allocation at the insert point, and almost every
/// scratch slot here is created while emitting an instruction -- so it lands
/// inside whatever block that instruction occupies. An `alloca` reached twice
/// allocates twice: the stack it takes is only given back when the *function*
/// returns, so one inside a loop grows the stack once per iteration, without
/// bound. `mandelbrot` in the Codon corpus is a module-body loop nest whose
/// `z ** 2` slot did exactly that, and it overflowed an 8 MB stack at N=64
/// under ASan, whose redzones make each allocation bigger. Its need scaled with
/// the iteration count, which is the signature.
///
/// Two things follow from putting it in the entry block instead. The stack cost
/// becomes one slot per *site* rather than one per execution, and `mem2reg` can
/// promote it -- it only promotes allocas in the entry block, so every one of
/// these was also a store and a load LLVM was obliged to keep.
///
/// Hoisting is sound for a slot that is written and read within the iteration
/// that makes it, which is what all of these are: an out-parameter for a
/// runtime call, read back immediately after. It would *not* be sound for a
/// slot whose address outlives the iteration, and there are none -- an address
/// that escapes a frame here goes into a table, not onto the stack.
///
/// A separate builder rather than saving and restoring the caller's position:
/// the caller keeps emitting where it was, and no path through this can leave
/// the insert point moved.
pub(crate) fn entry_alloca<'ctx, T: BasicType<'ctx>>(
    state: &CompilerState<'ctx>,
    ty: T,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| format!("alloca `{name}` emitted outside a function"))?;
    let entry = function
        .get_first_basic_block()
        .ok_or_else(|| format!("alloca `{name}` emitted into a function with no entry block"))?;
    let at = state.context.create_builder();
    // Before the entry block's first instruction, so repeated calls stack up in
    // a run at the top rather than after a terminator the block already has.
    match entry.get_first_instruction() {
        Some(first) => at.position_before(&first),
        None => at.position_at_end(entry),
    }
    at.build_alloca(ty, name).map_err(builder_error)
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
    fn division_return_facts_do_not_unbox_promoted_integers() {
        for symbol in ["//", "%", "//=", "%="] {
            for left in [TAG_INT, TAG_BOOL, TAG_BIGINT] {
                for right in [TAG_INT, TAG_BOOL, TAG_BIGINT] {
                    assert_eq!(infer_binary_result_tag(symbol, Some(left), Some(right)), None);
                }
            }
            for other in [TAG_INT, TAG_BOOL, TAG_FLOAT] {
                assert_eq!(infer_binary_result_tag(symbol, Some(TAG_FLOAT), Some(other)), Some(TAG_FLOAT));
                assert_eq!(infer_binary_result_tag(symbol, Some(other), Some(TAG_FLOAT)), Some(TAG_FLOAT));
            }
            assert_eq!(infer_binary_result_tag(symbol, Some(TAG_BIGINT), Some(TAG_FLOAT)), None);
            assert_eq!(infer_binary_result_tag(symbol, Some(TAG_OBJECT), Some(TAG_FLOAT)), None);
        }
        assert_eq!(infer_binary_result_tag("%", Some(TAG_STRING), Some(TAG_INT)), Some(TAG_STRING));
    }

    fn in_module(module: &str, is_package: bool) -> CodeUnit {
        let mut unit = function("<module>", Vec::new());
        unit.module = module.to_owned();
        unit.is_package = is_package;
        unit
    }

    #[test]
    fn relative_imports_resolve_against_the_importing_package() {
        // A package's own `__init__` *is* the package, so one dot stays put;
        // a submodule's one dot means its parent. Getting these the same way
        // round would send `from .api import X` to the wrong module.
        let package = in_module("platformdirs", true);
        assert_eq!(resolve_import_name(&package, 1, "api"), "platformdirs.api");

        let submodule = in_module("platformdirs.unix", false);
        assert_eq!(
            resolve_import_name(&submodule, 1, "api"),
            "platformdirs.api"
        );

        // Two dots climb one further, from either starting point.
        let nested_package = in_module("shapes.plane", true);
        assert_eq!(resolve_import_name(&nested_package, 2, "base"), "shapes.base");
        let nested_module = in_module("shapes.plane.square", false);
        assert_eq!(
            resolve_import_name(&nested_module, 2, "base"),
            "shapes.base"
        );
    }

    #[test]
    fn bare_relative_import_names_the_package_itself() {
        // `from . import sub` carries an empty name, so the result is the
        // package, and the member that follows is the submodule.
        let package = in_module("shapes", true);
        assert_eq!(resolve_import_name(&package, 1, ""), "shapes");
    }

    #[test]
    fn absolute_imports_are_left_alone() {
        let submodule = in_module("shapes.plane", false);
        assert_eq!(
            resolve_import_name(&submodule, 0, "os.path"),
            "os.path"
        );
    }

    /// The class-body shape for `@d1 @d2 def m(...)`, optionally annotated.
    fn decorated(names: &[&str], annotated: bool) -> Vec<PyInstruction> {
        let mut instructions: Vec<PyInstruction> = names
            .iter()
            .map(|name| instruction("LOAD_NAME").val(json!(name)))
            .collect();
        if annotated {
            instructions.push(instruction("LOAD_CONST").val(json!(["return", "str"])));
        }
        instructions.push(instruction("LOAD_CONST").val(json!("<code object m at 0x1>")));
        instructions.push(instruction("MAKE_FUNCTION").count(if annotated { 4 } else { 0 }));
        for _ in names {
            instructions.push(instruction("CALL").count(0));
        }
        instructions.push(instruction("STORE_NAME").val(json!("m")));
        instructions
    }

    fn decorators_of(names: &[&str], annotated: bool) -> Option<Vec<String>> {
        let unit = function("C", decorated(names, annotated));
        let significant: Vec<&PyInstruction> = unit.instructions.iter().collect();
        let store_index = significant.len() - 1;
        decorators_before(&significant, store_index)
    }

    #[test]
    fn decorators_are_read_through_an_annotations_constant() {
        // An annotated definition pushes an extra LOAD_CONST before the code
        // object, which a fixed offset back from the store walked straight
        // past -- reporting an ordinary `@property` as unsupported.
        assert_eq!(
            decorators_of(&["property"], false).as_deref(),
            Some(["property".to_owned()].as_slice())
        );
        assert_eq!(
            decorators_of(&["property"], true).as_deref(),
            Some(["property".to_owned()].as_slice())
        );
    }

    #[test]
    fn stacked_decorators_are_reported_outermost_first() {
        assert_eq!(
            decorators_of(&["property", "abstractmethod"], true),
            Some(vec!["property".to_owned(), "abstractmethod".to_owned()])
        );
    }

    #[test]
    fn an_undecorated_definition_has_no_decorators() {
        let unit = function(
            "C",
            vec![
                instruction("LOAD_CONST").val(json!("<code object m at 0x1>")),
                instruction("MAKE_FUNCTION").count(0),
                instruction("STORE_NAME").val(json!("m")),
            ],
        );
        let significant: Vec<&PyInstruction> = unit.instructions.iter().collect();
        assert_eq!(decorators_before(&significant, 2), None);
    }

    #[test]
    fn a_parameterised_decorator_is_not_matched() {
        // `@lru_cache(maxsize=1)` calls the decorator *before* MAKE_FUNCTION,
        // so the walk back lands on that call and refuses, which is what keeps
        // it in `unsupported` rather than being read as a bare decorator.
        let unit = function(
            "C",
            vec![
                instruction("LOAD_NAME").val(json!("lru_cache")),
                instruction("LOAD_CONST").val(json!(1)),
                instruction("CALL").count(1),
                instruction("LOAD_CONST").val(json!("<code object m at 0x1>")),
                instruction("MAKE_FUNCTION").count(0),
                instruction("CALL").count(0),
                instruction("STORE_NAME").val(json!("m")),
            ],
        );
        let significant: Vec<&PyInstruction> = unit.instructions.iter().collect();
        assert_eq!(decorators_before(&significant, 6), None);
    }

    #[test]
    fn import_level_comes_from_the_constant_two_back() {
        // `LOAD_CONST level`, `LOAD_CONST fromlist`, `IMPORT_NAME`.
        let instructions = vec![
            instruction("LOAD_CONST").val(json!(1)),
            instruction("LOAD_CONST").val(json!(["Base"])),
            instruction("IMPORT_NAME").val(json!("api")),
        ];
        let unit = function("<module>", instructions);
        let significant: Vec<&PyInstruction> = unit.instructions.iter().collect();
        assert_eq!(import_level(&significant, 2), 1);
        // An absolute import pushes 0, and anything unrecognised means 0 too.
        assert_eq!(import_level(&significant, 0), 0);
    }

    #[test]
    fn dotted_import_aliases_walk_from_the_root_package() {
        let mut unit = function("<module>", vec![
            instruction("LOAD_CONST").val(json!(0)),
            instruction("LOAD_CONST").val(json!(null)),
            instruction("IMPORT_NAME").val(json!("models.nested.middle")),
            instruction("IMPORT_FROM").val(json!("nested")),
            instruction("SWAP").count(2),
            instruction("POP_TOP"),
            instruction("IMPORT_FROM").val(json!("middle")),
            instruction("STORE_NAME").val(json!("models")),
            instruction("POP_TOP"),
            instruction("LOAD_CONST").val(json!(0)),
            instruction("LOAD_CONST").val(json!(["middle"])),
            instruction("IMPORT_NAME").val(json!("models.nested.middle")),
            instruction("IMPORT_FROM").val(json!("middle")),
            instruction("STORE_NAME").val(json!("member")),
        ]);
        for (offset, instruction) in unit.instructions.iter_mut().enumerate() {
            instruction.offset = offset;
        }
        let module = unit.module.clone();
        let unit_name = unit.name.clone();
        let units = vec![unit];
        let (aliases, modules) = collect_import_aliases(&units, &HashSet::new());
        assert_eq!(modules.get(&qualify(&module, "models")).map(String::as_str),
                   Some("models.nested.middle"));
        assert_eq!(aliases.get(&qualify(&module, "member")).map(String::as_str),
                   Some("models.nested.middle:middle"));
        let members = collect_import_from_symbols(&units);
        assert_eq!(members.get(&(unit_name.clone(), 3)).map(String::as_str),
                   Some("models:nested"));
        assert_eq!(members.get(&(unit_name.clone(), 6)).map(String::as_str),
                   Some("models.nested:middle"));
        assert_eq!(members.get(&(unit_name, 12)).map(String::as_str),
                   Some("models.nested.middle:middle"));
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
        // Two integer literals, so the tag they collapse to is TAG_INT. It was
        // TAG_FLOAT while both kinds of number shared a tag.
        assert_eq!(return_tag(&unit), Some(TAG_INT));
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
        assert_eq!(return_tag(&unit), Some(TAG_FLOAT));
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
        // `g` returns an integer literal and `f` returns `g()`, so TAG_INT is
        // what propagates.
        assert_eq!(tags.get("f"), Some(&Some(TAG_INT)));
        assert_eq!(tags.get("g"), Some(&Some(TAG_INT)));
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
            infer_binary_result_tag("+", Some(TAG_FLOAT), Some(TAG_FLOAT)),
            Some(TAG_FLOAT)
        );
    }

    #[test]
    fn percent_formats_only_when_the_left_side_is_a_string() {
        assert_eq!(
            infer_binary_result_tag("%", Some(TAG_STRING), Some(TAG_FLOAT)),
            Some(TAG_STRING)
        );
        // A number on the left is arithmetic rather than formatting -- and with
        // a string on the right it is not arithmetic either, so nothing settles.
        assert_eq!(
            infer_binary_result_tag("%", Some(TAG_FLOAT), Some(TAG_STRING)),
            None
        );
    }

    #[test]
    fn division_joins_paths_and_only_divides_known_numbers() {
        // `Path(a) / b` is a join, not a division. Reporting TAG_FLOAT here
        // made callers render the path's string id as a float.
        assert_eq!(
            infer_binary_result_tag("/", Some(TAG_PATH), Some(TAG_STRING)),
            Some(TAG_PATH)
        );
        assert_eq!(
            infer_binary_result_tag("/", Some(TAG_FLOAT), Some(TAG_FLOAT)),
            Some(TAG_FLOAT)
        );
        assert_eq!(infer_binary_result_tag("/", None, Some(TAG_FLOAT)), None);
    }
}
