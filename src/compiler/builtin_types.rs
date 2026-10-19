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
    for name in string_classes {
        let info = classes.get_mut(&name).unwrap();
        if info.bases.len() != 1 || !info.methods.is_empty() || !info.properties.is_empty()
            || info.class_consts.keys().any(|name| name != "__qualname__") || !info.class_globals.is_empty() || !info.unsupported.is_empty()
        {
            return Err(format!("class '{name}': native str subclasses currently require a single base and no custom members"));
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
                !matches!(tag, TAG_STRING | TAG_INT | TAG_FLOAT | TAG_BOOL | TAG_ARRAY)
            }) {
                emit_trap(
                    state,
                    "pyib: unsupported numeric operand type or conversion hook",
                )?;
                return Ok(None);
            }
            let want_int = ty == BuiltinType::Int;
            let value = emit_numeric_conversion(state, unit, instruction, arg, want_int)?;
            RuntimeValue::new(
                value,
                tag_const(state, if want_int { TAG_INT } else { TAG_FLOAT }),
            )
        }
        BuiltinType::Bool => {
            let truth = emit_truthy(state, unit, arg)?;
            let value = state.builder
                .build_unsigned_int_to_float(truth, state.f64_type, "builtin_bool")
                .map_err(builder_error)?;
            RuntimeValue::new(value, tag_const(state, TAG_BOOL))
        }
    };
    Ok(Some(result))
}

pub(crate) fn builtin_type_attribute(name: &str) -> Option<u64> {
    match name {
        "__name__" => Some(0),
        "__qualname__" => Some(1),
        "__module__" => Some(2),
        _ => None,
    }
}

pub(crate) fn native_class_attribute(state: &CompilerState<'_>, tag: crate::ir::tags::Tag, name: &str) -> bool {
    use crate::ir::tags::Tag;
    name == "__class__" && matches!(tag, Tag::Str | Tag::Int | Tag::Float | Tag::Bool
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
    fn string_marker_base_is_supported_but_other_scalar_bases_are_refused() {
        for base in ["str", "int", "float", "bool"] {
            let unit = function("__main__:<module>", declaration("Derived", vec![i("LOAD_NAME").val(json!(base))]));
            let mut classes = collect_classes(std::slice::from_ref(&unit));
            let result = check_builtin_subclassing(&[unit], &mut classes);
            if base == "str" {
                result.unwrap();
                assert!(classes["__main__:Derived"].native_str);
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
