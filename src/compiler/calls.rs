use super::*;

/// Record a resolved call target, for the stdlib member helpers the IR path
/// still routes through.
pub(crate) fn push_call_target(unit: &mut UnitState<'_>, target: CallTarget) {
    unit.call_targets.push(target);
}



/// Whether `name` could bind a call of `argc` arguments, `kw_names` of them by
/// keyword.
///
/// The same question `bind_call_arguments` answers by trying, asked where
/// trying is not an option: a method call over an unsettled receiver emits an
/// arm per class defining the name, and an arm that cannot bind the call fails
/// the *compile* rather than the branch. `go` is that program -- `EmptySet.add`
/// takes a position and `ZobristHash.add` takes nothing, so one of the two arms
/// at either call site was always unbindable, and the whole program was refused
/// over a branch it would never take.
///
/// Deliberately a mirror of `bind_call_arguments`'s failure modes rather than a
/// count comparison: `*args` absorbs extra positionals, `**kwargs` absorbs
/// unknown keywords, and a keyword that names an already-filled parameter is a
/// duplicate. A name with no parameter list is not bindable at all, which is
/// the conservative answer -- the arm is left out rather than emitted blind.
pub(crate) fn call_binds(
    state: &CompilerState<'_>,
    name: &str,
    argc: usize,
    kw_names: Option<&[String]>,
) -> bool {
    let Some(params) = state.function_params.get(name) else {
        return false;
    };
    let vararg = state.function_varargs.get(name);
    let kwarg = state.function_kwargs.get(name);
    let kw_names = kw_names.unwrap_or(&[]);
    // `*sequence`/`**mapping` (passed last): any parameter may come from
    // them, so only the explicit arguments are checked here; the rest is the
    // run time's.
    let mut star = false;
    let mut kw_names = kw_names;
    let mut argc = argc;
    while kw_names.last().is_some_and(|last| last == "**" || last == "*") {
        star = true;
        kw_names = &kw_names[..kw_names.len() - 1];
        argc -= 1;
    }
    let Some(positional) = argc.checked_sub(kw_names.len()) else {
        return false;
    };
    let positional_limit = state.function_positional_counts.get(name).copied().unwrap_or(params.len());
    let posonly = state.function_posonly_counts.get(name).copied().unwrap_or(0);
    if positional > positional_limit && vararg.is_none() {
        return false;
    }
    let mut filled = vec![false; params.len()];
    for slot in filled.iter_mut().take(positional.min(positional_limit)) {
        *slot = true;
    }
    for keyword in kw_names {
        match params.iter().enumerate().skip(posonly).find(|(_, param)| *param == keyword).map(|(i, _)| i) {
            // Already filled positionally: `f(1, a=2)` on `def f(a)`.
            Some(index) if filled[index] => return false,
            Some(index) => filled[index] = true,
            None if kwarg.is_some() => {}
            None => return false,
        }
    }
    let defaults = state
        .function_defaults
        .get(name)
        .map(Vec::len)
        .or_else(|| state.function_runtime_defaults.get(name).copied())
        .unwrap_or(0);
    let first_defaulted = positional_limit - defaults.min(positional_limit);
    filled
        .iter()
        .enumerate()
        .all(|(index, filled)| *filled || star || (index >= first_defaulted && index < positional_limit)
            || state.function_keyword_defaults.get(name).is_some_and(|names| names.contains(&params[index])))
}

/// `'a'`, `'a' and 'b'`, `'a', 'b', and 'c'`: CPython's `format_missing`.
fn quoted_names(names: &[&str]) -> String {
    let quoted: Vec<String> = names.iter().map(|name| format!("'{name}'")).collect();
    match quoted.len() {
        0 => String::new(),
        1 => quoted[0].clone(),
        2 => format!("{} and {}", quoted[0], quoted[1]),
        n => format!("{}, and {}", quoted[..n - 1].join(", "), quoted[n - 1]),
    }
}

/// The TypeError CPython raises for calling `name` with `positional`
/// positional arguments and keywords `kw_names`, or `None` when they bind.
///
/// The checks run in `initialize_locals`'s order (Python/ceval.c), because
/// the first failure is the message: each keyword in turn (one naming no
/// parameter is "unexpected", unless some keyword names a positional-only
/// parameter; one naming a filled parameter is "multiple values"), then too
/// many positionals, then missing positionals, then missing keyword-only
/// parameters. The function is named by its qualname, as CPython names it,
/// and a method's count includes `self`.
pub(crate) fn call_bind_error(
    state: &CompilerState<'_>,
    name: &str,
    positional: usize,
    kw_names: &[String],
) -> Option<String> {
    let params = state.function_params.get(name)?;
    let qualname = name.rsplit(':').next().unwrap_or(name);
    let vararg = state.function_varargs.contains_key(name);
    let kwarg = state.function_kwargs.contains_key(name);
    let limit = state.function_positional_counts.get(name).copied().unwrap_or(params.len());
    let posonly = state.function_posonly_counts.get(name).copied().unwrap_or(0);
    let mut filled = vec![false; params.len()];
    for slot in filled.iter_mut().take(positional.min(limit)) {
        *slot = true;
    }
    for keyword in kw_names {
        match params.iter().enumerate().skip(posonly).find(|(_, param)| *param == keyword).map(|(i, _)| i) {
            Some(index) if filled[index] => {
                return Some(format!("{qualname}() got multiple values for argument '{keyword}'"));
            }
            Some(index) => filled[index] = true,
            None if kwarg => {}
            None => {
                let positional_only: Vec<&str> = kw_names
                    .iter()
                    .filter(|key| params[..posonly].contains(key))
                    .map(String::as_str)
                    .collect();
                if !positional_only.is_empty() {
                    return Some(format!(
                        "{qualname}() got some positional-only arguments passed as keyword arguments: '{}'",
                        positional_only.join(", ")
                    ));
                }
                return Some(format!("{qualname}() got an unexpected keyword argument '{keyword}'"));
            }
        }
    }
    let defaults = state
        .function_defaults
        .get(name)
        .map(Vec::len)
        .or_else(|| state.function_runtime_defaults.get(name).copied())
        .unwrap_or(0)
        .min(limit);
    if positional > limit && !vararg {
        let (takes, plural) = if defaults > 0 {
            (format!("from {} to {limit}", limit - defaults), true)
        } else {
            (limit.to_string(), limit != 1)
        };
        let keyword_only = filled[limit..].iter().filter(|given| **given).count();
        let given = if keyword_only > 0 {
            format!(
                "{positional} positional argument{} (and {keyword_only} keyword-only argument{})",
                if positional != 1 { "s" } else { "" },
                if keyword_only != 1 { "s" } else { "" }
            )
        } else {
            positional.to_string()
        };
        let verb = if positional == 1 && keyword_only == 0 { "was" } else { "were" };
        return Some(format!(
            "{qualname}() takes {takes} positional argument{} but {given} {verb} given",
            if plural { "s" } else { "" }
        ));
    }
    let missing = |names: Vec<&str>, kind: &str| {
        format!(
            "{qualname}() missing {} required {kind} argument{}: {}",
            names.len(),
            if names.len() == 1 { "" } else { "s" },
            quoted_names(&names)
        )
    };
    let required = limit - defaults;
    let positional_missing: Vec<&str> = (positional.min(required)..required)
        .filter(|index| !filled[*index])
        .map(|index| params[index].as_str())
        .collect();
    if !positional_missing.is_empty() {
        return Some(missing(positional_missing, "positional"));
    }
    let keyword_defaults = state.function_keyword_defaults.get(name);
    let keyword_missing: Vec<&str> = (limit..params.len())
        .filter(|index| !filled[*index] && !keyword_defaults.is_some_and(|names| names.contains(&params[*index])))
        .map(|index| params[index].as_str())
        .collect();
    if !keyword_missing.is_empty() {
        return Some(missing(keyword_missing, "keyword-only"));
    }
    None
}

/// Raise `TypeError(message)` here, unconditionally. What follows is emitted
/// into a block nothing reaches, so the call it replaces stays well formed.
pub(crate) fn emit_call_type_error<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    message: &str,
) -> Result<(), String> {
    let text = emit_text_value(state, message)?;
    let slot = entry_alloca(state, state.f64_type, "call_error_message")?;
    state.builder.build_store(slot, text.payload()).map_err(builder_error)?;
    let code = state.i32_type.const_int((-2i64) as u64, true);
    emit_negative_status_raise(state, unit, instruction, code, slot, "TypeError")
}

/// Resolve a call's arguments into one value per parameter, in declaration
/// order.
///
/// Positional arguments fill left to right; keyword arguments (named by the
/// preceding `KW_NAMES`) fill by name; anything still empty falls back to the
/// function's default, which Python aligns to the *last* parameters. Every
/// failure mode -- too many arguments, an unknown or duplicated keyword, a
/// parameter with neither an argument nor a default -- is an error here rather
/// than a silently wrong call.
pub(crate) fn bind_call_arguments<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
) -> Result<Vec<RuntimeValue<'ctx>>, String> {
    let params = state
        .function_params
        .get(name)
        .cloned()
        .ok_or_else(|| error_at(instruction, format!("function '{name}' has no parameter list")))?;
    let vararg = state.function_varargs.get(name).cloned();
    let kwarg = state.function_kwargs.get(name).cloned();
    let kw_names = kw_names.unwrap_or(&[]);
    // `f(*sequence, **mapping)` whose parts only the run time knows: the
    // lowerer passes them last, under the names "*" and "**" (in that order),
    // and they are bound against this signature at run time below.
    let (kw_names, args, star_mapping) = match kw_names.last() {
        Some(last) if last == "**" => (
            &kw_names[..kw_names.len() - 1],
            &args[..args.len() - 1],
            args.last().map(|arg| arg.runtime),
        ),
        _ => (kw_names, args, None),
    };
    let (kw_names, args, star_tuple) = match kw_names.last() {
        Some(last) if last == "*" => (
            &kw_names[..kw_names.len() - 1],
            &args[..args.len() - 1],
            args.last().map(|arg| arg.runtime),
        ),
        _ => (kw_names, args, None),
    };
    let positional_count = args.len() - kw_names.len();
    let positional_limit = state.function_positional_counts.get(name).copied().unwrap_or(params.len());
    let posonly = state.function_posonly_counts.get(name).copied().unwrap_or(0);

    // Arguments that cannot bind are CPython's TypeError when the call runs,
    // after they are evaluated -- not a compile error. The call itself is
    // still emitted, with None for every parameter, where nothing reaches it.
    if star_tuple.is_none() && star_mapping.is_none() {
        if let Some(message) = call_bind_error(state, name, positional_count, kw_names) {
            emit_call_type_error(state, unit, instruction, &message)?;
            let mut bound: Vec<RuntimeValue<'ctx>> = (0..params.len()).map(|_| none_value(state)).collect();
            if vararg.is_some() {
                bound.push(emit_build_tuple_value(state, unit, &[])?);
            }
            if kwarg.is_some() {
                let dict = state.builder.build_call(state.rt.get("pyib_dict_new"), &[], "kwargs_dict")
                    .map_err(builder_error)?.try_as_basic_value().basic()
                    .ok_or_else(|| "pyib_dict_new returned void".to_owned())?.into_float_value();
                bound.push(RuntimeValue::new(dict, tag_const(state, TAG_DICT)));
            }
            return Ok(bound);
        }
    }

    if positional_count > positional_limit && vararg.is_none() {
        return Err(error_at(
            instruction,
            format!(
                "function '{name}' expects at most {} arguments, got {positional_count} positional",
                positional_limit
            ),
        ));
    }

    let mut slots: Vec<Option<RuntimeValue<'ctx>>> = vec![None; params.len()];
    for (index, arg) in args.iter().take(positional_count.min(positional_limit)).enumerate() {
        slots[index] = Some(arg.runtime);
    }

    let mut extra_kwargs: Vec<(String, RuntimeValue<'ctx>)> = Vec::new();
    for (keyword, arg) in kw_names.iter().zip(args.iter().skip(positional_count)) {
        if let Some(index) = params.iter().enumerate().skip(posonly).find(|(_, param)| *param == keyword).map(|(i, _)| i) {
            if slots[index].is_some() {
                return Err(error_at(
                    instruction,
                    format!("function '{name}' got multiple values for parameter '{keyword}'"),
                ));
            }
            slots[index] = Some(arg.runtime);
        } else if kwarg.is_some() {
            extra_kwargs.push((keyword.clone(), arg.runtime));
        } else {
            return Err(error_at(
                instruction,
                format!("function '{name}' has no parameter named '{keyword}'"),
            ));
        }
    }

    // Positional defaults cover the trailing positional parameters: with `def f(a, b=1, c=2)`, the
    // two defaults belong to `b` and `c`. A function whose defaults are
    // compile-time constants folds them in; one whose defaults were built at
    // the `def` from runtime values (`bodies=SYSTEM`) reads the tuple the
    // definition stored in the function-defaults table.
    let const_defaults = state.function_defaults.get(name).cloned();
    let runtime_defaults = state.function_runtime_defaults.get(name).copied();
    let default_count = match (&const_defaults, runtime_defaults) {
        (Some(values), _) => values.len(),
        (None, Some(count)) => count,
        (None, None) => 0,
    };
    let first_defaulted = positional_limit.saturating_sub(default_count);
    let defaults = ParamDefaults { name, params: &params, positional_limit, first_defaulted, const_defaults: &const_defaults };

    // The run-time sources, parameter by parameter: the `*` tuple's next
    // element, the `**` mapping's key, then the default -- with CPython's
    // TypeErrors for a value supplied twice, a missing argument, too many
    // positionals and keys no parameter takes. What is left over is `*args`
    // and `**kwargs`.
    let mut leftover = None;
    let mut tuple_value = None;
    if star_mapping.is_some() || star_tuple.is_some() {
        let display = emit_text_value(state, name.rsplit(':').next().unwrap_or(name))?;
        let qualified = emit_text_value(state, &name.replacen(':', ".", 1))?;
        let tuple = match star_tuple {
            Some(sequence) => Some(emit_kwargs_call(state, unit, instruction, "pyib_args_tuple",
                &[sequence.payload().into(), sequence.tag().into(), qualified.payload().into()])?),
            None => None,
        };
        let copy = match star_mapping {
            Some(mapping) => Some(emit_kwargs_call(state, unit, instruction, "pyib_kwargs_copy",
                &[mapping.payload().into(), mapping.tag().into(), qualified.payload().into()])?),
            None => None,
        };
        let absent = state.i32_type.const_int(u32::MAX as u64, false);
        for index in 0..params.len() {
            let key = emit_text_value(state, &params[index])?;
            if slots[index].is_some() {
                if let Some(copy) = copy.filter(|_| index >= posonly) {
                    emit_kwargs_take(state, unit, instruction, copy, key, display, 2)?;
                }
                continue;
            }
            let from_tuple = match tuple {
                Some(tuple) if index >= positional_count && index < positional_limit => {
                    let tag_slot = entry_alloca(state, state.i32_type, "arg_tag_slot")?;
                    let offset = state.i32_type.const_int((index - positional_count) as u64, false);
                    let payload = state.builder.build_call(state.rt.get("pyib_args_take"),
                        &[tuple.into(), offset.into(), tag_slot.into()], "arg_taken")
                        .map_err(builder_error)?.try_as_basic_value().basic()
                        .ok_or("pyib_args_take returned void")?.into_float_value();
                    let tag = state.builder.build_load(state.i32_type, tag_slot, "arg_taken_tag")
                        .map_err(builder_error)?.into_int_value();
                    Some(RuntimeValue::new(payload, tag))
                }
                _ => None,
            };
            let from_dict = match copy {
                Some(copy) if index >= posonly => Some(emit_kwargs_take(state, unit, instruction, copy, key, display, 0)?),
                _ => None,
            };
            if from_tuple.is_none() && from_dict.is_none() {
                continue;
            }
            let fallback = emit_parameter_default(state, unit, instruction, &defaults, index)?;
            let kind = if index < positional_limit { 1 } else { 3 };
            emit_kwargs_call(state, unit, instruction, "pyib_bind_check", &[
                from_tuple.map_or(absent, |v| v.tag()).into(),
                from_dict.map_or(absent, |v| v.tag()).into(),
                state.i32_type.const_int(u64::from(fallback.is_some()), false).into(),
                state.i32_type.const_int(kind, false).into(),
                display.payload().into(),
                key.payload().into(),
            ])?;
            // Last source first, so the first present one wins the selects.
            let mut value = fallback.unwrap_or_else(|| none_value(state));
            for source in [from_dict, from_tuple].into_iter().flatten() {
                let missing = state.builder.build_int_compare(inkwell::IntPredicate::EQ, source.tag(), absent, "arg_absent")
                    .map_err(builder_error)?;
                let payload = state.builder.build_select(missing, value.payload(), source.payload(), "arg_value")
                    .map_err(builder_error)?.into_float_value();
                let tag = state.builder.build_select(missing, value.tag(), source.tag(), "arg_tag")
                    .map_err(builder_error)?.into_int_value();
                value = RuntimeValue::new(payload, tag);
            }
            slots[index] = Some(value);
        }
        if let Some(tuple) = tuple {
            let room = positional_limit.saturating_sub(positional_count);
            if vararg.is_none() {
                emit_kwargs_call(state, unit, instruction, "pyib_args_count_check", &[
                    tuple.into(),
                    state.i32_type.const_int(room as u64, false).into(),
                    state.i32_type.const_int(positional_limit as u64, false).into(),
                    state.i32_type.const_int(positional_count as u64, false).into(),
                    display.payload().into(),
                ])?;
            }
            tuple_value = Some((tuple, room));
        }
        if let Some(copy) = copy {
            if kwarg.is_none() {
                emit_kwargs_call(state, unit, instruction, "pyib_kwargs_finish",
                    &[copy.into(), tag_const(state, TAG_DICT).into(), display.payload().into()])?;
            }
            leftover = Some(copy);
        }
    }

    let mut bound = Vec::with_capacity(params.len() + 1);
    for (index, slot) in slots.into_iter().enumerate() {
        match slot {
            Some(value) => bound.push(value),
            None => match emit_parameter_default(state, unit, instruction, &defaults, index)? {
                Some(value) => bound.push(value),
                // A call bound at run time (`f(*xs)`, `f(**kw)`) that still
                // leaves a parameter without a value -- a keyword-only one
                // with no `**` mapping to name it -- is CPython's TypeError
                // when the call runs, after the count checks above.
                None if star_mapping.is_some() || star_tuple.is_some() => {
                    let display = emit_text_value(state, name.rsplit(':').next().unwrap_or(name))?;
                    let key = emit_text_value(state, &params[index])?;
                    let absent = state.i32_type.const_int(u32::MAX as u64, false);
                    let kind = if index < positional_limit { 1 } else { 3 };
                    emit_kwargs_call(state, unit, instruction, "pyib_bind_check", &[
                        absent.into(),
                        absent.into(),
                        state.i32_type.const_zero().into(),
                        state.i32_type.const_int(kind, false).into(),
                        display.payload().into(),
                        key.payload().into(),
                    ])?;
                    bound.push(none_value(state));
                }
                None => {
                    return Err(error_at(
                        instruction,
                        format!(
                            "function '{name}' is missing a value for parameter '{}'",
                            params[index]
                        ),
                    ));
                }
            },
        }
    }

    // `*args`: whatever positional arguments the named parameters did not take,
    // as a tuple. It is always passed, empty when there is nothing left over,
    // so the signature does not depend on the call site.
    if vararg.is_some() {
        let extra = args
            .iter()
            .take(positional_count)
            .skip(positional_limit.min(positional_count))
            .map(|arg| arg.runtime)
            .collect::<Vec<_>>();
        match tuple_value {
            // The `*` tuple's elements past the named parameters.
            Some((tuple, room)) if extra.is_empty() => {
                let rest = state.builder.build_call(state.rt.get("pyib_args_rest"),
                    &[tuple.into(), state.i32_type.const_int(room as u64, false).into()], "args_rest")
                    .map_err(builder_error)?.try_as_basic_value().basic()
                    .ok_or("pyib_args_rest returned void")?.into_float_value();
                bound.push(RuntimeValue::new(rest, tag_const(state, TAG_TUPLE)));
            }
            Some(_) => {
                return Err(error_at(instruction, format!(
                    "function '{name}': extra positional arguments before a *sequence are not supported")));
            }
            None => bound.push(emit_build_tuple_value(state, unit, &extra)?),
        }
    }
    if kwarg.is_some() {
        let dict_payload = match leftover {
            Some(copy) => copy,
            None => state
                .builder
                .build_call(state.rt.get("pyib_dict_new"), &[], "kwargs_dict")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_dict_new returned void".to_owned())?
                .into_float_value(),
        };
        let dict = RuntimeValue::new(dict_payload, tag_const(state, TAG_DICT));
        for (k, v) in extra_kwargs {
            let key_id = string_id(state, &k)? as f64;
            let key = RuntimeValue::new(
                state.f64_type.const_float(key_id),
                tag_const(state, TAG_STRING),
            );
            state
                .builder
                .build_call(
                    state.rt.get("pyib_dict_store"),
                    &[
                        dict.payload().into(),
                        key.payload().into(),
                        key.tag().into(),
                        v.payload().into(),
                        v.tag().into(),
                    ],
                    "",
                )
                .map_err(builder_error)?;
        }
        bound.push(dict);
    }
    Ok(bound)
}

/// A str built at run time from `text`, for a name the string table was not
/// collected with (a callee's display name, a parameter name).
fn emit_text_value<'ctx>(state: &mut CompilerState<'ctx>, text: &str) -> Result<RuntimeValue<'ctx>, String> {
    let global = state.builder.build_global_string_ptr(text, "kwargs_text").map_err(builder_error)?;
    let payload = state
        .builder
        .build_call(
            state.rt.get("pyib_str_new"),
            &[global.as_pointer_value().into(), state.i32_type.const_int(text.len() as u64, false).into()],
            "kwargs_text_value",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or("pyib_str_new returned void")?
        .into_float_value();
    Ok(RuntimeValue::new(payload, tag_const(state, TAG_STRING)))
}

/// What `bind_call_arguments` needs to find a parameter's default.
struct ParamDefaults<'a> {
    name: &'a str,
    params: &'a [String],
    positional_limit: usize,
    first_defaulted: usize,
    const_defaults: &'a Option<Vec<serde_json::Value>>,
}

/// The default of parameter `index`, or `None` when it has none.
fn emit_parameter_default<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    defaults: &ParamDefaults<'_>,
    index: usize,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let ParamDefaults { name, params, positional_limit, first_defaulted, const_defaults } = *defaults;
    if let Some(global) = state.function_method_defaults.get(name).and_then(|d| d.get(&params[index])).cloned() {
        let (payload, tag) = state.module_globals.get(&global).copied()
            .ok_or_else(|| error_at(instruction, format!("method default '{global}' has no native storage")))?;
        let payload = state.builder.build_load(state.f64_type, payload, "method_default").map_err(builder_error)?.into_float_value();
        let tag = state.builder.build_load(state.i32_type, tag, "method_default_tag").map_err(builder_error)?.into_int_value();
        return Ok(Some(RuntimeValue::new(payload, tag)));
    }
    if index >= first_defaulted && index < positional_limit {
        return Ok(Some(match const_defaults {
            // A tuple default keeps its identity when the `def` stored the
            // tuple in the defaults table, as CPython's function object
            // keeps it; a method's class body stores none, so it gets an
            // equal tuple built here.
            Some(values) if values[index - first_defaulted].is_array()
                && state.function_runtime_defaults.contains_key(name) =>
            {
                emit_runtime_default(state, unit, instruction, name, index - first_defaulted)?
            }
            Some(values) => const_default_value(state, unit, instruction, &values[index - first_defaulted])?,
            None => emit_runtime_default(state, unit, instruction, name, index - first_defaulted)?,
        }));
    }
    if index >= positional_limit
        && state.function_keyword_defaults.get(name).is_some_and(|names| names.contains(&params[index]))
    {
        let dictionary = emit_default_component(state, unit, instruction, name, 1, TAG_DICT)?;
        let key = runtime_string_value(state, string_id(state, &params[index])?)?;
        return Ok(Some(emit_plain_dict_load_key(state, unit, dictionary, key, Some(instruction))?));
    }
    Ok(None)
}

/// A constant default as a run-time value. A tuple (`children=()`) with no
/// defaults-table entry is built element by element, as a `LOAD_CONST` of a
/// tuple is everywhere else, so each call that omits the argument gets an
/// equal, immutable tuple rather than the same one.
fn const_default_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    value: &serde_json::Value,
) -> Result<RuntimeValue<'ctx>, String> {
    match value.as_array() {
        Some(items) => {
            let mut elements = Vec::with_capacity(items.len());
            for item in items {
                elements.push(const_default_value(state, unit, instruction, item)?);
            }
            crate::compiler::lists::emit_build_sequence_value(state, unit, &elements, TAG_TUPLE)
        }
        None => const_json_runtime_value(state, instruction, value),
    }
}

/// `name(args..., &status, &message)` for the `**mapping` helpers.
fn emit_kwargs_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: &[inkwell::values::BasicMetadataValueEnum<'ctx>],
) -> Result<FloatValue<'ctx>, String> {
    let status = entry_alloca(state, state.i32_type, "kwargs_status")?;
    let message = entry_alloca(state, state.f64_type, "kwargs_message")?;
    let mut call_args = args.to_vec();
    call_args.extend([inkwell::values::BasicMetadataValueEnum::from(status), message.into()]);
    let result = state.builder.build_call(state.rt.get(name), &call_args, "kwargs")
        .map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or_else(|| format!("{name} returned void"))?.into_float_value();
    let code = state.builder.build_load(state.i32_type, status, "kwargs_status_value")
        .map_err(builder_error)?.into_int_value();
    emit_negative_status_raise(state, unit, instruction, code, message, "TypeError")?;
    Ok(result)
}

/// Take `key` out of the working copy: `mode` 0 may be absent (tag -1), 1 is
/// required, 2 must be absent (the parameter is already bound).
fn emit_kwargs_take<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    copy: FloatValue<'ctx>,
    key: RuntimeValue<'ctx>,
    display: RuntimeValue<'ctx>,
    mode: u64,
) -> Result<RuntimeValue<'ctx>, String> {
    let tag_slot = entry_alloca(state, state.i32_type, "kwarg_tag_slot")?;
    let payload = emit_kwargs_call(state, unit, instruction, "pyib_kwargs_take", &[
        copy.into(), key.payload().into(), display.payload().into(),
        state.i32_type.const_int(mode, false).into(), tag_slot.into(),
    ])?;
    let tag = state.builder.build_load(state.i32_type, tag_slot, "kwarg_taken_tag")
        .map_err(builder_error)?.into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

/// The `offset`-th default of `name`, read out of the function-defaults table
/// the definition site filled. The table is a collector root, so the tuple --
/// and everything it names -- is exactly the value CPython's function object
/// would have kept.
fn emit_runtime_default<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    offset: usize,
) -> Result<RuntimeValue<'ctx>, String> {
    let tuple = emit_default_component(state, unit, instruction, name, 0, TAG_TUPLE)?;
    emit_list_load_index(state, unit, tuple, state.i32_type.const_int(offset as u64, false))
}

fn emit_default_component<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &UnitState<'ctx>, instruction: &PyInstruction,
    name: &str, component: u64, tag: u64,
) -> Result<RuntimeValue<'ctx>, String> {
    let index = *state
        .default_indices
        .get(name)
        .ok_or_else(|| error_at(instruction, format!("function '{name}' has no function index")))?;
    let slot = unsafe {
        state.builder.build_in_bounds_gep(
            state.f64_type,
            state.fn_defaults_ptr,
            &[state.i32_type.const_int(index, false)],
            "fn_defaults_slot",
        )
    }
    .map_err(builder_error)?;
    let packed = state
        .builder
        .build_load(state.f64_type, slot, "fn_defaults_payload")
        .map_err(builder_error)?
        .into_float_value();
    let tuple = RuntimeValue::new(packed, tag_const(state, TAG_TUPLE));
    let value = emit_list_load_index(
        state,
        unit,
        tuple,
        state.i32_type.const_int(component, false),
    )?;
    Ok(RuntimeValue::new(value.payload(), tag_const(state, tag)))
}

/// CPython builds the keyword-default dictionary with literal parameter names;
/// values may be arbitrary runtime expressions. Preserve just those names for
/// validation, leaving the evaluated values in the native defaults bundle.
pub(crate) fn keyword_default_names(func: &crate::ir::Func, value: crate::ir::ValueId) -> Result<HashSet<String>, String> {
    use crate::ir::{Inst, Const};
    let definition = |value| func.blocks.iter().flat_map(|b| &b.insts).find(|i| i.defined_value() == Some(value));
    let names = match definition(value) {
        Some(Inst::BuildConstKeyMap { keys, .. }) => match definition(*keys) {
            Some(Inst::Const { value: Const::Tuple(keys), .. }) => keys.iter().map(|k| match k {
                Const::Str(name) => Ok(name.clone()), _ => Err("non-string keyword default name".to_owned()),
            }).collect::<Result<Vec<_>, _>>()?,
            _ => return Err("computed keyword-default keys are not supported".to_owned()),
        },
        Some(Inst::BuildMap { pairs, .. }) => pairs.iter().map(|(key, _)| match definition(*key) {
            Some(Inst::Const { value: Const::Str(name), .. }) => Ok(name.clone()),
            _ => Err("computed keyword-default name is not supported".to_owned()),
        }).collect::<Result<Vec<_>, _>>()?,
        _ => return Err("unsupported keyword-default dictionary".to_owned()),
    };
    Ok(names.into_iter().collect())
}

/// A fresh TAG_TUPLE holding `items`, for packing a `*args` parameter.
pub(crate) fn emit_build_tuple_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    items: &[RuntimeValue<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_build_sequence_value(state, unit, items, TAG_TUPLE)
}

/// One of `Path`'s three methods, given its receiver and arguments.
///
/// Extracted from `emit_call`'s `CallTarget::PathMethod` arm so the IR path can
/// reach it the way it reaches `emit_string_method` and `emit_list_method`. It
/// was inline, and that is exactly why a proven path failed with "no class
/// defines a method named 'mkdir'": `can_emit` could tell the receiver was a
/// path, and codegen had nowhere to send it.
pub(crate) fn emit_path_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    match name {
        "exists" => {
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    format!("Path.exists takes no arguments, got {}", args.len()),
                ));
            }
            emit_path_exists(state, receiver)
        }
        "read_bytes" => {
            if !args.is_empty() || !names.is_empty() {
                return Err(error_at(instruction, "Path.read_bytes takes no arguments"));
            }
            let status_slot = entry_alloca(state, state.i32_type, "read_bytes_error")?;
            let payload = state.builder.build_call(state.rt.get("pyib_path_read_bytes"),
                &[receiver.payload().into(), status_slot.into()], "read_bytes")
                .map_err(builder_error)?.try_as_basic_value().basic()
                .ok_or_else(|| "pyib_path_read_bytes returned void".to_owned())?.into_float_value();
            let status = state.builder.build_load(state.i32_type, status_slot, "read_bytes_status")
                .map_err(builder_error)?.into_int_value();
            let code = state.exc_classes.builtin_code("OSError").ok_or("missing OSError")?;
            emit_runtime_status_check(state, unit, instruction, status, 1, code, "cannot read file")?;
            Ok(RuntimeValue::new(payload, tag_const(state, TAG_BYTES)))
        }
        // `read_text()` is `open().read()`: the snapshot `Path.open` reads,
        // retagged as the str it already is. UTF-8 is the only encoding
        // pyib's strings hold, so only it may be named.
        "read_text" => {
            if let Some(unknown) = names.iter().find(|name| name.as_str() != "encoding") {
                return Err(error_at(
                    instruction,
                    format!("Path.read_text does not support the '{unknown}' argument"),
                ));
            }
            if args.len() > 1 {
                return Err(error_at(instruction, "Path.read_text() takes at most an encoding"));
            }
            if let Some(encoding) = args.first() {
                let text = encoding
                    .known_string_id
                    .or_else(|| const_string_id(state, encoding.runtime.payload()))
                    .map(|id| state.string_values[id].to_ascii_lowercase());
                if !matches!(text.as_deref(), Some("utf-8" | "utf8" | "utf_8")) {
                    return Err(error_at(
                        instruction,
                        "Path.read_text: only a literal encoding=\"utf-8\" is supported",
                    ));
                }
            }
            let file = emit_path_open(state, instruction, receiver, false)?;
            Ok(RuntimeValue::new(file.payload(), tag_const(state, TAG_STRING)))
        }
        "open" => {
            if let Some(unknown) = names.iter().find(|name| name.as_str() != "mode") {
                return Err(error_at(
                    instruction,
                    format!("Path.open does not support the '{unknown}' argument"),
                ));
            }
            if args.len() > 1 {
                return Err(error_at(
                    instruction,
                    "Path.open() takes at most a mode; buffering and encoding are not modelled",
                ));
            }
            let (mode, binary) = open_mode_arg(state, instruction, args.first(), "Path.open()")?;
            match mode {
                crate::ir::builtins::OpenMode::Read => {
                    emit_path_open(state, instruction, receiver, binary)
                }
                crate::ir::builtins::OpenMode::Write => emit_path_open_write(state, receiver, false),
                crate::ir::builtins::OpenMode::Append => emit_path_open_write(state, receiver, true),
            }
        }
        "mkdir" => {
            if let Some(unknown) = names
                .iter()
                .find(|name| !matches!(name.as_str(), "parents" | "exist_ok"))
            {
                return Err(error_at(
                    instruction,
                    format!("Path.mkdir does not support the '{unknown}' argument"),
                ));
            }
            if args.len() != names.len() {
                return Err(error_at(
                    instruction,
                    "Path.mkdir takes its arguments by keyword",
                ));
            }
            // Absent means false, matching pathlib's defaults; present
            // means whatever the value is truthy as, decided at
            // runtime.
            let flag = |state: &mut CompilerState<'ctx>,
                            key: &str|
             -> Result<IntValue<'ctx>, String> {
                match names.iter().position(|name| name == key) {
                    Some(position) => emit_truthy(state, unit, args[position]),
                    None => Ok(state.context.bool_type().const_zero()),
                }
            };
            let parents = flag(state, "parents")?;
            let exist_ok = flag(state, "exist_ok")?;
            emit_path_mkdir(state, instruction, receiver, parents, exist_ok)
        }
        _ => {
            return Err(error_at(
                instruction,
                format!("'Path.{name}' is not supported"),
            ))
        }
    }
}

/// `parser.add_argument(...)` or `parser.parse_args()`.
///
/// Extracted from `emit_call`'s arm so the IR path can reach it, the way
/// `emit_path_method` was. Both need the parser's *compile-time* id rather than
/// only its tag: an argparser's payload indexes a registry of argument
/// definitions built while compiling, and the methods are emitted from that
/// registry rather than called.
pub(crate) fn emit_argparser_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver_info: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let parser_id = receiver_info
        .known_argparser_id
        .ok_or_else(|| error_at(instruction, "argparser: cannot determine parser ID"))?;
    match name {
        "add_argument" => emit_argparser_add_argument(state, instruction, parser_id, args, names),
        "parse_args" => emit_argparser_parse_args(state, unit, instruction, parser_id, args, names),
        "parse_known_args" => emit_argparser_parse_args(state, unit, instruction, parser_id, args, names),
        "add_subparsers" | "add_argument_group" | "add_mutually_exclusive_group" => {
            Ok(RuntimeValue::new(state.f64_type.const_float(parser_id as f64), tag_const(state, TAG_ARGPARSER)))
        }
        "set_defaults" | "get_default" | "print_help" | "print_usage" | "format_help" | "format_usage" | "error" | "exit" | "convert_arg_line_to_args" | "register" => {
            Ok(none_value(state))
        }
        _ => Err(error_at(
            instruction,
            format!("'ArgumentParser.{name}' is not supported"),
        )),
    }
}





pub(crate) fn emit_build_sequence<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    tag: u64,
) -> Result<(), String> {
    let count = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "build sequence missing element count"))?;
    let mut items = Vec::with_capacity(count);
    for _ in 0..count {
        items.push(pop_value(state, unit)?);
    }
    items.reverse();

    let sequence = emit_build_sequence_value(state, unit, &items, tag)?;
    push_value(state, unit, sequence)
}




/// Kinds no emitted subscript handles: `pyib_value_getitem` indexes a range
/// and raises CPython's "not subscriptable" for the rest.
const PROTOCOL_SUBSCRIPT_TAGS: [u64; 9] = [
    TAG_NONE, TAG_INT, TAG_FLOAT, TAG_BOOL, TAG_SET, TAG_OBJECT, TAG_RANGE, TAG_BIGINT, TAG_COMPLEX,
];

/// `v[i]` on an untyped value that is not a str, array or dict: the list
/// tables for a list, tuple or bytes, the protocol for every other kind.
fn emit_untyped_list_subscript<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    container: RuntimeValue<'ctx>,
    index: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let slow = emit_tag_in(state, container.tag(), &PROTOCOL_SUBSCRIPT_TAGS)?;
    let fast = state.builder.build_not(slow, "subscr_is_sequence").map_err(builder_error)?;
    emit_branch_value(
        state,
        unit,
        fast,
        |state, unit| {
            let list_index = emit_normalize_list_index(
                state,
                unit,
                container,
                index.payload(),
                "subscr_index",
                Some((instruction, "list index out of range")),
            )?;
            emit_list_load_index(state, unit, container, list_index)
                .map_err(|msg| error_at(instruction, msg))
        },
        |state, unit| emit_subscript_fallback(state, unit, container, index),
    )
}

pub(crate) fn emit_binary_subscr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let known_slice_id = unit.known_slice_stack.last().copied().flatten();
    let index_info = pop_value_info(state, unit)?;
    let index = index_info.runtime;
    let container = pop_value_info(state, unit)?;

    // `self.items[key]` inside a `__getitem__`: a settled sequence whose key
    // may turn out to be a slice object. Branched on the key's tag; the
    // other arm is the subscript exactly as it was.
    let container_tag = container.known_tag.or_else(|| container.runtime.tag().get_zero_extended_constant());
    if state.uses_slice_objects()
        && matches!(container_tag, Some(TAG_STRING | TAG_LIST | TAG_TUPLE))
        && index_info.known_tag.is_none()
        && index.tag().get_zero_extended_constant().is_none()
    {
        let is_slice = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            index.tag(), tag_const(state, TAG_SLICE), "subscr_key_is_slice").map_err(builder_error)?;
        let sequence = RuntimeValue::new(container.runtime.payload(),
            tag_const(state, container_tag.unwrap_or(TAG_LIST)));
        let value = emit_branch_value(state, unit, is_slice,
            |state, unit| {
                let operands = emit_slice_object_operands(state, unit, index)?;
                emit_list_slice_operands(state, unit, instruction, sequence, operands)
            },
            |state, unit| {
                push_value_info(state, unit, container)?;
                // Settled, so the branch above is not taken again.
                push_value_info(state, unit, StackValueInfo { known_tag: Some(TAG_INT), ..index_info })?;
                emit_binary_subscr(state, unit, instruction)?;
                pop_value(state, unit)
            })?;
        return push_value(state, unit, value);
    }

    if known_or_const_tag(index_info, TAG_SLICE) {
        let slice_value = emit_list_slice(
            state,
            unit,
            instruction,
            container.runtime,
            index,
            known_slice_id,
        )?;
        return push_value(state, unit, slice_value);
    }

    match container
        .known_tag
        .or_else(|| container.runtime.tag().get_zero_extended_constant())
    {
        Some(TAG_DICT) => {
            if !state.uses_dict {
                return Err(error_at(instruction, "dict subscript on non-dict value"));
            }
            let value = emit_dict_load_key(state, unit, container.runtime, index, Some(instruction))
                .map_err(|msg| error_at(instruction, msg))?;
            push_value(state, unit, value)
        }
        Some(TAG_STRING) => {
            let value =
                emit_string_subscript(state, unit, instruction, container.runtime, index.payload())?;
            push_value(state, unit, value)
        }
        // An array indexes its own table and its result is two different types
        // -- an element or a row -- so it cannot share the list path even in
        // the shape of the call.
        Some(TAG_ARRAY) => {
            let value =
                emit_array_subscript(state, unit, instruction, container.runtime, index_info)?;
            push_value(state, unit, value)
        }
        Some(tag) if PROTOCOL_SUBSCRIPT_TAGS.contains(&tag) => {
            let value = emit_subscript_fallback(state, unit, container.runtime, index)?;
            push_value(state, unit, value)
        }
        Some(_) => {
            if !state.uses_list {
                return Err(error_at(instruction, "list subscript on non-list value"));
            }
            let message = if container.known_tag == Some(TAG_TUPLE) {
                "tuple index out of range"
            } else {
                "list index out of range"
            };
            let index = emit_normalize_list_index(
                state,
                unit,
                container.runtime,
                index.payload(),
                "subscr_index",
                Some((instruction, message)),
            )?;
            let value = emit_list_load_index(state, unit, container.runtime, index)
                .map_err(|msg| error_at(instruction, msg))?;
            push_value(state, unit, value)
        }
        None => {
            let current_block = state
                .builder
                .get_insert_block()
                .ok_or_else(|| error_at(instruction, "missing current block for BINARY_SUBSCR"))?;
            let function = current_block.get_parent().ok_or_else(|| {
                error_at(instruction, "missing current function for BINARY_SUBSCR")
            })?;
            let after_bb = state.context.append_basic_block(function, "subscr_after");
            let value_ptr = entry_alloca(state, state.f64_type, "subscr_value")?;
            let tag_ptr = entry_alloca(state, state.i32_type, "subscr_tag")?;

            let is_slice_index = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    index.tag(),
                    tag_const(state, TAG_SLICE),
                    "subscr_is_slice",
                )
                .map_err(builder_error)?;
            // An instance takes its slice object through `__getitem__`, and
            // a dict looks it up as a key; neither is sliced here.
            let is_slice_index = if state.uses_slice_objects() {
                let protocol = emit_tag_in(state, container.runtime.tag(), &[TAG_OBJECT, TAG_DICT])?;
                let sliceable = state.builder.build_not(protocol, "subscr_sliceable").map_err(builder_error)?;
                state.builder.build_and(is_slice_index, sliceable, "subscr_slices").map_err(builder_error)?
            } else {
                is_slice_index
            };
            let slice_bb = state.context.append_basic_block(function, "subscr_slice");
            let index_bb = state.context.append_basic_block(function, "subscr_index");
            state
                .builder
                .build_conditional_branch(is_slice_index, slice_bb, index_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(slice_bb);
            if let Some(slots) = resolve_slice_slots(unit, index, known_slice_id) {
                let operands = emit_load_slice_operands(state, slots)?;
                let slice_value =
                    emit_list_slice_operands(state, unit, instruction, container.runtime, operands)?;
                state
                    .builder
                    .build_store(value_ptr, slice_value.payload())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_store(tag_ptr, slice_value.tag())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_slice_objects() {
                // A slice object handed in at run time: `self.data[key]`
                // inside a `__getitem__`. Its row holds the three bounds.
                let operands = emit_slice_object_operands(state, unit, index)?;
                let slice_value = if state.uses_arrays() {
                    emit_untyped_slice(state, unit, instruction, container.runtime, operands)?
                } else {
                    emit_list_slice_operands(state, unit, instruction, container.runtime, operands)?
                };
                state.builder.build_store(value_ptr, slice_value.payload()).map_err(builder_error)?;
                state.builder.build_store(tag_ptr, slice_value.tag()).map_err(builder_error)?;
                state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
            } else {
                // No compile-time slice state exists for this value, so a slice
                // tag can never reach this branch at runtime.
                state
                    .builder
                    .build_call(
                        state.exit_fn,
                        &[state.i32_type.const_int(1, false).into()],
                        "unsupported_dynamic_slice",
                    )
                    .map_err(builder_error)?;
                state.builder.build_unreachable().map_err(builder_error)?;
            }

            state.builder.position_at_end(index_bb);

            // An array, whose tag is only known at runtime. This is not a
            // corner: `grid[1]` hands back a *row* whose type nothing in the
            // lattice can name -- an element and a row are the same syntax --
            // so ordinary 2-D indexing, `grid[1][2]`, arrives here with an
            // unsettled receiver and would otherwise index the list tables with
            // an array id.
            let array_bb = state.context.append_basic_block(function, "subscr_array");
            let not_array_bb = state.context.append_basic_block(function, "subscr_not_array");
            let is_array = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    container.runtime.tag(),
                    tag_const(state, TAG_ARRAY),
                    "subscr_is_array",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_array, array_bb, not_array_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(array_bb);
            let array_value =
                emit_array_subscript(state, unit, instruction, container.runtime, index_info)?;
            state
                .builder
                .build_store(value_ptr, array_value.payload())
                .map_err(builder_error)?;
            state
                .builder
                .build_store(tag_ptr, array_value.tag())
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(not_array_bb);

            // A string is a container too, and here its tag is only known at
            // runtime -- a parameter, or something read out of another
            // container. Settle it with the same compare the known-tag arm
            // above makes at compile time, so it cannot reach the list path.
            let string_bb = state.context.append_basic_block(function, "subscr_string");
            let other_bb = state.context.append_basic_block(function, "subscr_other");
            let is_string = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    container.runtime.tag(),
                    tag_const(state, TAG_STRING),
                    "subscr_is_string",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_string, string_bb, other_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(string_bb);
            let string_value =
                emit_string_subscript(state, unit, instruction, container.runtime, index.payload())?;
            state
                .builder
                .build_store(value_ptr, string_value.payload())
                .map_err(builder_error)?;
            state
                .builder
                .build_store(tag_ptr, string_value.tag())
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(other_bb);

            if state.uses_dict && state.uses_list {
                let dict_bb = state.context.append_basic_block(function, "subscr_dict");
                let list_bb = state.context.append_basic_block(function, "subscr_list");
                let is_dict = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        container.runtime.tag(),
                        tag_const(state, TAG_DICT),
                        "subscr_is_dict",
                    )
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_conditional_branch(is_dict, dict_bb, list_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(dict_bb);
                let dict_value = emit_dict_load_key(state, unit, container.runtime, index, Some(instruction))
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_store(value_ptr, dict_value.payload())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_store(tag_ptr, dict_value.tag())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(list_bb);
                let list_value =
                    emit_untyped_list_subscript(state, unit, instruction, container.runtime, index)?;
                state
                    .builder
                    .build_store(value_ptr, list_value.payload())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_store(tag_ptr, list_value.tag())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_dict {
                let dict_value = emit_dict_load_key(state, unit, container.runtime, index, Some(instruction))
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_store(value_ptr, dict_value.payload())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_store(tag_ptr, dict_value.tag())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_list {
                let list_value =
                    emit_untyped_list_subscript(state, unit, instruction, container.runtime, index)?;
                state
                    .builder
                    .build_store(value_ptr, list_value.payload())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_store(tag_ptr, list_value.tag())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else {
                // Neither table exists in this program, so the string branch
                // above is the only one a real value can take. Trap rather than
                // read a dummy table, the way the slice branch does.
                state
                    .builder
                    .build_call(
                        state.exit_fn,
                        &[state.i32_type.const_int(1, false).into()],
                        "subscr_not_a_container",
                    )
                    .map_err(builder_error)?;
                state.builder.build_unreachable().map_err(builder_error)?;
            }

            if state.uses_dict && state.uses_list {
                let _ = slice_bb;
                let _ = index_bb;
            }

            state.builder.position_at_end(after_bb);
            let value = state
                .builder
                .build_load(state.f64_type, value_ptr, "subscr_value_load")
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_load(state.i32_type, tag_ptr, "subscr_tag_load")
                .map_err(builder_error)?
                .into_int_value();
            push_value(state, unit, RuntimeValue::new(value, tag))
        }
    }
}

pub(crate) fn emit_store_subscr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    // `obj[k] = v` where some class here defines `__setitem__`: an instance
    // calls it (one whose class does not falls to the protocol in the
    // dispatch's miss arm); anything else is the ordinary store.
    if state.uses_objects() && state.is_method_name("__setitem__") {
        let index_info = pop_value_info(state, unit)?;
        let container = pop_value_info(state, unit)?;
        let value = pop_value(state, unit)?;
        let known = container.known_tag.or_else(|| container.runtime.tag().get_zero_extended_constant());
        if known.is_none_or(|tag| tag == TAG_OBJECT) {
            let value_info = StackValueInfo {
                runtime: value, known_tag: value.tag().get_zero_extended_constant(), known_string_id: None,
                known_argparser_id: None, known_global_name: None,
            };
            let dunder = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
                push_value(state, unit, container.runtime)?;
                emit_method_call(state, unit, instruction, "__setitem__", &[index_info, value_info], None, None)?;
                pop_value(state, unit)
            };
            if known == Some(TAG_OBJECT) {
                dunder(state, unit)?;
                return Ok(());
            }
            let is_object = emit_tag_in(state, container.runtime.tag(), &[TAG_OBJECT])?;
            emit_branch_value(state, unit, is_object, dunder, |state, unit| {
                push_value(state, unit, value)?;
                push_value_info(state, unit, container)?;
                push_value_info(state, unit, index_info)?;
                emit_plain_store_subscr(state, unit, instruction)?;
                Ok(none_value(state))
            })?;
            return Ok(());
        }
        push_value(state, unit, value)?;
        push_value_info(state, unit, container)?;
        push_value_info(state, unit, index_info)?;
    }
    emit_plain_store_subscr(state, unit, instruction)
}

/// `container[index] = value` without a class's `__setitem__`.
fn emit_plain_store_subscr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let index_info = pop_value_info(state, unit)?;
    let index = index_info.runtime;
    let container = pop_value_info(state, unit)?;
    let value = pop_value(state, unit)?;

    emit_runtime_status_check(state, unit, instruction, container.runtime.tag(), TAG_BYTES,
        EXC_CODE_TYPE, "'bytes' object does not support item assignment")?;

    if known_or_const_tag(index_info, TAG_SLICE) {
        return Err(error_at(
            instruction,
            "slice assignment is not yet supported",
        ));
    }

    match container
        .known_tag
        .or_else(|| container.runtime.tag().get_zero_extended_constant())
    {
        Some(TAG_DICT) => {
            if !state.uses_dict {
                return Err(error_at(instruction, "dict store on non-dict value"));
            }
            emit_dict_store_key(state, unit, container.runtime, index, value)
                .map_err(|msg| error_at(instruction, msg))
        }
        // Writes into the array's own buffer -- and through a view, into its
        // base's, which is the whole reason a view is worth having.
        Some(TAG_ARRAY) => {
            emit_array_store(state, unit, instruction, container.runtime, index_info, value)
        }
        // Not a sequence: a dict subclass instance's base dict, or TypeError.
        Some(tag) if PROTOCOL_SUBSCRIPT_TAGS.contains(&tag) => {
            emit_protocol_setitem(state, unit, container.runtime, index, value)
        }
        Some(_) => {
            if !state.uses_list {
                return Err(error_at(instruction, "list store on non-list value"));
            }
            let index = emit_normalize_list_index(
                state,
                unit,
                container.runtime,
                index.payload(),
                "store_subscr_index",
                Some((instruction, "list assignment index out of range")),
            )?;
            emit_list_store_index(state, unit, container.runtime, index, value)
                .map_err(|msg| error_at(instruction, msg))
        }
        None => {
            let current_block = state
                .builder
                .get_insert_block()
                .ok_or_else(|| error_at(instruction, "missing current block for STORE_SUBSCR"))?;
            let function = current_block.get_parent().ok_or_else(|| {
                error_at(instruction, "missing current function for STORE_SUBSCR")
            })?;
            let after_bb = state
                .context
                .append_basic_block(function, "store_subscr_after");

            let is_slice = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    index.tag(),
                    tag_const(state, TAG_SLICE),
                    "store_subscr_is_slice",
                )
                .map_err(builder_error)?;
            let slice_bb = state
                .context
                .append_basic_block(function, "store_subscr_slice");
            let index_bb = state
                .context
                .append_basic_block(function, "store_subscr_index");
            state
                .builder
                .build_conditional_branch(is_slice, slice_bb, index_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(slice_bb);
            state
                .builder
                .build_call(
                    state.exit_fn,
                    &[state.i32_type.const_int(1, false).into()],
                    "unsupported_slice_assign",
                )
                .map_err(builder_error)?;
            state.builder.build_unreachable().map_err(builder_error)?;

            state.builder.position_at_end(index_bb);

            // Not a sequence or a dict at all: the protocol's store.
            let protocol_bb = state.context.append_basic_block(function, "store_subscr_protocol");
            let ordinary_bb = state.context.append_basic_block(function, "store_subscr_ordinary");
            let non_sequence = emit_tag_in(state, container.runtime.tag(), &PROTOCOL_SUBSCRIPT_TAGS)?;
            state.builder.build_conditional_branch(non_sequence, protocol_bb, ordinary_bb).map_err(builder_error)?;
            state.builder.position_at_end(protocol_bb);
            emit_protocol_setitem(state, unit, container.runtime, index, value)?;
            state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
            state.builder.position_at_end(ordinary_bb);

            // `grid[1][0] = x` -- a store into a row, which is the read arm's
            // case seen from the other side. Without it the store lands in the
            // list tables under an array id.
            let store_array_bb = state
                .context
                .append_basic_block(function, "store_subscr_array");
            let store_not_array_bb = state
                .context
                .append_basic_block(function, "store_subscr_not_array");
            let is_array = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    container.runtime.tag(),
                    tag_const(state, TAG_ARRAY),
                    "store_subscr_is_array",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_array, store_array_bb, store_not_array_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(store_array_bb);
            emit_array_store(state, unit, instruction, container.runtime, index_info, value)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(store_not_array_bb);

            if state.uses_dict && state.uses_list {
                let dict_bb = state
                    .context
                    .append_basic_block(function, "store_subscr_dict");
                let list_bb = state
                    .context
                    .append_basic_block(function, "store_subscr_list");
                let is_dict = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        container.runtime.tag(),
                        tag_const(state, TAG_DICT),
                        "store_subscr_is_dict",
                    )
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_conditional_branch(is_dict, dict_bb, list_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(dict_bb);
                emit_dict_store_key(state, unit, container.runtime, index, value)
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(list_bb);
                let list_index = emit_normalize_list_index(
                    state,
                    unit,
                    container.runtime,
                    index.payload(),
                    "store_subscr_index",
                    Some((instruction, "list assignment index out of range")),
                )?;
                emit_list_store_index(state, unit, container.runtime, list_index, value)
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_dict {
                emit_dict_store_key(state, unit, container.runtime, index, value)
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_list {
                let list_index = emit_normalize_list_index(
                    state,
                    unit,
                    container.runtime,
                    index.payload(),
                    "store_subscr_index",
                    Some((instruction, "list assignment index out of range")),
                )?;
                emit_list_store_index(state, unit, container.runtime, list_index, value)
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else {
                return Err(error_at(
                    instruction,
                    "STORE_SUBSCR requires list or dict support",
                ));
            }

            state.builder.position_at_end(after_bb);
            Ok(())
        }
    }
}

pub(crate) fn emit_list_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    let receiver_info = pop_value_info(state, unit)?;
    let receiver = receiver_info.runtime;
    match name {
        "append" => {
            if args.len() != 1 {
                return Err(error_at(instruction, "append expects one argument"));
            }
            emit_list_append_value(state, unit, receiver, args[0].runtime)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "pop" => {
            // An attribute read or a mixed caller can hide a dictionary's tag
            // from inference. The shared name is not proof of list storage.
            if state.uses_dict && receiver_info.known_tag.is_none() {
                return emit_dict_or_list_pop(state, unit, instruction, receiver, args);
            }
            if args.len() > 1 {
                return Err(error_at(instruction, "pop expects at most one argument"));
            }
            let value = if args.is_empty() {
                emit_list_pop_value(state, unit, instruction, receiver)?
            } else {
                emit_list_pop_at_index(state, unit, receiver, args[0].runtime)?
            };
            push_value(state, unit, value)
        }
        "count" => {
            if args.len() != 1 {
                return Err(error_at(instruction, "count expects one argument"));
            }
            let value = emit_list_count_value(state, unit, receiver, args[0].runtime)?;
            push_int(state, unit, value)
        }
        "index" => {
            let value = emit_list_index_value(state, unit, instruction, receiver, &args)?;
            push_int(state, unit, value)
        }
        "sort" => {
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    "sort currently supports no arguments",
                ));
            }
            emit_list_sort(state, unit, receiver)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "reverse" => {
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    "reverse currently supports no arguments",
                ));
            }
            emit_list_reverse_in_place(state, unit, receiver)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "insert" => {
            if args.len() != 2 {
                return Err(error_at(instruction, "insert expects two arguments"));
            }
            emit_list_insert(state, unit, receiver, args[0].runtime, args[1].runtime)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "remove" => {
            if args.len() != 1 {
                return Err(error_at(instruction, "remove expects one argument"));
            }
            emit_list_remove(state, unit, instruction, receiver, args[0].runtime)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "clear" => {
            if !args.is_empty() {
                return Err(error_at(instruction, "clear expects no arguments"));
            }
            emit_list_clear(state, unit, receiver)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "extend" => {
            if args.len() != 1 {
                return Err(error_at(instruction, "extend expects one argument"));
            }
            let source = emit_iterable_as_list(state, unit, args[0])?;
            emit_list_extend_method(state, unit, receiver, source)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        // A shallow copy: a new list of the same elements.
        "copy" => {
            if !args.is_empty() {
                return Err(error_at(instruction, "copy expects no arguments"));
            }
            let copy = state
                .builder
                .build_call(
                    state.rt.get("pyib_list_copy"),
                    &[receiver.payload().into(), state.context.bool_type().const_zero().into()],
                    "list_copy",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_list_copy returned void".to_owned())?
                .into_float_value();
            push_value(state, unit, RuntimeValue::new(copy, tag_const(state, TAG_LIST)))
        }
        _ => Err(error_at(
            instruction,
            format!("list method '{name}' is not supported"),
        )),
    }
}

/// `int(x)` / `float(x)`.
///
/// Validate tags before interpreting a payload as a number. Conversion hooks
/// are unsupported; heap handles must never reach the numeric cast.
pub(crate) fn emit_numeric_conversion<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    arg: StackValueInfo<'ctx>,
    want_int: bool,
) -> Result<FloatValue<'ctx>, String> {
    // `int` truncates toward zero; `float` of a number is already the answer.
    let truncate = |state: &mut CompilerState<'ctx>,
                    value: FloatValue<'ctx>|
     -> Result<FloatValue<'ctx>, String> {
        if !want_int {
            return Ok(value);
        }
        let function = state
            .builder
            .get_insert_block()
            .and_then(|b| b.get_parent())
            .ok_or_else(|| error_at(instruction, "no current function for int()"))?;
        let limit = crate::numeric::INTEGER_LIMIT;
        // Ordered comparisons reject NaN and infinities as well as values
        // outside the supported conversion domain, before fptosi can poison IR.
        let above = state
            .builder
            .build_float_compare(
                FloatPredicate::OGE,
                value,
                state.f64_type.const_float(-limit),
                "int_convert_min",
            )
            .map_err(builder_error)?;
        let below = state
            .builder
            .build_float_compare(
                FloatPredicate::OLE,
                value,
                state.f64_type.const_float(limit),
                "int_convert_max",
            )
            .map_err(builder_error)?;
        let valid = state
            .builder
            .build_and(above, below, "int_convert_valid")
            .map_err(builder_error)?;
        let bad = state
            .context
            .append_basic_block(function, "int_convert_bad");
        let ok = state.context.append_basic_block(function, "int_convert_ok");
        state
            .builder
            .build_conditional_branch(valid, ok, bad)
            .map_err(builder_error)?;
        state.builder.position_at_end(bad);
        emit_trap(
            state,
            "pyib: int() requires a finite value within +/-2**53; larger integers are unsupported",
        )?;
        state.builder.position_at_end(ok);
        let whole = state
            .builder
            .build_float_to_signed_int(value, state.context.i64_type(), "int_cast")
            .map_err(builder_error)?;
        state
            .builder
            .build_signed_int_to_float(whole, state.f64_type, "int_cast_f64")
            .map_err(builder_error)
    };

    match arg
        .known_tag
        .or_else(|| arg.runtime.tag().get_zero_extended_constant())
    {
        Some(TAG_STRING) => emit_string_to_number(state, unit, instruction, arg.runtime, want_int),
        Some(TAG_ARRAY) => {
            let payload = state.builder.build_call(state.rt.get("pyib_array_scalar_value"),
                &[arg.runtime.payload().into()], "numpy_scalar_number").map_err(builder_error)?
                .try_as_basic_value().basic().ok_or_else(|| "missing scalar value".to_owned())?.into_float_value();
            truncate(state, payload)
        }
        Some(TAG_INT | TAG_BOOL) if want_int => Ok(arg.runtime.payload()),
        Some(tag) if is_numeric_tag(tag) => truncate(state, arg.runtime.payload()),
        Some(_) => Err(error_at(
            instruction,
            format!(
                "{}(): unsupported operand type or conversion hook",
                if want_int { "int" } else { "float" }
            ),
        )),
        None => {
            // The tag is only known at runtime -- a parameter, or a value out of
            // a container. Branch on it rather than assuming a number.
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| error_at(instruction, "no current function for int()/float()"))?;
            let result_ptr = entry_alloca(state, state.f64_type, "convert_result")?;
            let string_bb = state.context.append_basic_block(function, "convert_string");
            let number_bb = state.context.append_basic_block(function, "convert_number");
            let after_bb = state.context.append_basic_block(function, "convert_after");
            let is_string = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    arg.runtime.tag(),
                    tag_const(state, TAG_STRING),
                    "convert_is_string",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_string, string_bb, number_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(string_bb);
            let parsed = emit_string_to_number(state, unit, instruction, arg.runtime, want_int)?;
            state
                .builder
                .build_store(result_ptr, parsed)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(number_bb);
            let mut numeric = state.context.bool_type().const_zero();
            for tag in [TAG_FLOAT, TAG_INT, TAG_BOOL, TAG_ARRAY] {
                let matches = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        arg.runtime.tag(),
                        tag_const(state, tag),
                        "convert_tag",
                    )
                    .map_err(builder_error)?;
                numeric = state
                    .builder
                    .build_or(numeric, matches, "convert_numeric")
                    .map_err(builder_error)?;
            }
            let bad = state
                .context
                .append_basic_block(function, "convert_type_bad");
            let ok = state
                .context
                .append_basic_block(function, "convert_type_ok");
            state
                .builder
                .build_conditional_branch(numeric, ok, bad)
                .map_err(builder_error)?;
            state.builder.position_at_end(bad);
            emit_trap(
                state,
                &format!(
                    "pyib: {}(): unsupported operand type or conversion hook",
                    if want_int { "int" } else { "float" }
                ),
            )?;
            state.builder.position_at_end(ok);
            let payload = state.builder.build_call(state.rt.get("pyib_numpy_scalar_number"),
                &[arg.runtime.payload().into(), arg.runtime.tag().into()], "numpy_scalar_number").map_err(builder_error)?
                .try_as_basic_value().basic().ok_or_else(|| "missing scalar value".to_owned())?.into_float_value();
            if want_int {
                // int(existing_int) is an identity, including exact wider i64
                // constants. Only float operands need truncation/range checks.
                let float_bb = state
                    .context
                    .append_basic_block(function, "convert_float_to_int");
                let integral_bb = state
                    .context
                    .append_basic_block(function, "convert_integral");
                let is_float_tag = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        arg.runtime.tag(),
                        tag_const(state, TAG_FLOAT),
                        "convert_is_float",
                    )
                    .map_err(builder_error)?;
                let is_array = state.builder.build_int_compare(inkwell::IntPredicate::EQ, arg.runtime.tag(),
                    tag_const(state, TAG_ARRAY), "convert_is_array").map_err(builder_error)?;
                let is_float = state.builder.build_or(is_float_tag, is_array, "convert_needs_truncation").map_err(builder_error)?;
                state
                    .builder
                    .build_conditional_branch(is_float, float_bb, integral_bb)
                    .map_err(builder_error)?;
                state.builder.position_at_end(integral_bb);
                state
                    .builder
                    .build_store(result_ptr, payload)
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
                state.builder.position_at_end(float_bb);
            }
            let truncated = truncate(state, payload)?;
            state
                .builder
                .build_store(result_ptr, truncated)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(after_bb);
            Ok(state
                .builder
                .build_load(state.f64_type, result_ptr, "convert_result_load")
                .map_err(builder_error)?
                .into_float_value())
        }
    }
}

/// `count` / `index` on a receiver whose type is only known at runtime.
///
/// Both `str` and `list` define these names. Choosing by name alone picked
/// `list`, which then read the list tables with a string id -- a wrong answer
/// followed by a segfault. The tag travels with the value, so the choice can be
/// deferred to a single compare against `TAG_STRING`. Both arms produce a
/// number, so only the payload has to be merged.
pub(crate) fn emit_shared_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    if !(1..=3).contains(&args.len()) {
        return Err(error_at(
            instruction,
            format!("{name} expects one to three arguments, got {}", args.len()),
        ));
    }

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, format!("no current function for '{name}'")))?;
    let result_ptr = entry_alloca(state, state.f64_type, "shared_result")?;
    let string_bb = state.context.append_basic_block(function, "shared_string");
    let list_bb = state.context.append_basic_block(function, "shared_list");
    let after_bb = state.context.append_basic_block(function, "shared_after");

    let is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            receiver.tag(),
            tag_const(state, TAG_STRING),
            "shared_is_string",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_string, string_bb, list_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(string_bb);
    push_value(state, unit, receiver)?;
    emit_string_method(state, unit, instruction, name, args.clone(), &[])?;
    let string_result = pop_value(state, unit)?;
    state
        .builder
        .build_store(result_ptr, string_result.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(list_bb);
    if state.uses_list {
        require_list_receiver(state, unit, instruction, receiver)?;
    }
    if state.uses_list && name == "count" && args.len() != 1 {
        if state.uses_exceptions {
            emit_raise_builtin(state, unit, instruction, EXC_CODE_TYPE, "list.count() takes exactly one argument")?;
        } else { emit_trap(state, "list.count() takes exactly one argument")?; }
    } else if state.uses_list {
        let needle = args[0].runtime;
        let list_result = if name == "count" {
            emit_list_count_value(state, unit, receiver, needle)?
        } else {
            emit_list_index_value(state, unit, instruction, receiver, &args)?
        };
        state
            .builder
            .build_store(result_ptr, list_result)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    } else {
        // No lists in this program, so the tables are dummies and the receiver
        // had nowhere to come from. Trap rather than read them.
        state
            .builder
            .build_call(
                state.exit_fn,
                &[state.i32_type.const_int(1, false).into()],
                "shared_not_string_exit",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
    }

    state.builder.position_at_end(after_bb);
    let result = state
        .builder
        .build_load(state.f64_type, result_ptr, "shared_result_load")
        .map_err(builder_error)?
        .into_float_value();
    // A count and an offset are Python ints whichever arm produced them.
    push_int(state, unit, result)
}

pub(crate) fn emit_len_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    value: StackValueInfo<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    super::ir_codegen::refuse_bigint(state, value.runtime, "len()")?;
    // An untyped value may be an ndarray at run time in any program that has
    // arrays -- a parameter called with one, a `load_file` value -- not only
    // one that imports `pyib_capi`. Without this check `len` read the array id
    // as a list id: right by accident in a small program, 0 or 1 once the list
    // table held other rows.
    if value.known_tag.or_else(|| value.runtime.tag().get_zero_extended_constant()).is_none()
        && state.uses_arrays()
    {
        let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
            .ok_or("missing function for extension array length")?;
        let array_bb = state.context.append_basic_block(function, "len_extension_array");
        let other_bb = state.context.append_basic_block(function, "len_extension_other");
        let done_bb = state.context.append_basic_block(function, "len_extension_done");
        let slot = entry_alloca(state, state.f64_type, "extension_length")?;
        let is_array = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
            value.runtime.tag(), tag_const(state, TAG_ARRAY), "len_extension_is_array").map_err(builder_error)?;
        state.builder.build_conditional_branch(is_array, array_bb, other_bb).map_err(builder_error)?;
        state.builder.position_at_end(array_bb);
        let length = emit_shape_at(state, value.runtime.payload(), 0)?.payload();
        state.builder.build_store(slot, length).map_err(builder_error)?;
        state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
        state.builder.position_at_end(other_bb);
        let length = emit_len_nonarray(state, unit, value)?;
        state.builder.build_store(slot, length).map_err(builder_error)?;
        state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
        state.builder.position_at_end(done_bb);
        return state.builder.build_load(state.f64_type, slot, "extension_length_result")
            .map_err(builder_error).map(|value| value.into_float_value());
    }
    emit_len_nonarray(state, unit, value)
}

fn emit_len_nonarray<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &UnitState<'ctx>, value: StackValueInfo<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    if known_or_const_tag(value, TAG_STRING) {
        if let Some(id) = value
            .known_string_id
            .or_else(|| const_string_id(state, value.runtime.payload()))
        {
            return Ok(state
                .f64_type
                .const_float(state.string_values[id].chars().count() as f64));
        }
        // Runtime string: read its length from the heap table.
        let length = emit_string_char_count(state, value.runtime.payload())?;
        return state
            .builder
            .build_unsigned_int_to_float(length, state.f64_type, "len_string_f64")
            .map_err(builder_error);
    }
    // `len(a)` on an array is its *first axis*, not its element count: the two
    // differ for a 2-D array, where numpy answers 2 for a 2x3 and `a.size`
    // answers 6. Returned here rather than joining the match below, because an
    // extent arrives as a double already where every other length is an `i32`
    // the tail converts.
    if known_or_const_tag(value, TAG_ARRAY) {
        return Ok(emit_shape_at(state, value.runtime.payload(), 0)?.payload());
    }
    // `len(r)` of a range counts the numbers its bounds yield -- CPython's
    // formula, computed from the row `MakeRange` minted. Before this arm it
    // fell into the list tail below and read the range's row id out of the
    // *list* table: a trap in a program with no lists yet, a stranger's length
    // once one existed.
    if known_or_const_tag(value, TAG_RANGE) {
        let len = state
            .builder
            .build_call(
                state.rt.get("pyib_range_length"),
                &[value.runtime.payload().into()],
                "range_len",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_range_length returned void".to_owned())?
            .into_float_value();
        return Ok(len);
    }
    let len = match value
        .known_tag
        .or_else(|| value.runtime.tag().get_zero_extended_constant())
    {
        Some(TAG_DICT) => {
            if !state.uses_dict {
                return Err("len on non-dict value without dict support".to_owned());
            }
            emit_dict_length(state, unit, value.runtime)?
        }
        // A set's length is its live count, which is not its table size -- the
        // holes and the tombstones are exactly the difference.
        Some(TAG_SET) => emit_set_length(state, value.runtime)?,
        Some(_) => {
            if !state.uses_list {
                return Err("len on non-list value without list support".to_owned());
            }
            emit_list_length(state, unit, value.runtime)?
        }
        None => {
            let current_block = state
                .builder
                .get_insert_block()
                .ok_or_else(|| "missing current block for len".to_owned())?;
            let function = current_block
                .get_parent()
                .ok_or_else(|| "missing current function for len".to_owned())?;
            let after_bb = state.context.append_basic_block(function, "len_after");
            let len_ptr = entry_alloca(state, state.i32_type, "len_result")?;

            // A string's length lives in the string table, not in the list or
            // dict tables. Without this branch `len(x)` on a value whose tag is
            // only known at runtime -- an environment lookup, or a function
            // returning a string on some paths -- took the list path and
            // evaluated to 0.
            //
            // A range read out of a container is the same shape: its payload
            // is a *range*-table row, so falling through to the list tail
            // answered whatever that row id named in the wrong table -- which
            // is how `for r in xs: len(r)` came out 0 while `len(xs[i])`,
            // whose lattice knew more, was right. `pyib_range_length` reads
            // the bounds from the row.
            let range_bb = state.context.append_basic_block(function, "len_range_dyn");
            let non_range_bb = state
                .context
                .append_basic_block(function, "len_non_range");
            let is_range = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.runtime.tag(),
                    tag_const(state, TAG_RANGE),
                    "len_is_range",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_range, range_bb, non_range_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(range_bb);
            let range_len = state
                .builder
                .build_call(
                    state.rt.get("pyib_range_length"),
                    &[value.runtime.payload().into()],
                    "len_range_payload",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_range_length returned void".to_owned())?
                .into_float_value();
            let range_len_int = state
                .builder
                .build_float_to_signed_int(range_len, state.i32_type, "len_range_int")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(len_ptr, range_len_int)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(non_range_bb);
            let string_bb = state.context.append_basic_block(function, "len_string_dyn");
            let non_string_bb = state
                .context
                .append_basic_block(function, "len_non_string");
            let is_string = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.runtime.tag(),
                    tag_const(state, TAG_STRING),
                    "len_is_string",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_string, string_bb, non_string_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(string_bb);
            let dyn_len = emit_string_char_count(state, value.runtime.payload())?;
            state
                .builder
                .build_store(len_ptr, dyn_len)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(non_string_bb);
            // A set's length, before the dict/list tail below can read its row
            // id out of the wrong table. The same hole the range arm above was
            // added to close, and the same symptom: `len(s)` on a set the
            // lattice could not settle -- one held in an attribute is the
            // ordinary way that happens -- answered with a *list's* length at
            // that id, which is 0 in a program whose lists have not reached it
            // and a stranger's count in one where they have.
            //
            // Unconditional, unlike dict and list below: a program with no
            // set in it cannot reach a `TAG_SET` value, so the arm costs a
            // compare that is never taken, and gating it on a `uses_sets` flag
            // that does not exist would be the cheaper half of the same
            // reasoning.
            let set_bb = state.context.append_basic_block(function, "len_set_dyn");
            let non_set_bb = state.context.append_basic_block(function, "len_not_set_dyn");
            let is_set = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.runtime.tag(),
                    tag_const(state, TAG_SET),
                    "len_is_set",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_set, set_bb, non_set_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(set_bb);
            let set_len = emit_set_length(state, value.runtime)?;
            state
                .builder
                .build_store(len_ptr, set_len)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(non_set_bb);
            if state.uses_dict && state.uses_list {
                let dict_bb = state.context.append_basic_block(function, "len_dict");
                let list_bb = state.context.append_basic_block(function, "len_list");
                let is_dict = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        value.runtime.tag(),
                        tag_const(state, TAG_DICT),
                        "len_is_dict",
                    )
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_conditional_branch(is_dict, dict_bb, list_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(dict_bb);
                let dict_len = emit_dict_length(state, unit, value.runtime)?;
                state
                    .builder
                    .build_store(len_ptr, dict_len)
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(list_bb);
                let list_len = emit_list_length(state, unit, value.runtime)?;
                state
                    .builder
                    .build_store(len_ptr, list_len)
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_dict {
                let dict_len = emit_dict_length(state, unit, value.runtime)?;
                state
                    .builder
                    .build_store(len_ptr, dict_len)
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_list {
                let list_len = emit_list_length(state, unit, value.runtime)?;
                state
                    .builder
                    .build_store(len_ptr, list_len)
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else {
                // Only strings are possible here, and the string branch above
                // already handled them; this path is unreachable at runtime.
                state
                    .builder
                    .build_store(len_ptr, state.i32_type.const_zero())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            }

            state.builder.position_at_end(after_bb);
            state
                .builder
                .build_load(state.i32_type, len_ptr, "len_result_load")
                .map_err(builder_error)?
                .into_int_value()
        }
    };
    state
        .builder
        .build_unsigned_int_to_float(len, state.f64_type, "len_f64")
        .map_err(builder_error)
}

/// `sum(xs)`. `pyib_list_sum` in runtime/containers.c.
pub(crate) fn emit_list_sum<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // The tag comes back through an out-parameter, like `min`/`max`'s: whether
    // the answer is an int depends on every element, which only the scan sees.
    let tag_slot = entry_alloca(state, state.i32_type, "list_sum_tag")?;
    let total = state
        .builder
        .build_call(
            state.rt.get("pyib_list_sum"),
            &[list.payload().into(), tag_slot.into()],
            "list_sum",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_sum returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "list_sum_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(total, tag))
}

/// `min(xs)` / `max(xs)`. `pyib_list_min_max` in runtime/containers.c.
///
/// The winner's tag comes back through an out-parameter rather than the return
/// value: `min` of a list of strings is a string, so the payload alone would be
/// a bare table id.
pub(crate) fn emit_list_min_max<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    want_max: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let tag_slot = entry_alloca(state, state.i32_type, "list_min_max_tag")?;
    let value = state
        .builder
        .build_call(
            state.rt.get("pyib_list_min_max"),
            &[
                list.payload().into(),
                state.context.bool_type().const_int(want_max as u64, false).into(),
                tag_slot.into(),
            ],
            "list_min_max",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_min_max returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "list_min_max_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(value, tag))
}

/// `min(a, b)` / `max(a, b)`, the two-argument form. The winning element's tag
/// is the same property of the winner as the list form's, so it comes back the
/// same way -- through `out_tag`.
pub(crate) fn emit_pair_min_max<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    a: RuntimeValue<'ctx>,
    b: RuntimeValue<'ctx>,
    want_max: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let tag_slot = entry_alloca(state, state.i32_type, "pair_min_max_tag")?;
    let value = state
        .builder
        .build_call(
            state.rt.get("pyib_pair_min_max"),
            &[
                a.payload().into(),
                a.tag().into(),
                b.payload().into(),
                b.tag().into(),
                state.context.bool_type().const_int(want_max as u64, false).into(),
                tag_slot.into(),
            ],
            "pair_min_max",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_pair_min_max returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "pair_min_max_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(value, tag))
}

/// `map(fn, xs)`: call `fn` once per element and collect the results into a
/// fresh list, in order. The callee is a runtime `TAG_FUNCTION` value, so each
/// call dispatches through the same switch `CallValue` uses; if the callee
/// raises, the propagation check sends it onward exactly as a direct call
/// would. The result is a list even when `xs` is a tuple, so `sum(map(...))`
/// composes unchanged.
/// Call a callable held as a value, whichever shape it is: a plain function
/// through the ordinary switch, a closure with its cells handed to
/// `pyib_current_closure` and the switch reading its first element -- the same
/// two steps every closure call site takes. The loops that call a program
/// function per element (`map(fn, xs)`, and `sorted(xs, key=f)`'s keys) share
/// this, because a closure is exactly as reachable in one as in the other.
pub(crate) fn emit_value_call_dispatch<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    callee: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    match callee.known_tag {
        Some(TAG_NUMPY_DTYPE) => emit_numpy_scalar_call(state, instruction, callee.runtime, args, &[]),
        Some(TAG_CLASS) => {
            emit_instantiate_dynamic(state, unit, instruction, callee, args, None)?;
            pop_value(state, unit)
        }
        Some(TAG_CLOSURE) => {
            state
                .builder
                .build_store(state.current_closure_ptr, callee.runtime.payload())
                .map_err(builder_error)?;
            let index =
                emit_list_load_index(state, unit, callee.runtime, state.i32_type.const_zero())?;
            let as_function = StackValueInfo {
                runtime: RuntimeValue::new(index.payload(), tag_const(state, TAG_FUNCTION)),
                known_tag: Some(TAG_FUNCTION),
                ..callee
            };
            emit_dynamic_function_call(state, unit, instruction, as_function, args, None)
        }
        None => emit_call_unknown(state, unit, instruction, callee, args, None),
        _ => emit_dynamic_function_call(state, unit, instruction, callee, args, None),
    }
}

pub(crate) fn emit_map_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    callee: StackValueInfo<'ctx>,
    iterable: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let out = allocate_list(state, unit)?;
    let out_rv = RuntimeValue::new(out, tag_const(state, TAG_LIST));
    let length = emit_list_length(state, unit, iterable)?;

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for map loop"))?;
    let loop_cond = state.context.append_basic_block(function, "map_loop_cond");
    let loop_body = state.context.append_basic_block(function, "map_loop_body");
    let loop_after = state.context.append_basic_block(function, "map_loop_after");

    let index_ptr = entry_alloca(state, state.i32_type, "map_index")?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(loop_cond)
        .map_err(builder_error)?;

    state.builder.position_at_end(loop_cond);
    let index = state
        .builder
        .build_load(state.i32_type, index_ptr, "map_index_load")
        .map_err(builder_error)?
        .into_int_value();
    let in_range = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SLT, index, length, "map_in_range")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(in_range, loop_body, loop_after)
        .map_err(builder_error)?;

    state.builder.position_at_end(loop_body);
    let item = emit_list_load_index(state, unit, iterable, index)?;
    let arg = StackValueInfo {
        runtime: item,
        known_string_id: None,
        known_tag: None,
        known_argparser_id: None,
            known_global_name: None,
    };
    let result = emit_value_call_dispatch(state, unit, instruction, callee, &[arg])?;
    emit_propagation_check(state, unit, instruction)?;
    emit_list_append_value(state, unit, out_rv, result)?;
    let next = state
        .builder
        .build_int_add(index, state.i32_type.const_int(1, false), "map_index_next")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, next)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(loop_cond)
        .map_err(builder_error)?;

    state.builder.position_at_end(loop_after);
    Ok(out_rv)
}
