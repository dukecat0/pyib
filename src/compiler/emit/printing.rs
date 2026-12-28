use super::*;

/// Emit a `print(...)` call: values separated by a single space, one trailing
/// newline, matching CPython's default `sep=' '` / `end='\n'`.
/// `print(*args, sep=..., end=...)`.
///
/// `sep` and `end` are runtime *values*, not compile-time text: Python lets a
/// program compute either, and printing one goes through the same value printer
/// every argument does, so a computed separator costs nothing extra. `None`
/// means the default -- a space between arguments and a newline after the last
/// -- which is what a call that named neither keyword gets.
pub(crate) fn emit_print_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    sep: Option<RuntimeValue<'ctx>>,
    end: Option<RuntimeValue<'ctx>>,
) -> Result<(), String> {
    let after = if state.uses_exceptions {
        let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
            .ok_or("print outside function")?;
        Some(state.context.append_basic_block(function, "print_after"))
    } else { None };
    for (index, arg) in args.iter().enumerate() {
        if index > 0 {
            match sep {
                Some(sep) => emit_print_value_call(state, sep, false)?,
                None => {
                    let space = state
                        .builder
                        .build_global_string_ptr(" ", "print_sep")
                        .map_err(builder_error)?;
                    state
                        .builder
                        .build_call(
                            state.printf_fn,
                            &[space.as_pointer_value().into()],
                            "print_sep_call",
                        )
                        .map_err(builder_error)?;
                }
            }
        }
        // Top level uses str() semantics, so strings print unquoted (repr = 0).
        emit_print_value_call(state, arg.runtime, false)?;
        if let Some(after) = after {
            let function = after.get_parent().unwrap();
            let next = state.context.append_basic_block(function, "print_next");
            let exc_ptr = emit_exec_field_ptr(state, ExecField::ExcType)?;
            let code = state.builder.build_load(state.i32_type, exc_ptr, "print_exception")
                .map_err(builder_error)?.into_int_value();
            let failed = state.builder.build_int_compare(inkwell::IntPredicate::NE, code,
                state.i32_type.const_zero(), "print_failed").map_err(builder_error)?;
            state.builder.build_conditional_branch(failed, after, next).map_err(builder_error)?;
            state.builder.position_at_end(next);
        }
    }
    if let Some(end) = end {
        emit_print_value_call(state, end, false)?;
    } else {
        let newline = state
            .builder
            .build_global_string_ptr("\n", "print_end")
            .map_err(builder_error)?;
        state
            .builder
            .build_call(
                state.printf_fn,
                &[newline.as_pointer_value().into()],
                "print_end_call",
            )
            .map_err(builder_error)?;
    }
    if let Some(after) = after {
        state.builder.build_unconditional_branch(after).map_err(builder_error)?;
        state.builder.position_at_end(after);
    }
    Ok(())
}

/// The text a constant enum member renders as, or `None` when the value is
/// not a compile-time `TAG_ENUM` immediate.
///
/// `print(Color.RED)` is `Color.RED` (str) and `<Color.RED: 1>` (repr). The
/// runtime printer has no case for `TAG_ENUM` yet — an enum member is a folded
/// immediate, so its payload is a constant double carrying the packed id, and
/// the text can be built here rather than in C. A member whose payload reached
/// runtime (stored through a variable) still falls through to the printer,
/// which renders it as its packed number; that gap closes when the runtime
/// gains the member tables.
pub(crate) fn folded_enum_text(
    state: &CompilerState<'_>,
    value: RuntimeValue<'_>,
    repr: bool,
) -> Option<String> {
    if value.tag().get_zero_extended_constant() != Some(TAG_ENUM) {
        return None;
    }
    let (payload, _) = value.payload().get_constant()?;
    let packed = payload as u64;
    let class_idx = packed >> 16;
    let low = packed & 0xFFFF;
    let (_, info) = state
        .classes
        .iter()
        .find(|(_, info)| info.index == class_idx)?;
    let class_simple = info_index_class_name(state, class_idx);
    // A folded combination (`P.R | P.W`): the low half is the *mask*, marked
    // by bit 15 (the same packing the runtime printer reads). Measured
    // against CPython 3.12: str is `P.R|W` -- or the bare number for IntFlag,
    // or the constructor call for the empty combination -- and repr is
    // `<P.R|W: 3>` / `<P: 0>`.
    if low & 0x8000 != 0 {
        let mask = low & 0x7FFF;
        let is_intflag =
            matches!(info.enum_kind, Some(crate::compiler::EnumKind::IntFlag));
        let names: Vec<String> = info
            .enum_members
            .iter()
            .filter_map(|m| match &m.value {
                serde_json::Value::Number(n) => {
                    let v = n.as_u64()?;
                    ((mask & v) == v && v != 0 && v.is_power_of_two())
                        .then(|| m.name.clone())
                }
                _ => None,
            })
            .collect();
        let any = !names.is_empty();
        if !repr {
            if is_intflag {
                return Some(mask.to_string());
            }
            if !any {
                return Some(format!("{class_simple}(0)"));
            }
            return Some(format!("{class_simple}.{}", names.join("|")));
        }
        if any {
            return Some(format!("<{}.{}: {}>", class_simple, names.join("|"), mask));
        }
        return Some(format!("<{}: {}>", class_simple, mask));
    }
    let member = info.enum_members.get(low as usize)?;
    let class_simple = info_index_class_name(state, class_idx);
    // DESIGN.md#enums Stage 3: `str()` differs by base class. An `IntEnum`/`StrEnum`
    // member renders as its *value* (`1`, `a`) because `ReprEnum` inherits the
    // mixin's `__str__`; a plain `Enum` member renders as `Color.RED`. repr
    // keeps the angle-bracket form for every kind.
    if !repr {
        if matches!(
            info.enum_kind,
            Some(crate::compiler::EnumKind::Int | crate::compiler::EnumKind::Str)
        ) {
            return Some(match &member.value {
                serde_json::Value::Number(n) => n.to_string(),
                serde_json::Value::String(s) => s.clone(),
                serde_json::Value::Bool(true) => "True".to_owned(),
                serde_json::Value::Bool(false) => "False".to_owned(),
                serde_json::Value::Null => "None".to_owned(),
                _ => "?".to_owned(),
            });
        }
        return Some(format!("{}.{}", class_simple, member.name));
    }
    let value_str = match &member.value {
        serde_json::Value::Number(n) => n.to_string(),
        serde_json::Value::String(s) => format!("'{}'", s),
        serde_json::Value::Bool(true) => "True".to_owned(),
        serde_json::Value::Bool(false) => "False".to_owned(),
        serde_json::Value::Null => "None".to_owned(),
        _ => "?".to_owned(),
    };
    Some(format!("<{}.{}: {}>", class_simple, member.name, value_str))
}

/// The simple name of the class with this runtime id.
fn info_index_class_name(state: &CompilerState<'_>, index: u64) -> String {
    state
        .classes
        .iter()
        .find(|(_, info)| info.index == index)
        .map(|(qual, _)| qual.rsplit(':').next().unwrap_or(qual).to_owned())
        .unwrap_or_default()
}

/// Call the runtime printer for one value. `repr` selects repr() semantics
/// (quoted strings), which CPython uses for container elements.
///
/// The printer itself is `runtime/print.c`. It recurses into elements at
/// runtime, which is the only way to render a nested container whose element
/// tags are runtime values -- emitting that dispatch inline would not
/// terminate.
pub(crate) fn emit_print_value_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    repr: bool,
) -> Result<(), String> {
    // Stage 1 of `DESIGN.md#enums`: a constant enum member folds to its text here,
    // because the runtime printer has no `TAG_ENUM` arm. See
    // `folded_enum_text` for the boundary of what folds.
    if let Some(text) = folded_enum_text(state, value, false) {
        let ptr = state
            .builder
            .build_global_string_ptr(&text, "enum_print_str")
            .map_err(builder_error)?
            .as_pointer_value();
        let str_id = state
            .builder
            .build_call(
                state.rt.get("pyib_str_new"),
                &[
                    ptr.into(),
                    state.i32_type.const_int(text.len() as u64, false).into(),
                ],
                "enum_print_str_id",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_str_new returned void".to_owned())?
            .into_float_value();
        let str_val = RuntimeValue::new(str_id, tag_const(state, TAG_STRING));
        // The constructed text is already the final representation, so print
        // it without quoting regardless of the caller's repr flag.
        state
            .builder
            .build_call(
                state.print_value_fn,
                &[
                    str_val.payload().into(),
                    str_val.tag().into(),
                    state.i32_type.const_int(0, false).into(),
                ],
                "print_enum_str",
            )
            .map_err(builder_error)?;
        return Ok(());
    }
    state
        .builder
        .build_call(
            state.print_value_fn,
            &[
                value.payload().into(),
                value.tag().into(),
                state.i32_type.const_int(repr as u64, false).into(),
            ],
            "print_value_call",
        )
        .map_err(builder_error)?;
    Ok(())
}

/// Build a `UnitState` for emitting outside any Python code unit -- the
/// `os.environ` setup in `env_builtins.rs` is what is left needing it, now that
/// the print and equality helpers are C.
///
/// Only the list/dict/string id table pointers are real; the operand stack and
/// local slots are never used, so those get fresh throwaway allocas.
pub(crate) fn helper_unit_state<'ctx>(state: &CompilerState<'ctx>) -> Result<UnitState<'ctx>, String> {
    helper_unit_state_sized(state, state.stack_type, state.tag_stack_type)
}

/// `helper_unit_state` with an operand stack of the given array types.
pub(crate) fn helper_unit_state_sized<'ctx>(
    state: &CompilerState<'ctx>,
    stack_type: ArrayType<'ctx>,
    tag_stack_type: ArrayType<'ctx>,
) -> Result<UnitState<'ctx>, String> {
    Ok(UnitState {
        stack_ptr: entry_alloca(state, stack_type, "print_stack")?,
        tag_stack_ptr: entry_alloca(state, tag_stack_type, "print_stack_tags")?,
        sp_ptr: entry_alloca(state, state.i32_type, "print_sp")?,
        stack_type,
        tag_stack_type,
        list_value_ptrs_ptr: state.list_value_ptrs_ptr,
        list_tag_ptrs_ptr: state.list_tag_ptrs_ptr,
        list_lengths_ptr: state.list_lengths_ptr,
        dict_key_values_ptr: state.dict_key_values_ptr,
        dict_key_tags_ptr: state.dict_key_tags_ptr,
        dict_values_ptr: state.dict_values_ptr,
        dict_value_tags_ptr: state.dict_value_tags_ptr,
        dict_lengths_ptr: state.dict_lengths_ptr,
        object_class_ptr: state.object_class_ptr,
        object_attrs_ptr: state.object_attrs_ptr,
        unit_name: String::new(),
        module: "__main__".to_owned(),
        call_targets: Vec::new(),
        known_string_stack: Vec::new(),
        known_tag_stack: Vec::new(),
        known_argparser_id_stack: Vec::new(),
        known_global_name_stack: Vec::new(),
        integer_ops: HashSet::new(),
        slice_slots: HashMap::new(),
        none_stack: Vec::new(),
        known_slice_stack: Vec::new(),
        exc_table: Vec::new(),
        exc_landing_pads: HashMap::new(),
        exc_handler_info: HashMap::new(),
    })
}

/// Id of the interned constant for an already-computed fold result, or `None`
/// when that exact string was never collected into the table.
///
/// `collect_string_constants` scans the constant pool before any unit is
/// compiled, and `emit_string_table_init` freezes the table at that size, so a
/// fold is only legal for combinations it already reserved. It cannot see every
/// string a fold can produce -- a `None` substitution, for instance, renders via
/// the reserved "None" constant and yields a combination that appears nowhere in
/// the pool. Callers must fall back to building the string on the heap.
pub(crate) fn interned_fold_id(state: &CompilerState<'_>, combined: &str) -> Option<usize> {
    state.string_ids.get(combined).copied()
}

/// The constant string a `lhs + rhs` fold would produce, when both sides are
/// compile-time constants.
pub(crate) fn const_concat_text(
    state: &CompilerState<'_>,
    lhs: StackValueInfo<'_>,
    rhs: StackValueInfo<'_>,
) -> Option<String> {
    let lhs_id = lhs
        .known_string_id
        .or_else(|| const_string_id(state, lhs.runtime.payload()))?;
    let rhs_id = rhs
        .known_string_id
        .or_else(|| const_string_id(state, rhs.runtime.payload()))?;
    Some(format!(
        "{}{}",
        state.string_values[lhs_id], state.string_values[rhs_id]
    ))
}

/// One conversion in a `%` template: the conversion character and, where the
/// conversion takes one, the precision the template named.
#[derive(Clone, Debug)]
struct PercentSpec {
    conversion: char,
    precision: Option<usize>,
    alt: bool,
    key: Option<String>,
}

/// A `%` template split into literal pieces and conversions -- the percent
/// counterpart of `split_format_template`, with CPython's rule that `%%` is a
/// literal percent rather than a conversion.
enum PercentPiece {
    Literal(String),
    Placeholder(PercentSpec),
}

/// Split a `%`-format template into its pieces.
///
/// What is supported is what ordinary code writes: the `s r d i u f F c`
/// conversions, `%%`, and a `.`-precision on the fixed-point forms. Flags and
/// a field width (`%-8s`, `%05.2f`) are CPython's next tier and are refused
/// with a message naming which, per the rule that a refusal beats a subtly
/// different answer -- a width pyib ignored would misrender, not fail.
fn split_percent_template(template: &str) -> Result<Vec<PercentPiece>, String> {
    const REFUSED_CONVERSIONS: &str = "eEgGa";
    let mut pieces = Vec::new();
    let mut literal = String::new();
    let mut chars = template.chars().peekable();
    while let Some(c) = chars.next() {
        if c != '%' {
            literal.push(c);
            continue;
        }
        match chars.next() {
            Some('%') => literal.push('%'),
            Some(mut first) => {
                let key = if first == '(' {
                    let mut name = String::new();
                    let mut closed = false;
                    while let Some(ch) = chars.next() {
                        if ch == ')' {
                            closed = true;
                            break;
                        }
                        name.push(ch);
                    }
                    if !closed {
                        return Err("incomplete format key".to_owned());
                    }
                    match chars.next() {
                        Some(next) => first = next,
                        None => return Err("incomplete format".to_owned()),
                    }
                    Some(name)
                } else {
                    None
                };
                let alt = first == '#';
                if alt {
                    match chars.next() {
                        Some(next) => first = next,
                        None => return Err("format string ends with a lone '%#'".to_owned()),
                    }
                }
                // Whatever follows the `%` (and optional `#`) is either the
                // conversion itself, a `.precision`, or a flag/width -- and pyib
                // supports the first two only, so other flags or width digits
                // are refused with the shape named rather than ignored.
                if "-+ #0123456789*".contains(first) {
                    return Err(format!(
                        "'%{first}' -- flags and field width in '%' formatting are not supported"
                    ));
                }
                let precision = if first == '.' {
                    let mut digits = String::new();
                    while let Some(&digit) = chars.peek() {
                        if digit.is_ascii_digit() {
                            digits.push(digit);
                            chars.next();
                        } else {
                            break;
                        }
                    }
                    // CPython reads `%.f` as precision zero, not as a refusal.
                    Some(digits.parse::<usize>().unwrap_or(0))
                } else {
                    None
                };
                let conversion = if first == '.' {
                    match chars.next() {
                        Some(conversion) => conversion,
                        None => {
                            return Err("format string ends with a lone '%'".to_owned());
                        }
                    }
                } else {
                    first
                };
                if precision.is_some() && !matches!(conversion, 'f' | 'F') {
                    return Err(format!(
                        "precision on '%{conversion}' is not supported"
                    ));
                }
                if REFUSED_CONVERSIONS.contains(conversion) {
                    return Err(format!(
                        "'%{conversion}' is not a supported conversion"
                    ));
                }
                if !matches!(conversion, 's' | 'r' | 'd' | 'i' | 'u' | 'f' | 'F' | 'c' | 'x' | 'X' | 'o') {
                    return Err(format!(
                        "'%{conversion}' is not a conversion CPython defines"
                    ));
                }
                if alt && !matches!(conversion, 'x' | 'X' | 'o') {
                    return Err(format!(
                        "'%#{conversion}' -- alternate form is only supported for x, X, o"
                    ));
                }
                // The literal accumulated before the `%` precedes the
                // placeholder it belongs to, so it goes out first.
                if !literal.is_empty() {
                    pieces.push(PercentPiece::Literal(std::mem::take(&mut literal)));
                }
                pieces.push(PercentPiece::Placeholder(PercentSpec {
                    conversion,
                    precision,
                    alt,
                    key,
                }));
            }
            None => return Err("format string ends with a lone '%'".to_owned()),
        }
    }
    if !literal.is_empty() {
        pieces.push(PercentPiece::Literal(literal));
    }
    Ok(pieces)
}

/// The string a `%` conversion renders one argument into, ready to interleave
/// with the template's literal pieces.
fn emit_percent_arg<'ctx>(
    state: &mut CompilerState<'ctx>,
    spec: &PercentSpec,
    arg: StackValueInfo<'ctx>,
) -> Result<StackValueInfo<'ctx>, String> {
    let string_info = |runtime: RuntimeValue<'ctx>| StackValueInfo {
        runtime,
        known_tag: Some(TAG_STRING),
        known_string_id: None,
        known_argparser_id: None,
        known_global_name: None,
    };
    match spec.conversion {
        // `str(x)` of a string is x -- the argument goes through unchanged,
        // which keeps a constant argument's id for the fold below.
        's' if known_tag_of(arg) == Some(TAG_STRING) => Ok(arg),
        's' => {
            let text = emit_to_string(state, arg)?;
            Ok(string_info(text))
        }
        // `repr(x)`, through the same dispatch the printer uses.
        'r' => {
            let id = state
                .builder
                .build_call(
                    state.rt.get("pyib_repr_of"),
                    &[arg.runtime.payload().into(), arg.runtime.tag().into()],
                    "percent_repr",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_repr_of returned void".to_owned())?
                .into_float_value();
            Ok(string_info(RuntimeValue::new(id, tag_const(state, TAG_STRING))))
        }
        'x' | 'X' | 'o' => {
            let conv = state.i32_type.const_int(spec.conversion as u64, false);
            let alt = state.i32_type.const_int(u64::from(spec.alt), false);
            let id = state
                .builder
                .build_call(
                    state.rt.get("pyib_str_percent_radix"),
                    &[
                        arg.runtime.payload().into(),
                        arg.runtime.tag().into(),
                        conv.into(),
                        alt.into(),
                    ],
                    "percent_radix",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_str_percent_radix returned void".to_owned())?
                .into_float_value();
            Ok(string_info(RuntimeValue::new(id, tag_const(state, TAG_STRING))))
        }
        'd' | 'i' | 'u' => {
            let id = state
                .builder
                .build_call(
                    state.rt.get("pyib_str_percent_int"),
                    &[arg.runtime.payload().into()],
                    "percent_int",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_str_percent_int returned void".to_owned())?
                .into_float_value();
            Ok(string_info(RuntimeValue::new(id, tag_const(state, TAG_STRING))))
        }
        'f' | 'F' => {
            let precision = state
                .i32_type
                .const_int(spec.precision.unwrap_or(6) as u64, false);
            let id = state
                .builder
                .build_call(
                    state.rt.get("pyib_str_percent_fixed"),
                    &[arg.runtime.payload().into(), precision.into()],
                    "percent_fixed",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_str_percent_fixed returned void".to_owned())?
                .into_float_value();
            Ok(string_info(RuntimeValue::new(id, tag_const(state, TAG_STRING))))
        }
        // CPython renders an int as `chr(int)` and accepts a one-character
        // string as itself. The string shape is a runtime fact -- the count is
        // checked, and anything longer stops the program rather than rendering
        // something else. The character form is `chr()`, whose value and
        // limitations are the builtin's own.
        'c' => {
            if known_tag_of(arg) == Some(TAG_STRING) {
                let count = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_str_char_count"),
                        &[arg.runtime.payload().into()],
                        "percent_c_count",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_str_char_count returned void".to_owned())?
                    .into_int_value();
                let function = state
                    .builder
                    .get_insert_block()
                    .and_then(|block| block.get_parent())
                    .ok_or_else(|| "no current function for a '%c' conversion".to_owned())?;
                let long_bb = state.context.append_basic_block(function, "percent_c_long");
                let ok_bb = state.context.append_basic_block(function, "percent_c_ok");
                let is_one = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        count,
                        state.i32_type.const_int(1, false),
                        "percent_c_is_one",
                    )
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_conditional_branch(is_one, ok_bb, long_bb)
                    .map_err(builder_error)?;
                state.builder.position_at_end(long_bb);
                emit_trap(state, "pyib: '%c' of a string with more than one character")?;
                state.builder.position_at_end(ok_bb);
                Ok(arg)
            } else {
                let id = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_str_chr"),
                        &[arg.runtime.payload().into()],
                        "percent_chr",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_str_chr returned void".to_owned())?
                    .into_float_value();
                Ok(string_info(RuntimeValue::new(id, tag_const(state, TAG_STRING))))
            }
        }
        other => Err(format!("'%{other}' has no converter here")),
    }
}

/// Raise the TypeError CPython raises when a `%` template and its argument
/// tuple disagree about the count. Mirrors the numeric-parse raise: built in
/// the branch, transferred by the caller after. Which message is CPython's
/// depends on whether the tuple came up short or long, so that is selected at
/// runtime from the two interned texts.
fn emit_percent_arity_raise<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    len: IntValue<'ctx>,
    count: IntValue<'ctx>,
) -> Result<(), String> {
    if !state.uses_exceptions {
        emit_trap(state, "pyib: '%' argument count does not match its placeholders")?;
        return Ok(());
    }
    let short = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLT,
            len,
            count,
            "percent_args_short",
        )
        .map_err(builder_error)?;
    let not_enough = string_id(state, "not enough arguments for format string")? as f64;
    let not_all =
        string_id(state, "not all arguments converted during string formatting")? as f64;
    let text = state
        .builder
        .build_select(
            short,
            state.f64_type.const_float(not_enough),
            state.f64_type.const_float(not_all),
            "percent_arity_message",
        )
        .map_err(builder_error)?
        .into_float_value();
    let code = state.i32_type.const_int(EXC_CODE_TYPE, false);
    let instance = emit_construct_exception(
        state,
        unit,
        code,
        &[StackValueInfo {
            runtime: RuntimeValue::new(text, tag_const(state, TAG_STRING)),
            known_tag: Some(TAG_STRING),
            known_string_id: None,
            known_argparser_id: None,
            known_global_name: None,
        }],
    )?;
    let instance_id = emit_id_index(state, instance.payload(), "percent_arity_instance")?;
    store_raised(state, code, instance_id)?;
    emit_raise_transfer(state, unit, instruction)
}

/// The tuple form of a `%` format: `count` elements read out of the tuple, one
/// per placeholder, after a runtime check that the counts agree -- CPython's
/// `"%s %s" % (1,)` is a TypeError, and so is `"%s" % (1, 2)`.
fn emit_percent_tuple_args<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    tuple: RuntimeValue<'ctx>,
    count: usize,
) -> Result<Vec<StackValueInfo<'ctx>>, String> {
    let len = emit_list_length(state, unit, tuple)?;
    let count_value = state.i32_type.const_int(count as u64, false);
    let mismatch = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            len,
            count_value,
            "percent_args_count",
        )
        .map_err(builder_error)?;
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "no current function for a '%' format".to_owned())?;
    let bad_bb = state.context.append_basic_block(function, "percent_args_bad");
    let ok_bb = state.context.append_basic_block(function, "percent_args_ok");
    state
        .builder
        .build_conditional_branch(mismatch, bad_bb, ok_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(bad_bb);
    emit_percent_arity_raise(state, unit, instruction, len, count_value)?;
    state.builder.position_at_end(ok_bb);

    let mut args = Vec::with_capacity(count);
    for index in 0..count {
        let index_value = state.i32_type.const_int(index as u64, false);
        let element = emit_list_load_index(state, unit, tuple, index_value)?;
        args.push(StackValueInfo {
            runtime: element,
            known_tag: None,
            known_string_id: None,
            known_argparser_id: None,
            known_global_name: None,
        });
    }
    Ok(args)
}

/// The right-hand side of a `%` format whose tag did not settle: CPython
/// unpacks a tuple and takes anything else as the single argument, and that is
/// a runtime fact here. The tuple branch checks the count the way
/// `emit_percent_tuple_args` does; the single branch is only legal with one
/// placeholder, which is all the caller asks it for.
fn emit_percent_arg_dispatch<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    arg: StackValueInfo<'ctx>,
    count: usize,
) -> Result<Vec<StackValueInfo<'ctx>>, String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "no current function for a '%' format".to_owned())?;
    let is_tuple = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            arg.runtime.tag(),
            tag_const(state, TAG_TUPLE),
            "percent_rhs_is_tuple",
        )
        .map_err(builder_error)?;
    let tuple_bb = state.context.append_basic_block(function, "percent_rhs_tuple");
    let single_bb = state.context.append_basic_block(function, "percent_rhs_single");
    let after_bb = state.context.append_basic_block(function, "percent_rhs_after");
    state
        .builder
        .build_conditional_branch(is_tuple, tuple_bb, single_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(tuple_bb);
    let tuple_args = emit_percent_tuple_args(state, unit, instruction, arg.runtime, count)?;
    // The unpacked elements cross the join through allocas, one payload and
    // one tag each -- the same shape the subscript dispatch joins on.
    let slots: Vec<(PointerValue<'ctx>, PointerValue<'ctx>)> = (0..count)
        .map(|index| {
            Ok((
                entry_alloca(state, state.f64_type, &format!("percent_arg{index}"))?,
                entry_alloca(state, state.i32_type, &format!("percent_arg{index}_tag"))?,
            ))
        })
        .collect::<Result<Vec<_>, String>>()?;
    for (arg, (payload, tag)) in tuple_args.iter().zip(&slots) {
        state
            .builder
            .build_store(*payload, arg.runtime.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(*tag, arg.runtime.tag())
            .map_err(builder_error)?;
    }
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(single_bb);
    if count == 1 {
        state
            .builder
            .build_store(slots[0].0, arg.runtime.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(slots[0].1, arg.runtime.tag())
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    } else {
        // CPython raises for a non-tuple on the right of a multi-placeholder
        // format; every reachable message here is "not enough arguments".
        emit_percent_arity_raise(
            state,
            unit,
            instruction,
            state.i32_type.const_int(1, false),
            state.i32_type.const_int(count as u64, false),
        )?;
        // The raise transferred control away, so the join is reached only from
        // the tuple branch.
        state.builder.position_at_end(after_bb);
        return Ok(args_from_slots(state, &slots)?);
    }

    state.builder.position_at_end(after_bb);
    args_from_slots(state, &slots)
}

/// Read the dispatch's joined arguments back out of their slots.
fn args_from_slots<'ctx>(
    state: &CompilerState<'ctx>,
    slots: &[(PointerValue<'ctx>, PointerValue<'ctx>)],
) -> Result<Vec<StackValueInfo<'ctx>>, String> {
    let mut args = Vec::with_capacity(slots.len());
    for (payload, tag) in slots {
        let payload = state
            .builder
            .build_load(state.f64_type, *payload, "percent_arg_value")
            .map_err(builder_error)?
            .into_float_value();
        let tag = state
            .builder
            .build_load(state.i32_type, *tag, "percent_arg_tag")
            .map_err(builder_error)?
            .into_int_value();
        args.push(StackValueInfo {
            runtime: RuntimeValue::new(payload, tag),
            known_tag: None,
            known_string_id: None,
            known_argparser_id: None,
            known_global_name: None,
        });
    }
    Ok(args)
}

/// `"%..." % args`, CPython's percent formatting.
///
/// The template is a compile-time constant, split here into literal pieces and
/// conversions; the pieces interleave with each argument converted per its
/// conversion (`str`, `repr`, the integer form, the fixed-point form or
/// `chr`), and the whole is concatenated by `emit_string_parts`, which folds
/// when every piece turned out constant.
///
/// The argument side follows CPython's shape: a tuple is unpacked, one element
/// per placeholder with the counts checked at runtime; a list is *one*
/// argument, not a sequence of them; any other value is the single argument.
pub(crate) fn emit_percent_string_format<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    template: StackValueInfo<'ctx>,
    arg: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let Some(template_id) = template
        .known_string_id
        .or_else(|| const_string_id(state, template.runtime.payload()))
    else {
        return Err("format template must be a known string constant".to_owned());
    };
    let template_text = state.string_values[template_id].clone();
    let pieces = split_percent_template(&template_text)?;
    let specs: Vec<&PercentSpec> = pieces
        .iter()
        .filter_map(|piece| match piece {
            PercentPiece::Placeholder(spec) => Some(spec),
            PercentPiece::Literal(_) => None,
        })
        .collect();
    if specs.is_empty() {
        return Err("format template has no placeholders for its arguments".to_owned());
    }
    let count = specs.len();
    let has_mapping = specs.iter().any(|spec| spec.key.is_some());
    let has_positional = specs.iter().any(|spec| spec.key.is_none());
    if has_mapping && has_positional {
        return Err("mixing mapping keys ('%(name)s') and positional placeholders is not supported".to_owned());
    }

    let args: Vec<StackValueInfo<'ctx>> = if has_mapping {
        if let Some(tag) = known_tag_of(arg) {
            if tag != TAG_DICT {
                return Err("format requires a mapping".to_owned());
            }
        }
        let mut fetched = Vec::with_capacity(count);
        for spec in &specs {
            let key_text = spec.key.as_deref().unwrap();
            let key_val = literal_string_info(state, key_text)?;
            let value = emit_protocol_getitem(state, unit, arg.runtime, key_val.runtime)?;
            emit_propagation_check(state, unit, instruction)?;
            fetched.push(StackValueInfo {
                runtime: value,
                known_tag: None,
                known_string_id: None,
                known_argparser_id: None,
                known_global_name: None,
            });
        }
        fetched
    } else {
        match known_tag_of(arg) {
            Some(TAG_TUPLE) => {
                emit_percent_tuple_args(state, unit, instruction, arg.runtime, count)?
            }
            Some(_) => {
                if count != 1 {
                    return Err(format!(
                        "format template has {count} placeholders but the argument is not a tuple"
                    ));
                }
                vec![arg]
            }
            None => emit_percent_arg_dispatch(state, unit, instruction, arg, count)?,
        }
    };

    let mut parts: Vec<StackValueInfo<'ctx>> = Vec::with_capacity(pieces.len() + count);
    let mut arg_index = 0;
    for piece in &pieces {
        match piece {
            PercentPiece::Literal(text) => parts.push(literal_string_info(state, text)?),
            PercentPiece::Placeholder(spec) => {
                let converted = emit_percent_arg(state, spec, args[arg_index])?;
                parts.push(converted);
                arg_index += 1;
            }
        }
    }
    emit_string_parts(state, parts)
}

pub(crate) fn emit_string_format<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    template: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let Some(template_id) = template
        .known_string_id
        .or_else(|| const_string_id(state, template.runtime.payload()))
    else {
        return Err(error_at(
            instruction,
            "format template must be a known string constant",
        ));
    };
    let template_text = state.string_values[template_id].clone();
    let pieces =
        split_format_template(&template_text).map_err(|message| error_at(instruction, message))?;
    if pieces.len() - 1 != args.len() {
        return Err(error_at(
            instruction,
            format!(
                "format template has {} placeholder(s) but {} argument(s)",
                pieces.len() - 1,
                args.len()
            ),
        ));
    }

    // Every argument a compile-time constant lets the whole template fold to
    // one constant -- but only if that exact combination was interned up front
    // (`interned_fold_id`). A miss is a fallback rather than an error: the heap
    // path below builds the same string.
    let arg_texts: Option<Vec<&str>> = args
        .iter()
        .map(|arg| {
            let id = arg
                .known_string_id
                .or_else(|| const_string_id(state, arg.runtime.payload()))?;
            Some(state.string_values[id].as_str())
        })
        .collect();
    if let Some(texts) = arg_texts {
        let mut combined = pieces[0].clone();
        for (index, text) in texts.iter().enumerate() {
            combined.push_str(text);
            combined.push_str(&pieces[index + 1]);
        }
        if let Some(id) = interned_fold_id(state, &combined) {
            return runtime_string_value(state, id);
        }
    }

    // At least one argument is only known at runtime. Build the string on the
    // heap from the same interleaving `emit_string_parts` gives an f-string:
    // each literal piece becomes a fresh heap string, the arguments sit between
    // them (each converted with `str()`), and the whole is concatenated left
    // to right.
    let mut parts: Vec<StackValueInfo<'ctx>> = Vec::with_capacity(pieces.len() + args.len());
    for (index, piece) in pieces.iter().enumerate() {
        parts.push(literal_string_info(state, piece)?);
        if index < args.len() {
            parts.push(args[index]);
        }
    }
    emit_string_parts(state, parts)
}

/// Split a `str.format` template into its literal pieces, one more than the
/// number of `{}` placeholders. `{{` and `}}` unescape to a literal brace, the
/// way CPython's mini-language writes one.
///
/// The shapes `format` refuses are rejected here with a message naming which:
/// a positional `{0}` and a named `{name}` are separate features pyib does not
/// implement, and a lone `{` or `}` cannot be a placeholder.
fn split_format_template(template: &str) -> Result<Vec<String>, String> {
    let bytes = template.as_bytes();
    let mut pieces = Vec::new();
    let mut literal_start = 0;
    let mut index = 0;
    while index < bytes.len() {
        if bytes[index] == b'{' {
            if index + 1 < bytes.len() && bytes[index + 1] == b'{' {
                index += 2;
                continue;
            }
            let mut end = index + 1;
            while end < bytes.len() && bytes[end] != b'}' {
                end += 1;
            }
            if end >= bytes.len() {
                return Err("format template has a single '{'".to_owned());
            }
            let field = &template[index + 1..end];
            if !field.is_empty() {
                let named = field.chars().any(|c| !c.is_ascii_digit());
                let kind = if named { "named field" } else { "positional index" };
                return Err(format!("format {kind} '{{{field}}}' is not supported"));
            }
            pieces.push(unescape_format_literal(&template[literal_start..index]));
            index = end + 1;
            literal_start = index;
        } else if bytes[index] == b'}' {
            if index + 1 < bytes.len() && bytes[index + 1] == b'}' {
                index += 2;
                continue;
            }
            return Err("format template has a single '}'".to_owned());
        } else {
            index += 1;
        }
    }
    pieces.push(unescape_format_literal(&template[literal_start..]));
    Ok(pieces)
}

/// A literal span of a format template: `{{` and `}}` collapse to a single
/// brace. The span is only ever sliced between placeholders, so every `{{` or
/// `}}` inside it is an escape rather than a boundary.
fn unescape_format_literal(text: &str) -> String {
    text.replace("{{", "{").replace("}}", "}")
}

/// The `format` checks `can_emit` has to run before emission: the template
/// parses, and the placeholder count matches the argument count. Emission
/// errors are fatal on the IR path rather than a fallback, so the two share one
/// validator instead of letting a template `can_emit` accepted reach
/// `emit_string_format` and fail there.
pub(crate) fn check_format_template(template: &str, argc: usize) -> Result<(), String> {
    let pieces = split_format_template(template)?;
    if pieces.len() - 1 == argc {
        Ok(())
    } else {
        Err(format!(
            "format template has {} placeholder(s) but {} argument(s)",
            pieces.len() - 1,
            argc
        ))
    }
}

/// Validate the constant subset implemented by f-string formatting. Runtime
/// specs are refused before codegen: silently treating one as an empty spec was
/// the original wrong answer.
pub(crate) fn validate_fstring_spec(spec: &str) -> Result<(), String> {
    if !spec.is_ascii() {
        return Err("non-ASCII f-string format specs are not supported".to_owned());
    }
    let bytes = spec.as_bytes();
    if bytes.is_empty() {
        return Ok(());
    }
    let mut index = 0;
    if bytes.len() >= 2 && matches!(bytes[1], b'<' | b'>' | b'^') {
        index = 2;
    } else if matches!(bytes[0], b'<' | b'>' | b'^') {
        index = 1;
    }
    if index < bytes.len() && matches!(bytes[index], b'+' | b'-') {
        index += 1;
    }
    let width_start = index;
    while index < bytes.len() && bytes[index].is_ascii_digit() {
        index += 1;
    }
    let has_width = index != width_start;
    let zero_padding = bytes.get(width_start) == Some(&b'0');
    let mut has_grouping = false;
    if index < bytes.len() && bytes[index] == b',' {
        has_grouping = true;
        index += 1;
    }
    let mut has_precision = false;
    if index < bytes.len() && bytes[index] == b'.' {
        has_precision = true;
        index += 1;
        let precision_start = index;
        while index < bytes.len() && bytes[index].is_ascii_digit() {
            index += 1;
        }
        if precision_start == index {
            return Err("f-string format precision needs digits".to_owned());
        }
    }
    let kind = if index < bytes.len() {
        let kind = bytes[index];
        index += 1;
        Some(kind)
    } else {
        None
    };
    if index != bytes.len() {
        return Err(format!("unsupported f-string format spec '{spec}'"));
    }
    match kind {
        None => {
            if has_precision {
                return Err(format!("unsupported f-string format spec '{spec}'"));
            }
        }
        Some(b'f') | Some(b'%') => {}
        Some(b'd') | Some(b'x') | Some(b'X') | Some(b'o') | Some(b'b') => {
            if has_precision {
                return Err(format!("unsupported f-string format spec '{spec}'"));
            }
        }
        Some(_) => return Err(format!("unsupported f-string format spec '{spec}'")),
    }
    if has_grouping && matches!(kind, Some(b'x' | b'X' | b'o' | b'b')) {
        return Err(format!("unsupported f-string format spec '{spec}'"));
    }
    if has_grouping && zero_padding {
        return Err("zero padding with f-string digit grouping is not supported".to_owned());
    }
    if !has_width && kind.is_none() && !has_grouping && !has_precision {
        return Err(format!("unsupported f-string format spec '{spec}'"));
    }
    Ok(())
}

/// A literal segment of a format template as a `StackValueInfo` whose runtime
/// value is a fresh heap string. Template pieces are not interned constants --
/// only the whole template is -- so they cross to the runtime as pointers to
/// module globals, the same way `emit_format_substitute` ships its halves.
fn literal_string_info<'ctx>(
    state: &mut CompilerState<'ctx>,
    text: &str,
) -> Result<StackValueInfo<'ctx>, String> {
    let ptr = state
        .builder
        .build_global_string_ptr(text, "fmt_literal")
        .map_err(builder_error)?
        .as_pointer_value();
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_str_new"),
            &[
                ptr.into(),
                state
                    .i32_type
                    .const_int(text.len() as u64, false)
                    .into(),
            ],
            "fmt_literal_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_new returned void".to_owned())?
        .into_float_value();
    Ok(StackValueInfo {
        runtime: RuntimeValue::new(id, tag_const(state, TAG_STRING)),
        known_string_id: None,
        known_tag: Some(TAG_STRING),
        known_argparser_id: None,
            known_global_name: None,
    })
}

pub(crate) fn push_string_id<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    id: usize,
) -> Result<(), String> {
    push_value(state, unit, runtime_string_value(state, id)?)
}

pub(crate) fn runtime_string_value<'ctx>(
    state: &CompilerState<'ctx>,
    id: usize,
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(RuntimeValue::new(state.f64_type.const_float(id as f64), tag_const(state, TAG_STRING)))
}

pub(crate) fn string_id(state: &CompilerState<'_>, value: &str) -> Result<usize, String> {
    state
        .string_ids
        .get(value)
        .copied()
        .ok_or_else(|| format!("string value '{value}' is missing from string table"))
}

pub(crate) fn const_string_id(state: &CompilerState<'_>, value: FloatValue<'_>) -> Option<usize> {
    let (raw, _) = value.get_constant()?;
    if raw < 0.0 || raw.fract() != 0.0 {
        return None;
    }
    let id = raw as usize;
    (id < state.string_values.len()).then_some(id)
}

pub(crate) fn is_const_string_tag(_state: &CompilerState<'_>, tag: IntValue<'_>) -> bool {
    tag.get_zero_extended_constant() == Some(TAG_STRING)
}
