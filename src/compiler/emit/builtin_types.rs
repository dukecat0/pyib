use super::*;
use crate::ir::builtin_types::BuiltinType;

/// Check only directly named bases. The legacy class collector also records
/// loads inside subscripts, so its `bases` can include `str` from IO[str] or
/// `float` from PromptBase[float]. Those are type arguments, not builtin bases.
pub(crate) fn check_builtin_subclassing(
    units: &[CodeUnit],
    classes: &mut HashMap<String, ClassInfo>,
) -> Result<(), String> {
    for (name, info) in classes.iter() {
        if info.bases.iter().any(|base| base == "typing:NamedTuple" && !classes.contains_key(base)) {
            return Err(format!("class '{name}': unproven or runtime NamedTuple bases are not supported"));
        }
        if info.bases.iter().any(|base| classes.get(base).is_some_and(|b| b.native_tuple_fields.is_some())) {
            return Err(format!("class '{name}': native NamedTuple subclasses are not supported"));
        }
    }
    let mut string_classes = HashSet::new();
    let mut dict_classes: HashSet<String> = HashSet::new();
    let mut list_classes: HashSet<String> = HashSet::new();
    let mut tuple_classes: HashSet<String> = HashSet::new();
    // `class ModelOutput(OrderedDict)`: dict-backed, with the base dict an
    // OrderedDict row (kind, repr), when the name is collections'.
    let mut ordered_classes: HashSet<String> = HashSet::new();
    // `class Vocab(Counter)` / `class Groups(defaultdict)`: dict-backed too,
    // with the base row a Counter or a defaultdict (kind 3 / 2).
    let mut kinded_classes: HashMap<String, u8> = HashMap::new();
    let scalar_rebindings: HashSet<_> = units.iter().filter(|unit| unit.is_module_body)
        .flat_map(|unit| unit.instructions.iter().filter_map(|i| {
            if !matches!(i.opname.as_str(), "STORE_NAME" | "STORE_GLOBAL") { return None; }
            let name = extract_name(i)?;
            BuiltinType::from_name(&name).map(|_| qualify(&unit.module, &name))
        })).collect();
    // A scalar type aliased before a class header is still a builtin base,
    // not an unresolved user object. Refuse this unsupported spelling rather
    // than constructing an object without the builtin's underlying data.
    let mut scalar_aliases = HashSet::new();
    loop {
        let previous = scalar_aliases.len();
        for unit in units {
            let code: Vec<_> = unit.instructions.iter()
                .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG")).collect();
            for pair in code.windows(2) {
                if !matches!(pair[0].opname.as_str(), "LOAD_NAME" | "LOAD_GLOBAL")
                    || !matches!(pair[1].opname.as_str(), "STORE_NAME" | "STORE_GLOBAL") { continue; }
                let (Some(source), Some(target)) = (extract_name(pair[0]), extract_name(pair[1])) else { continue; };
                if (BuiltinType::from_name(&source).is_some()
                    && !classes.contains_key(&qualify(&unit.module, &source)))
                    || scalar_aliases.contains(&qualify(&unit.module, &source))
                {
                    scalar_aliases.insert(qualify(&unit.module, &target));
                }
            }
        }
        if scalar_aliases.len() == previous { break; }
    }
    for unit in units {
        let instructions: Vec<_> = unit.instructions.iter()
            .filter(|i| !matches!(i.opname.as_str(), "CACHE" | "NOP" | "EXTENDED_ARG"))
            .collect();
        for (index, instruction) in instructions.iter().enumerate() {
            if instruction.opname != "LOAD_BUILD_CLASS" {
                continue;
            }
            let tail: Vec<_> = instructions.iter().skip(index + 1)
                .take_while(|i| !i.opname.starts_with("CALL")).copied().collect();
            let Some((name_index, name)) = tail.iter().enumerate().find_map(|(index, i)| {
                (i.opname == "LOAD_CONST").then(|| i.argval.as_str()).flatten()
                    .filter(|name| !name.starts_with("<code object "))
                    .map(|name| (index, qualify(&unit.module, name)))
            }) else { continue; };
            let Some(info) = classes.get(&name) else { continue; };
            if info.enum_kind.is_some() {
                continue;
            }
            let mut bases = Vec::new();
            let mut index = name_index + 1;
            let mut simple = true;
            while index < tail.len() {
                let instruction = tail[index];
                if instruction.opname == "PRECALL" {
                    index += 1;
                    continue;
                }
                if !matches!(instruction.opname.as_str(), "LOAD_NAME" | "LOAD_GLOBAL") {
                    simple = false;
                    break;
                }
                let Some(mut base) = extract_name(instruction) else { simple = false; break; };
                index += 1;
                while index < tail.len() && tail[index].opname == "LOAD_ATTR" {
                    let Some(attribute) = extract_name(tail[index]) else { simple = false; break; };
                    base.push('.');
                    base.push_str(&attribute);
                    index += 1;
                }
                bases.push(base);
            }
            if simple {
                let base_count = bases.len();
                if base_count == 1 && bases[0] == "dict" && !classes.contains_key(&qualify(&unit.module, "dict")) {
                    dict_classes.insert(name.clone());
                }
                let imports_ordered = unit.instructions.iter().any(|i| i.opname == "IMPORT_FROM"
                    && extract_name(i).as_deref() == Some("OrderedDict"));
                for (member, kind) in [("Counter", 3u8), ("defaultdict", 2u8)] {
                    let imported = unit.instructions.iter().any(|i| i.opname == "IMPORT_FROM"
                        && extract_name(i).as_deref() == Some(member));
                    if base_count == 1
                        && (bases[0] == format!("collections.{member}") || (bases[0] == member && imported))
                        && !classes.contains_key(&qualify(&unit.module, member))
                    {
                        dict_classes.insert(name.clone());
                        kinded_classes.insert(name.clone(), kind);
                    }
                }
                if base_count == 1
                    && (bases[0] == "collections.OrderedDict" || (bases[0] == "OrderedDict" && imports_ordered))
                    && !classes.contains_key(&qualify(&unit.module, "OrderedDict"))
                {
                    dict_classes.insert(name.clone());
                    ordered_classes.insert(name.clone());
                }
                if base_count == 1 && bases[0] == "list" && !classes.contains_key(&qualify(&unit.module, "list")) {
                    list_classes.insert(name.clone());
                }
                if base_count == 1 && bases[0] == "tuple" && !classes.contains_key(&qualify(&unit.module, "tuple")) {
                    tuple_classes.insert(name.clone());
                }
                for (index, base) in bases.into_iter().enumerate() {
                    if scalar_aliases.contains(&qualify(&unit.module, &base))
                        && !classes.contains_key(&qualify(&unit.module, &base))
                        && !info.bases.get(index).is_some_and(|resolved| classes.contains_key(resolved))
                    {
                        return Err(format!("class '{name}': aliased native built-in base '{base}' is not supported"));
                    }
                    if BuiltinType::from_name(&base).is_some()
                        && !classes.contains_key(&qualify(&unit.module, &base))
                        && !info.bases.get(index).is_some_and(|resolved| classes.contains_key(resolved))
                    {
                        let rebound = scalar_rebindings.contains(&qualify(&unit.module, &base))
                            || instructions.iter().any(|i| matches!(i.opname.as_str(), "STORE_NAME" | "STORE_FAST" | "STORE_GLOBAL")
                                && extract_name(i).as_deref() == Some(base.as_str()));
                        if rebound {
                            return Err(format!("class '{name}': rebound native built-in base '{base}' is not supported"));
                        }
                        if base == "str" && base_count == 1 {
                            string_classes.insert(name.clone());
                            continue;
                        }
                        if base == "tuple" && base_count == 1 {
                            tuple_classes.insert(name.clone());
                            continue;
                        }
                        return Err(format!("class '{name}': inheritance from native built-in type '{base}' is not supported"));
                    }
                }
            }
        }
    }
    // Inherited marker classes keep their own identity. Never silently treat
    // a mixin, conversion hook, or descriptor as an empty string subclass.
    loop {
        let inherited: Vec<_> = classes.iter().filter(|(name, info)| {
            !string_classes.contains(*name) && info.bases.iter().any(|base| string_classes.contains(base))
        }).map(|(name, _)| name.clone()).collect();
        if inherited.is_empty() { break; }
        string_classes.extend(inherited);
    }
    // A dict subclass's subclasses are dict-backed too.
    loop {
        let inherited: Vec<_> = classes.iter().filter(|(name, info)| {
            !dict_classes.contains(*name) && info.bases.iter().any(|base| dict_classes.contains(base))
        }).map(|(name, _)| name.clone()).collect();
        if inherited.is_empty() { break; }
        dict_classes.extend(inherited);
    }
    for name in &dict_classes {
        if let Some(info) = classes.get_mut(name) {
            info.dict_base = true;
        }
    }
    loop {
        let inherited: Vec<_> = classes.iter().filter(|(name, info)| {
            !ordered_classes.contains(*name) && info.bases.iter().any(|base| ordered_classes.contains(base))
        }).map(|(name, _)| name.clone()).collect();
        if inherited.is_empty() { break; }
        ordered_classes.extend(inherited);
    }
    for name in &ordered_classes {
        if let Some(info) = classes.get_mut(name) {
            info.ordered_base = true;
            info.dict_kind = 1;
        }
    }
    loop {
        let inherited: Vec<(String, u8)> = classes.iter().filter(|(name, _)| !kinded_classes.contains_key(*name))
            .filter_map(|(name, info)| info.bases.iter().find_map(|base| kinded_classes.get(base))
                .map(|kind| (name.clone(), *kind)))
            .collect();
        if inherited.is_empty() { break; }
        kinded_classes.extend(inherited);
    }
    for (name, kind) in &kinded_classes {
        if let Some(info) = classes.get_mut(name) {
            info.dict_kind = *kind;
        }
    }
    loop {
        let inherited: Vec<_> = classes.iter().filter(|(name, info)| {
            !list_classes.contains(*name) && info.bases.iter().any(|base| list_classes.contains(base))
        }).map(|(name, _)| name.clone()).collect();
        if inherited.is_empty() { break; }
        list_classes.extend(inherited);
    }
    for name in &list_classes {
        if let Some(info) = classes.get_mut(name) {
            info.list_base = true;
        }
    }
    loop {
        let inherited: Vec<_> = classes.iter().filter(|(name, info)| {
            !tuple_classes.contains(*name) && info.bases.iter().any(|base| tuple_classes.contains(base))
        }).map(|(name, _)| name.clone()).collect();
        if inherited.is_empty() { break; }
        tuple_classes.extend(inherited);
    }
    for name in &tuple_classes {
        if let Some(info) = classes.get_mut(name) {
            info.tuple_base = true;
        }
    }
    for name in string_classes {
        let info = classes.get_mut(&name).unwrap();
        if info.bases.len() != 1 {
            return Err(format!("class '{name}': native str subclasses currently require a single base"));
        }
        info.native_str = true;
    }
    Ok(())
}

/// Constructor arms use the same conversions as direct builtin calls. A bad
/// arm must not reject the whole dispatch: its runtime class may be another
/// constructor entirely (for example str([1, 2]) must not require int(list)).
pub(crate) fn emit_builtin_type_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    ty: BuiltinType,
    args: &[StackValueInfo<'ctx>],
    keywords: Option<&[String]>,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    if ty == BuiltinType::Object {
        if !args.is_empty() || keywords.is_some_and(|names| !names.is_empty()) {
            emit_trap(state, "pyib: object() takes no arguments")?;
            return Ok(None);
        }
        let id = state
            .builder
            .build_call(
                state.rt.get("pyib_object_new"),
                &[
                    state.i32_type.const_int(BuiltinType::Object.index(), false).into(),
                    state.i32_type.const_zero().into(),
                ],
                "object_type_call",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_object_new returned void".to_owned())?
            .into_float_value();
        return Ok(Some(RuntimeValue::new(id, tag_const(state, TAG_OBJECT))));
    }
    if matches!(ty, BuiltinType::List | BuiltinType::Set | BuiltinType::Dict | BuiltinType::Bytearray
        | BuiltinType::Memoryview | BuiltinType::DefaultDict | BuiltinType::Counter
        | BuiltinType::OrderedDict)
    {
        return emit_container_type_call(state, unit, instruction, ty, args, keywords);
    }
    if !BuiltinType::ALL.contains(&ty) {
        emit_trap(
            state,
            &format!("pyib: calling the '{}' type through a value is not supported", ty.name()),
        )?;
        return Ok(None);
    }
    if args.len() > 1 || keywords.is_some() {
        emit_trap(
            state,
            "pyib: native built-in type values currently support zero or one positional argument",
        )?;
        return Ok(None);
    }
    let Some(arg) = args.first().copied() else {
        let tag = match ty {
            BuiltinType::Str => {
                return Ok(Some(RuntimeValue::new(
                    state.f64_type.const_float(string_id(state, "")? as f64),
                    tag_const(state, TAG_STRING),
                )));
            }
            BuiltinType::Int => TAG_INT,
            BuiltinType::Float => TAG_FLOAT,
            BuiltinType::Bool => TAG_BOOL,
            BuiltinType::Tuple => {
                return emit_build_sequence_value(state, unit, &[], TAG_TUPLE).map(Some);
            }
            _ => unreachable!("only the constructible types reach here"),
        };
        return Ok(Some(RuntimeValue::new(
            state.f64_type.const_zero(),
            tag_const(state, tag),
        )));
    };
    let result = match ty {
        BuiltinType::Str => {
            let value = state.builder.build_call(
                state.rt.get("pyib_builtin_str"),
                &[arg.runtime.payload().into(), arg.runtime.tag().into()],
                "builtin_str",
            ).map_err(builder_error)?.try_as_basic_value().basic()
                .ok_or_else(|| "pyib_builtin_str returned void".to_owned())?
                .into_float_value();
            RuntimeValue::new(value, tag_const(state, TAG_STRING))
        }
        BuiltinType::Int | BuiltinType::Float => {
            let known = arg.known_tag
                .or_else(|| arg.runtime.tag().get_zero_extended_constant());
            if known.is_some_and(|tag| {
                !matches!(tag, TAG_STRING | TAG_INT | TAG_FLOAT | TAG_BOOL | TAG_ARRAY | TAG_BIGINT)
            }) {
                emit_trap(
                    state,
                    "pyib: unsupported numeric operand type or conversion hook",
                )?;
                return Ok(None);
            }
            let want_int = ty == BuiltinType::Int;
            if known == Some(TAG_BIGINT) {
                if want_int {
                    arg.runtime
                } else {
                    let v = state.builder.build_call(
                        state.rt.get("pyib_bigint_to_double"),
                        &[arg.runtime.payload().into(), arg.runtime.tag().into()],
                        "builtin_float_bigint",
                    ).map_err(builder_error)?.try_as_basic_value().basic()
                        .ok_or_else(|| "pyib_bigint_to_double returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(v, tag_const(state, TAG_FLOAT))
                }
            } else {
                let value = emit_numeric_conversion(state, unit, instruction, arg, want_int)?;
                RuntimeValue::new(
                    value,
                    tag_const(state, if want_int { TAG_INT } else { TAG_FLOAT }),
                )
            }
        }
        BuiltinType::Bool => {
            let truth = emit_truthy(state, unit, arg)?;
            let value = state.builder
                .build_unsigned_int_to_float(truth, state.f64_type, "builtin_bool")
                .map_err(builder_error)?;
            RuntimeValue::new(value, tag_const(state, TAG_BOOL))
        }
        BuiltinType::Tuple => {
            // Ordinary tuples can be returned unchanged; generators require
            // emitted stepping code before their result is canonicalized; and
            // the protocol raises TypeError for what is not iterable.
            let value = emit_dynamic_iterable(state, unit, arg.runtime,
                "pyib_value_tuple_of", Some("pyib_tuple_finish"), None)?;
            RuntimeValue::new(value, tag_const(state, TAG_TUPLE))
        }
        _ => unreachable!("only the constructible types reach here"),
    };
    Ok(Some(result))
}

/// `t(...)` for a container or `collections` type held in a value: a fresh
/// list, set or dict of the iterable's elements (a generator is drained
/// first), or the collections constructor. `None` after the trap for a call
/// shape these do not take.
fn emit_container_type_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    ty: BuiltinType,
    args: &[StackValueInfo<'ctx>],
    keywords: Option<&[String]>,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let call = |state: &mut CompilerState<'ctx>, name: &str, call_args: &[inkwell::values::BasicMetadataValueEnum<'ctx>]|
        -> Result<FloatValue<'ctx>, String> {
        Ok(state.builder.build_call(state.rt.get(name), call_args, "container_type_call")
            .map_err(builder_error)?.try_as_basic_value().basic()
            .ok_or_else(|| format!("{name} returned void"))?.into_float_value())
    };
    let limit = if ty == BuiltinType::DefaultDict { 2 } else { 1 };
    if args.len() > limit || keywords.is_some_and(|names| !names.is_empty()) {
        emit_trap(state, &format!(
            "pyib: calling the '{}' type through a value takes at most {limit} positional argument(s)", ty.name()))?;
        // The block is closed; the caller stores nothing after a trap.
        return Ok(None);
    }
    // The iterable as a fresh list (a source of `None` stays `None`).
    let source_at = if ty == BuiltinType::DefaultDict { 1 } else { 0 };
    let items = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
        match args.get(source_at) {
            Some(arg) => {
                let list = emit_dynamic_iterable(state, unit, arg.runtime, "pyib_value_iter_copy", None, None)?;
                Ok(RuntimeValue::new(list, tag_const(state, TAG_LIST)))
            }
            None => Ok(none_value(state)),
        }
    };
    let value = match ty {
        BuiltinType::List => match args.first() {
            Some(_) => items(state, unit)?,
            None => RuntimeValue::new(call(state, "pyib_list_new", &[])?, tag_const(state, TAG_LIST)),
        },
        BuiltinType::Bytearray => {
            let (payload, tag) = match args.first() {
                Some(arg) => (arg.runtime.payload(), arg.runtime.tag()),
                None => (state.f64_type.const_zero(), tag_const(state, TAG_NONE)),
            };
            let out = emit_attribute_call(state, unit, "pyib_bytes_from", &[payload.into(), tag.into()])?;
            RuntimeValue::new(out, tag_const(state, TAG_BYTEARRAY))
        }
        BuiltinType::Memoryview => {
            let Some(arg) = args.first() else {
                emit_trap(state, "memoryview() requires at least 1 argument")?;
                return Ok(None);
            };
            let out = emit_attribute_call(state, unit, "pyib_mv_new", &[
                arg.runtime.payload().into(), arg.runtime.tag().into(),
            ])?;
            RuntimeValue::new(out, tag_const(state, TAG_MEMORYVIEW))
        }
        BuiltinType::Set => {
            let set = match args.first() {
                Some(_) => {
                    let list = items(state, unit)?;
                    call(state, "pyib_set_from_list", &[list.payload().into()])?
                }
                None => call(state, "pyib_set_new", &[])?,
            };
            RuntimeValue::new(set, tag_const(state, TAG_SET))
        }
        _ => {
            // A mapping passes as itself (a Counter counts a dict's values);
            // anything else is iterated into its pairs or elements.
            let source = match args.get(source_at) {
                Some(arg) if arg.runtime.tag().get_zero_extended_constant() == Some(TAG_DICT) => arg.runtime,
                Some(arg) => {
                    let is_dict = emit_tag_in(state, arg.runtime.tag(), &[TAG_DICT])?;
                    let runtime = arg.runtime;
                    emit_branch_value(state, unit, is_dict, |_, _| Ok(runtime), |state, unit| items(state, unit))?
                }
                None => none_value(state),
            };
            let payload = match ty {
                BuiltinType::Dict => match args.first() {
                    Some(_) => emit_attribute_call(state, unit, "pyib_dict_from", &[
                        source.payload().into(), source.tag().into(),
                    ])?,
                    None => call(state, "pyib_dict_new", &[])?,
                },
                BuiltinType::Counter => emit_attribute_call(state, unit, "pyib_counter_new", &[
                    source.payload().into(), source.tag().into(),
                ])?,
                BuiltinType::OrderedDict => emit_attribute_call(state, unit, "pyib_ordereddict_new", &[
                    source.payload().into(), source.tag().into(),
                ])?,
                _ => {
                    let factory = args.first().map(|arg| arg.runtime).unwrap_or_else(|| none_value(state));
                    emit_attribute_call(state, unit, "pyib_defaultdict_new", &[
                        factory.payload().into(), factory.tag().into(), source.payload().into(), source.tag().into(),
                    ])?
                }
            };
            RuntimeValue::new(payload, tag_const(state, TAG_DICT))
        }
    };
    Ok(Some(value))
}

pub(crate) fn builtin_type_attribute(name: &str) -> Option<u64> {
    match name {
        "__name__" => Some(0),
        "__qualname__" => Some(1),
        "__module__" => Some(2),
        "__doc__" => Some(3),
        _ => None,
    }
}

pub(crate) fn emit_class_meta_attr<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    attribute: u64,
) -> Result<RuntimeValue<'ctx>, String> {
    let out_tag = entry_alloca(state, state.i32_type, "class_meta_tag")?;
    let payload = state
        .builder
        .build_call(
            state.rt.get("pyib_class_meta_attr"),
            &[
                value.payload().into(),
                value.tag().into(),
                state.i32_type.const_int(attribute, false).into(),
                out_tag.into(),
            ],
            "class_meta_attr",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_class_meta_attr returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, out_tag, "class_meta_attr_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

pub(crate) fn emit_callable_meta_attr<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    attribute: u64,
) -> Result<RuntimeValue<'ctx>, String> {
    let out_tag = entry_alloca(state, state.i32_type, "callable_meta_tag")?;
    let payload = state
        .builder
        .build_call(
            state.rt.get("pyib_callable_attr"),
            &[
                value.payload().into(),
                value.tag().into(),
                state.i32_type.const_int(attribute, false).into(),
                out_tag.into(),
            ],
            "callable_meta_attr",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_callable_attr returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, out_tag, "callable_meta_attr_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

/// Class names belong to the class identity, rather than its instance namespace.
/// Constant string rows preserve repeated-read identity and remain GC roots.
pub(crate) fn emit_native_class_name<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let table = match state.module.get_global("pyib_native_class_names") {
        Some(table) => table,
        None => {
            let mut ordered: Vec<_> = state.classes.iter().collect();
            ordered.sort_by_key(|(_, info)| info.index);
            let names = ordered.iter().map(|(name, _)| {
                let simple = name.rsplit([':', '.']).next().unwrap_or(name);
                string_id(state, simple).map(|id| state.f64_type.const_float(id as f64))
            }).collect::<Result<Vec<_>, _>>()?;
            let table = state.module.add_global(state.f64_type.array_type(names.len() as u32), None,
                "pyib_native_class_names");
            table.set_linkage(Linkage::Internal);
            table.set_constant(true);
            table.set_initializer(&state.f64_type.const_array(&names));
            table
        }
    };
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or("missing function for native class name")?;
    let user_bb = state.context.append_basic_block(function, "user_class_name");
    let builtin_bb = state.context.append_basic_block(function, "builtin_class_name");
    let after_bb = state.context.append_basic_block(function, "class_name_ready");
    let id = float_to_i32(state, value.payload(), "class_name_id")?;
    // An exception class (`type(e).__name__`): its payload is a class code,
    // named by the exception table's own name list.
    let exception_bb = state.context.append_basic_block(function, "exception_class_name");
    let native_bb = state.context.append_basic_block(function, "native_class_name_kind");
    let is_exception = state.builder.build_int_compare(inkwell::IntPredicate::EQ, value.tag(),
        tag_const(state, TAG_EXC_CLASS), "class_name_is_exception").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_exception, exception_bb, native_bb).map_err(builder_error)?;
    state.builder.position_at_end(exception_bb);
    let exception_name = state.builder.build_call(state.rt.get("pyib_exc_class_name_value"), &[id.into()],
        "exception_class_name_value").map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("pyib_exc_class_name_value returned void")?.into_float_value();
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(native_bb);
    let user = state.builder.build_int_compare(inkwell::IntPredicate::ULT, id,
        state.i32_type.const_int(state.classes.len() as u64, false), "class_name_is_user")
        .map_err(builder_error)?;
    state.builder.build_conditional_branch(user, user_bb, builtin_bb).map_err(builder_error)?;
    state.builder.position_at_end(user_bb);
    let pointer = unsafe { state.builder.build_in_bounds_gep(state.f64_type,
        table.as_pointer_value(), &[id], "user_class_name_slot").map_err(builder_error)? };
    let name = state.builder.build_load(state.f64_type, pointer, "user_class_name_value")
        .map_err(builder_error)?.into_float_value();
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(builtin_bb);
    let builtin = emit_builtin_type_attribute(state, value, 0)?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    let result = state.builder.build_phi(state.f64_type, "native_class_name").map_err(builder_error)?;
    let builtin_end = builtin_bb;
    result.add_incoming(&[(&name, user_bb), (&builtin.payload(), builtin_end), (&exception_name, exception_bb)]);
    Ok(RuntimeValue::new(result.as_basic_value().into_float_value(), tag_const(state, TAG_STRING)))
}

pub(crate) fn native_class_attribute(state: &CompilerState<'_>, tag: crate::ir::tags::Tag, name: &str) -> bool {
    use crate::ir::tags::Tag;
    name == "__class__" && matches!(tag, Tag::Str | Tag::Int | Tag::BigInt | Tag::Integer | Tag::Float | Tag::Number | Tag::Bool
        | Tag::Object | Tag::Enum | Tag::Tuple | Tag::Top | Tag::Bottom)
        && (matches!(tag, Tag::Str | Tag::Tuple) || !state.classes.values().any(|info| {
            info.methods.contains_key(name) || info.properties.contains_key(name)
                || info.class_consts.contains_key(name) || info.class_globals.contains_key(name) || info.unsupported.contains(name)
        }))
}

pub(crate) fn emit_builtin_type_attribute<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    attribute: u64,
) -> Result<RuntimeValue<'ctx>, String> {
    let text = state.builder
        .build_call(
            state.rt.get("pyib_builtin_type_attr"),
            &[value.payload().into(), state.i32_type.const_int(attribute, false).into()],
            "builtin_type_attr",
        )
        .map_err(builder_error)?
        .try_as_basic_value().basic()
        .ok_or_else(|| "pyib_builtin_type_attr returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(text, tag_const(state, TAG_STRING)))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::compiler::testing::{function, instruction as i};
    use serde_json::json;

    fn declaration(name: &str, bases: Vec<PyInstruction>) -> Vec<PyInstruction> {
        let mut code = vec![i("LOAD_BUILD_CLASS"),
            i("LOAD_CONST").val(json!("<code object Body>")), i("MAKE_FUNCTION"),
            i("LOAD_CONST").val(json!(name))];
        code.extend(bases);
        code.push(i("CALL").count(3));
        code.push(i("STORE_NAME").val(json!(name)));
        code
    }

    #[test]
    fn string_and_tuple_bases_are_supported_but_other_scalar_bases_are_refused() {
        for base in ["str", "int", "float", "bool", "tuple"] {
            let unit = function("__main__:<module>", declaration("Derived", vec![i("LOAD_NAME").val(json!(base))]));
            let mut classes = collect_classes(std::slice::from_ref(&unit));
            let result = check_builtin_subclassing(&[unit], &mut classes);
            if base == "str" {
                result.unwrap();
                assert!(classes["__main__:Derived"].native_str);
            } else if base == "tuple" {
                result.unwrap();
                assert!(classes["__main__:Derived"].tuple_base);
            } else {
                assert!(result.unwrap_err().contains(&format!("built-in type '{base}'")));
            }
        }
    }

    #[test]
    fn generic_scalar_arguments_are_not_bases() {
        for scalar in ["str", "float"] {
            let unit = function("__main__:<module>", declaration("Derived", vec![
                i("LOAD_NAME").val(json!("GenericBase")),
                i("LOAD_NAME").val(json!(scalar)), i("BINARY_SUBSCR"),
            ]));
            let mut classes = collect_classes(std::slice::from_ref(&unit));
            assert!(check_builtin_subclassing(&[unit], &mut classes).is_ok());
            assert!(!classes["__main__:Derived"].native_str);
        }
    }

    #[test]
    fn a_user_class_named_str_shadows_the_builtin_base() {
        let mut code = declaration("str", vec![]);
        code.extend(declaration("Derived", vec![i("LOAD_NAME").val(json!("str"))]));
        let unit = function("__main__:<module>", code);
        let mut classes = collect_classes(std::slice::from_ref(&unit));
        assert!(check_builtin_subclassing(&[unit], &mut classes).is_ok());
        assert!(!classes["__main__:Derived"].native_str);
    }

    #[test]
    fn an_imported_user_class_named_str_is_not_a_builtin_base() {
        let unit = function("__main__:<module>", declaration("Derived", vec![i("LOAD_NAME").val(json!("str"))]));
        let mut classes = collect_classes(std::slice::from_ref(&unit));
        let mut imported = classes["__main__:Derived"].clone();
        imported.index = 1;
        imported.bases.clear();
        classes.insert("models:str".to_owned(), imported);
        classes.get_mut("__main__:Derived").unwrap().bases = vec!["models:str".to_owned()];
        assert!(check_builtin_subclassing(&[unit], &mut classes).is_ok());
        assert!(!classes["__main__:Derived"].native_str);
    }
}
