use super::*;

// String methods call the UTF-8 runtime. Search offsets and bounds count
// Unicode code points; exception handling stays in the compiler.

/// A `while` loop with a caller-supplied condition and body. `emit_counted_loop`
/// only handles a fixed trip count with a step of one; scanning for a separator
/// advances by the separator's length instead.
pub(crate) fn emit_while_loop<'ctx, C, B>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    mut condition: C,
    mut body: B,
) -> Result<(), String>
where
    C: FnMut(&mut CompilerState<'ctx>) -> Result<IntValue<'ctx>, String>,
    B: FnMut(&mut CompilerState<'ctx>) -> Result<(), String>,
{
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| format!("missing current function before {name} loop"))?;
    let cond_bb = state
        .context
        .append_basic_block(function, &format!("{name}_cond"));
    let body_bb = state
        .context
        .append_basic_block(function, &format!("{name}_body"));
    let after_bb = state
        .context
        .append_basic_block(function, &format!("{name}_after"));

    state
        .builder
        .build_unconditional_branch(cond_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(cond_bb);
    let keep_going = condition(state)?;
    state
        .builder
        .build_conditional_branch(keep_going, body_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(body_bb);
    body(state)?;
    if !block_has_terminator(state) {
        state
            .builder
            .build_unconditional_branch(cond_bb)
            .map_err(builder_error)?;
    }
    state.builder.position_at_end(after_bb);
    Ok(())
}

/// Byte at `ptr[index]`.
pub(crate) fn emit_byte_at<'ctx>(
    state: &CompilerState<'ctx>,
    ptr: PointerValue<'ctx>,
    index: IntValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    let slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.context.i8_type(), ptr, &[index], &format!("{name}_slot"))
            .map_err(builder_error)?
    };
    Ok(state
        .builder
        .build_load(state.context.i8_type(), slot, name)
        .map_err(builder_error)?
        .into_int_value())
}

pub(crate) fn emit_byte_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    ptr: PointerValue<'ctx>,
    offset: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    unsafe {
        state
            .builder
            .build_in_bounds_gep(state.context.i8_type(), ptr, &[offset], name)
            .map_err(builder_error)
    }
}

/// Allocate `length + 1` bytes, NUL-terminate at `length`, and register the
/// buffer as a new string. Callers fill the buffer before calling.
pub(crate) fn emit_finish_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    buffer: PointerValue<'ctx>,
    length: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let terminator = emit_byte_ptr(state, buffer, length, "str_terminator")?;
    state
        .builder
        .build_store(terminator, state.context.i8_type().const_zero())
        .map_err(builder_error)?;
    let id = emit_register_string(state, buffer, length)?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

/// `s[start:start + length]` as a fresh heap string.
pub(crate) fn emit_substring<'ctx>(
    state: &mut CompilerState<'ctx>,
    source: PointerValue<'ctx>,
    start: IntValue<'ctx>,
    length: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let size = state
        .builder
        .build_int_add(length, state.i32_type.const_int(1, false), "substr_size")
        .map_err(builder_error)?;
    let buffer = emit_str_alloc(state, size, "substr_alloc")?;
    let from = emit_byte_ptr(state, source, start, "substr_from")?;
    state
        .builder
        .build_call(
            state.memcpy_fn,
            &[buffer.into(), from.into(), length.into()],
            "substr_copy",
        )
        .map_err(builder_error)?;
    emit_finish_string(state, buffer, length)
}

/// The `index`-th *character* of a string, as a fresh one-character string --
/// both `s[i]` and the element `for c in s` yields. `pyib_str_char_at` in
/// runtime/strings.c.
///
/// `index` counts characters, not bytes. It used to count bytes, which cut
/// multi-byte characters apart; the runtime walks UTF-8, with a fast path when
/// the string is all single-byte. The caller has already established that the
/// index is in range, which is what the iterator end bound is for.
pub(crate) fn emit_string_char_at<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_str_char_at"),
            &[value.payload().into(), index.into()],
            "str_char_at",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_char_at returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

/// `s[i]` as a fresh one-character string, with CPython's negative indexing and
/// `IndexError` for anything outside the string.
///
/// A string is a container `BINARY_SUBSCR` has to recognise in its own right.
/// Falling through to the list path read the list tables with a string id,
/// which produced a wrong character rather than an error.
pub(crate) fn emit_string_subscript<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    subject: RuntimeValue<'ctx>,
    index: FloatValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // Characters, not bytes: `s[-1]` counts back from the last character, and
    // the IndexError has to fire over the same range CPython uses.
    let length = emit_string_char_count(state, subject.payload())?;
    // Signed, unlike `float_to_i32`: `fptoui` on a negative index is poison,
    // and `s[-1]` has to survive the conversion to be wrapped below.
    let raw = state
        .builder
        .build_float_to_signed_int(index, state.i32_type, "subscr_str_raw")
        .map_err(builder_error)?;

    // A negative index counts back from the end. Out-of-range stays out of
    // range after the wrap, which is what the bounds check then catches.
    let negative = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SLT,
            raw,
            state.i32_type.const_zero(),
            "subscr_str_negative",
        )
        .map_err(builder_error)?;
    let wrapped = state
        .builder
        .build_int_add(raw, length, "subscr_str_wrapped")
        .map_err(builder_error)?;
    let normalized = state
        .builder
        .build_select(negative, wrapped, raw, "subscr_str_index")
        .map_err(builder_error)?
        .into_int_value();

    emit_index_bounds_check(
        state,
        unit,
        instruction,
        normalized,
        length,
        "string index out of range",
    )?;
    emit_string_char_at(state, subject, normalized)
}

/// The string id of a value, as an `i32` index into the table.
pub(crate) fn emit_string_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    // string table id
    emit_id_index(state, value.payload(), name)
}

/// Call a runtime function whose result is a string id, and tag it.
///
/// Everything below is a thin wrapper of this shape. The bodies these replaced
/// were 60-300 lines of builder calls each; they now live in
/// `runtime/strings.c`, where a `#[test]` can call them directly.
fn emit_rt_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    args: &[inkwell::values::BasicMetadataValueEnum<'ctx>],
    tag: u64,
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_call(state.rt.get(name), args, name)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(value, tag_const(state, tag)))
}

/// Call a runtime predicate, widening the `i1` it returns into a bool value.
fn emit_rt_bool<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    args: &[inkwell::values::BasicMetadataValueEnum<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let raw = state
        .builder
        .build_call(state.rt.get(name), args, name)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_int_value();
    let value = state
        .builder
        .build_unsigned_int_to_float(raw, state.f64_type, "rt_bool_f64")
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(value, tag_const(state, TAG_BOOL)))
}

/// `strip()` / `lstrip()` / `rstrip()`. With no argument this trims ASCII
/// whitespace; with one it trims any character in that string, as CPython does.
fn emit_string_strip<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    trim_left: bool,
    trim_right: bool,
    chars: Option<RuntimeValue<'ctx>>,
) -> Result<RuntimeValue<'ctx>, String> {
    let bool_type = state.context.bool_type();
    let left = bool_type.const_int(trim_left as u64, false);
    let right = bool_type.const_int(trim_right as u64, false);
    match chars {
        Some(chars) => emit_rt_string(
            state,
            "pyib_str_strip_chars",
            &[
                subject.payload().into(),
                chars.payload().into(),
                left.into(),
                right.into(),
            ],
            TAG_STRING,
        ),
        None => emit_rt_string(
            state,
            "pyib_str_strip_ws",
            &[subject.payload().into(), left.into(), right.into()],
            TAG_STRING,
        ),
    }
}

/// Raise at the call site, preserving its active exception handler.
fn require_string_match<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    found: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let absent = state
        .builder
        .build_float_compare(
            FloatPredicate::OEQ,
            found.payload(),
            state.f64_type.const_float(-1.0),
            "find_absent",
        )
        .map_err(builder_error)?;

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for str.index()"))?;
    let absent_bb = state.context.append_basic_block(function, "find_absent_raise");
    let ok_bb = state.context.append_basic_block(function, "find_ok");
    state
        .builder
        .build_conditional_branch(absent, absent_bb, ok_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(absent_bb);
    if state.uses_exceptions {
        emit_raise_builtin(
            state,
            unit,
            instruction,
            EXC_CODE_VALUE,
            "substring not found",
        )?;
    } else {
        // Nothing could catch it, so the program stops here -- silently, the
        // same way `list.remove` of an absent value does.
        state
            .builder
            .build_call(
                state.exit_fn,
                &[state.i32_type.const_int(1, false).into()],
                "find_absent_exit",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
    }

    state.builder.position_at_end(ok_bb);
    Ok(found)
}


/// Explicit separator splitting for internal path helpers. Public string calls
/// use the bounded runtime API and raise empty-separator errors at the call site.
pub(crate) fn emit_string_split<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    subject: RuntimeValue<'ctx>,
    separator: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_call(
            state.rt.get("pyib_str_split"),
            &[subject.payload().into(), separator.payload().into()],
            "str_split",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_split returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(value, tag_const(state, TAG_LIST)))
}

/// `sep.join(items)`. `pyib_str_join` in runtime/strings.c.
///
/// Elements are read as string ids without a tag check, which is what the
/// emitted version did; CPython raises `TypeError`. A non-string element now
/// surfaces as an out-of-range string id from `pyib_id_index` rather than as a
/// silently wrong answer, which is an improvement but still not the right error.
pub(crate) fn emit_string_join<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    separator: RuntimeValue<'ctx>,
    items: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_call(
            state.rt.get("pyib_str_join"),
            &[separator.payload().into(), items.payload().into()],
            "str_join",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_join returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(value, tag_const(state, TAG_STRING)))
}


/// `sub in s`. An `i1`, like the list and dict membership tests.
///
/// The search is `pyib_str_find`, the same one `s.index(sub)` uses. It used to
/// be a *second* implementation: `emit_string_find` built the scan as IR here,
/// a `memcmp` at every offset, while the runtime had its own copy of the same
/// loop. Two implementations of one search is a correctness hazard on its own
/// -- the empty-needle and needle-longer-than-subject edges had to be got
/// right twice -- and it meant `in` could not benefit when the runtime's copy
/// was made to anchor its scan on `memchr`. Deleting the emitted one leaves a
/// single search behind every spelling. Measured on a 4 KB subject whose only
/// hit is at the end, 20k times: 145 ms to 6 ms.
pub(crate) fn emit_string_contains<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let found = emit_rt_string(
        state,
        "pyib_str_find",
        &[subject.payload().into(), needle.payload().into()],
        TAG_INT,
    )?;
    // A miss is -1.0, so any offset at or above zero is a hit. `>=` rather
    // than `!= -1.0` keeps the test true for offset 0, which is where an empty
    // needle and a subject-initial hit both land.
    state
        .builder
        .build_float_compare(
            FloatPredicate::OGE,
            found.payload(),
            state.f64_type.const_zero(),
            "str_contains",
        )
        .map_err(builder_error)
}

/// `s.count(sub)`, served by the C runtime. This thin wrapper exists so the
/// shared string/list dispatch in `calls.rs` can call `count` by name; the
/// direct method path reaches `pyib_str_count` through `emit_rt_string`.
/// Method names that only ever belong to `str`.
pub(crate) fn is_string_method(name: &str) -> bool {
    crate::ir::builtins::has_method(crate::ir::tags::Tag::Str, name)
        && !is_shared_string_method(name)
}

/// Method names `str` shares with `list`. Dispatching on the name alone cannot
/// tell the two receivers apart, so these reach the string path only where the
/// receiver's tag is known to be a string; anywhere else they stay on the list
/// path, which is where a receiver of unknown type has always gone.
pub(crate) fn is_shared_string_method(name: &str) -> bool {
    matches!(name, "count" | "index")
}

/// Reject before a payload can be interpreted as a string handle or converted
/// to an LLVM integer. With handlers, preserve ordinary Python exception flow.
pub(crate) fn require_string_argument<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    valid: IntValue<'ctx>,
    code: u64,
    message: &str,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|b| b.get_parent())
        .ok_or_else(|| error_at(instruction, "no function for string argument check"))?;
    let bad = state
        .context
        .append_basic_block(function, "string_argument_bad");
    let ok = state
        .context
        .append_basic_block(function, "string_argument_ok");
    state
        .builder
        .build_conditional_branch(valid, ok, bad)
        .map_err(builder_error)?;
    state.builder.position_at_end(bad);
    if state.uses_exceptions {
        emit_raise_builtin(state, unit, instruction, code, message)?;
    } else {
        emit_trap(state, &format!("pyib: {message}"))?;
    }
    state.builder.position_at_end(ok);
    Ok(())
}

pub(crate) fn string_argument_has_tag<'ctx>(
    state: &CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    tag: u64,
) -> Result<IntValue<'ctx>, String> {
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag(),
            tag_const(state, tag),
            "string_argument_tag",
        )
        .map_err(builder_error)
}

fn string_integer_argument<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    value: RuntimeValue<'ctx>,
    default: Option<f64>,
) -> Result<FloatValue<'ctx>, String> {
    let int = string_argument_has_tag(state, value, TAG_INT)?;
    let boolean = string_argument_has_tag(state, value, TAG_BOOL)?;
    let mut valid = state
        .builder
        .build_or(int, boolean, "string_integer")
        .map_err(builder_error)?;
    let none = string_argument_has_tag(state, value, TAG_NONE)?;
    if default.is_some() {
        valid = state
            .builder
            .build_or(valid, none, "string_bound")
            .map_err(builder_error)?;
    }
    let message = if default.is_some() {
        "slice indices must be integers or None or have an __index__ method"
    } else {
        "str.expandtabs() tabsize must be an integer"
    };
    require_string_argument(state, unit, instruction, valid, EXC_CODE_TYPE, message)?;
    if let Some(default) = default {
        Ok(state
            .builder
            .build_select(
                none,
                state.f64_type.const_float(default),
                value.payload(),
                "string_bound_default",
            )
            .map_err(builder_error)?
            .into_float_value())
    } else {
        Ok(value.payload())
    }
}

pub(crate) fn require_integer_argument<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    value: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    let integer = string_argument_has_tag(state, value, TAG_INT)?;
    let boolean = string_argument_has_tag(state, value, TAG_BOOL)?;
    let valid = state
        .builder
        .build_or(integer, boolean, "integer_argument")
        .map_err(builder_error)?;
    require_string_argument(
        state,
        unit,
        instruction,
        valid,
        EXC_CODE_TYPE,
        "integer argument required",
    )?;
    Ok(value.payload())
}

fn string_limit_argument<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    value: Option<RuntimeValue<'ctx>>,
) -> Result<IntValue<'ctx>, String> {
    let Some(value) = value else {
        return Ok(state.i32_type.const_int(u32::MAX as u64, false));
    };
    let raw = require_integer_argument(state, unit, instruction, value)?;
    // A native string has fewer than INT32_MAX characters. Larger limits are
    // equivalent, but must be clipped before fptosi to avoid LLVM poison.
    let negative = state
        .builder
        .build_float_compare(
            FloatPredicate::OLT,
            raw,
            state.f64_type.const_zero(),
            "limit_negative",
        )
        .map_err(builder_error)?;
    let large = state
        .builder
        .build_float_compare(
            FloatPredicate::OGT,
            raw,
            state.f64_type.const_float(i32::MAX as f64),
            "limit_large",
        )
        .map_err(builder_error)?;
    let clipped = state
        .builder
        .build_select(
            large,
            state.f64_type.const_float(i32::MAX as f64),
            raw,
            "limit_clipped",
        )
        .map_err(builder_error)?
        .into_float_value();
    let normalized = state
        .builder
        .build_select(
            negative,
            state.f64_type.const_float(-1.0),
            clipped,
            "limit_normalized",
        )
        .map_err(builder_error)?
        .into_float_value();
    state
        .builder
        .build_float_to_signed_int(normalized, state.i32_type, "limit_i32")
        .map_err(builder_error)
}

fn bind_string_arguments<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
    names: &[String],
) -> Result<Vec<StackValueInfo<'ctx>>, String> {
    if names.is_empty() || !matches!(name, "split" | "rsplit") {
        return Ok(args);
    }
    let positional = args.len() - names.len();
    let mut slots = [None, None];
    for (i, arg) in args.iter().take(positional).enumerate() {
        if i >= 2 {
            return Err(error_at(
                instruction,
                "str split takes at most two arguments",
            ));
        }
        slots[i] = Some(*arg);
    }
    for (key, arg) in names.iter().zip(args.iter().skip(positional)) {
        let index = match key.as_str() {
            "sep" => 0,
            "maxsplit" => 1,
            _ => {
                return Err(error_at(
                    instruction,
                    format!("str.{name}() has no keyword '{key}'"),
                ))
            }
        };
        if slots[index].replace(*arg).is_some() {
            return Err(error_at(
                instruction,
                format!("str.{name}() has multiple values for '{key}'"),
            ));
        }
    }
    let default = |value: RuntimeValue<'ctx>| StackValueInfo {
        runtime: value,
        known_tag: None,
        known_string_id: None,
        known_argparser_id: None,
        known_global_name: None,
    };
    Ok(vec![
        slots[0].unwrap_or_else(|| default(none_value(state))),
        slots[1].unwrap_or_else(|| {
            default(RuntimeValue::new(
                state.f64_type.const_float(-1.0),
                tag_const(state, TAG_INT),
            ))
        }),
    ])
}

pub(crate) fn emit_string_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
    kwnames: &[String],
) -> Result<(), String> {
    let args = bind_string_arguments(state, instruction, name, args, kwnames)?;
    let receiver = pop_value(state, unit)?;
    // Guard only concrete builtin numeric positions, after keyword binding.
    // Method dispatch reaches here on its string arm, not for user methods.
    let numeric_positions: &[usize] = match name {
        "find" | "rfind" | "index" | "rindex" | "count" | "startswith" | "endswith" => &[1, 2],
        "split" | "rsplit" => &[1],
        "replace" => &[2],
        "expandtabs" | "zfill" | "center" | "ljust" | "rjust" | "splitlines" => &[0],
        _ => &[],
    };
    for &position in numeric_positions {
        if let Some(arg) = args.get(position) {
            crate::compiler::codegen::refuse_bigint(state, arg.runtime, "string method numeric argument")?;
        }
    }
    let expect = |count: usize| -> Result<(), String> {
        if args.len() == count {
            Ok(())
        } else {
            Err(error_at(
                instruction,
                format!(
                    "str.{name}() expects {count} argument(s), got {}",
                    args.len()
                ),
            ))
        }
    };

    let pattern_split_dispatch =
        name == "split" && crate::compiler::codegen::dispatch::re_types_reachable(state);
    if !pattern_split_dispatch
        && matches!(name, "casefold" | "expandtabs" | "translate" | "isidentifier" | "find" | "rfind" | "rindex" | "count" | "index" | "split" | "rsplit" | "replace")
    {
        let valid = string_argument_has_tag(state, receiver, TAG_STRING)?;
        require_string_argument(state, unit, instruction, valid, EXC_CODE_ATTRIBUTE,
            "string method requires a string receiver")?;
    }

    let result = match name {
        // `s.encode()`: UTF-8 is what a pyib str already holds, so encoding is
        // a copy of its bytes into a `bytes` value. Any other encoding is
        // refused by name; `errors` cannot matter, since a str here never
        // holds a lone surrogate.
        "encode" => {
            let positional = args.len() - kwnames.len();
            if positional > 2 {
                return Err(error_at(instruction, "str.encode() takes at most 2 arguments"));
            }
            let encoding = if positional >= 1 {
                Some(args[0])
            } else {
                kwnames.iter().position(|n| n == "encoding").map(|i| args[positional + i])
            };
            if let Some(encoding) = encoding {
                let text = encoding
                    .known_string_id
                    .or_else(|| const_string_id(state, encoding.runtime.payload()))
                    .map(|id| state.string_values[id].to_ascii_lowercase().replace('_', "-"));
                if !matches!(text.as_deref(), Some("utf-8" | "utf8")) {
                    return Err(error_at(
                        instruction,
                        "str.encode: only a literal \"utf-8\" encoding is supported",
                    ));
                }
            }
            let valid = string_argument_has_tag(state, receiver, TAG_STRING)?;
            require_string_argument(state, unit, instruction, valid, EXC_CODE_ATTRIBUTE,
                "string method requires a string receiver")?;
            let bytes = state
                .builder
                .build_call(state.rt.get("pyib_str_encode_utf8"), &[receiver.payload().into()], "encode")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_str_encode_utf8 returned void".to_owned())?
                .into_float_value();
            RuntimeValue::new(bytes, tag_const(state, TAG_BYTES))
        }
        "startswith" => {
            expect(1)?;
            emit_rt_bool(
                state,
                "pyib_str_startswith",
                &[receiver.payload().into(), args[0].runtime.payload().into()],
            )?
        }
        "endswith" => {
            expect(1)?;
            emit_rt_bool(
                state,
                "pyib_str_endswith",
                &[receiver.payload().into(), args[0].runtime.payload().into()],
            )?
        }
        "removeprefix" | "removesuffix" => {
            expect(1)?;
            // An unsettled value's payload might index another runtime table.
            // Check both tags before passing their payloads to the string API.
            for (value, code, message) in [
                (
                    receiver,
                    EXC_CODE_ATTRIBUTE,
                    format!("str.{name}() requires a string receiver"),
                ),
                (
                    args[0].runtime,
                    EXC_CODE_TYPE,
                    format!("str.{name}() argument must be str"),
                ),
            ] {
                let valid = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        value.tag(),
                        tag_const(state, TAG_STRING),
                        "affix_is_string",
                    )
                    .map_err(builder_error)?;
                let function = state
                    .builder
                    .get_insert_block()
                    .and_then(|block| block.get_parent())
                    .ok_or_else(|| error_at(instruction, "no current function for affix removal"))?;
                let bad = state.context.append_basic_block(function, "affix_bad_type");
                let ok = state.context.append_basic_block(function, "affix_type_ok");
                state
                    .builder
                    .build_conditional_branch(valid, ok, bad)
                    .map_err(builder_error)?;
                state.builder.position_at_end(bad);
                if state.uses_exceptions {
                    emit_raise_builtin(state, unit, instruction, code, &message)?;
                } else {
                    emit_trap(state, &format!("pyib: {message}"))?;
                }
                state.builder.position_at_end(ok);
            }
            emit_rt_string(
                state,
                &format!("pyib_str_{name}"),
                &[receiver.payload().into(), args[0].runtime.payload().into()],
                TAG_STRING,
            )?
        }
        "casefold" | "isidentifier" => {
            expect(0)?;
            emit_rt_string(
                state,
                &format!("pyib_str_{name}"),
                &[receiver.payload().into()],
                if name == "isidentifier" {
                    TAG_BOOL
                } else {
                    TAG_STRING
                },
            )?
        }
        "expandtabs" => {
            if args.len() > 1 {
                return Err(error_at(
                    instruction,
                    "str.expandtabs() takes at most one argument",
                ));
            }
            let size = if let Some(arg) = args.first() {
                string_integer_argument(state, unit, instruction, arg.runtime, None)?
            } else {
                state.f64_type.const_float(8.0)
            };
            let low = state
                .builder
                .build_float_compare(
                    FloatPredicate::OGE,
                    size,
                    state.f64_type.const_float(i32::MIN as f64),
                    "tabsize_min",
                )
                .map_err(builder_error)?;
            let high = state
                .builder
                .build_float_compare(
                    FloatPredicate::OLE,
                    size,
                    state.f64_type.const_float(i32::MAX as f64),
                    "tabsize_max",
                )
                .map_err(builder_error)?;
            let valid = state
                .builder
                .build_and(low, high, "tabsize_fits")
                .map_err(builder_error)?;
            require_string_argument(
                state,
                unit,
                instruction,
                valid,
                EXC_CODE_OVERFLOW,
                "Python int too large to convert to C int",
            )?;
            let size = state
                .builder
                .build_float_to_signed_int(size, state.i32_type, "tabsize_i32")
                .map_err(builder_error)?;
            emit_rt_string(
                state,
                "pyib_str_expandtabs",
                &[receiver.payload().into(), size.into()],
                TAG_STRING,
            )?
        }
        "translate" => {
            expect(1)?;
            emit_rt_string(
                state,
                "pyib_str_translate",
                &[
                    receiver.payload().into(),
                    args[0].runtime.payload().into(),
                    args[0].runtime.tag().into(),
                ],
                TAG_STRING,
            )?
        }
        "lower" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_lower", &[receiver.payload().into()], TAG_STRING)?
        }
        "upper" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_upper", &[receiver.payload().into()], TAG_STRING)?
        }
        // Titlecase, not uppercase, and the runtime has a third table for it:
        // U+01C4 uppercases to itself and titlecases to U+01C5, so `.title()`
        // built on `.upper()` would answer a different character rather than
        // refuse. `.capitalize()` is the same mapping applied once.
        "title" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_title", &[receiver.payload().into()], TAG_STRING)?
        }
        "capitalize" => {
            expect(0)?;
            emit_rt_string(
                state,
                "pyib_str_capitalize",
                &[receiver.payload().into()],
                TAG_STRING,
            )?
        }
        "swapcase" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_swapcase", &[receiver.payload().into()], TAG_STRING)?
        }
        // The `is*` family. Each is one runtime call over the whole string, so
        // the "at least one character" rule and the two that are true for the
        // empty string live there rather than being re-derived per call site.
        "isalpha" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_isalpha", &[receiver.payload().into()], TAG_BOOL)?
        }
        "isdecimal" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_isdecimal", &[receiver.payload().into()], TAG_BOOL)?
        }
        "isdigit" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_isdigit", &[receiver.payload().into()], TAG_BOOL)?
        }
        "isnumeric" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_isnumeric", &[receiver.payload().into()], TAG_BOOL)?
        }
        "isalnum" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_isalnum", &[receiver.payload().into()], TAG_BOOL)?
        }
        "isspace" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_isspace", &[receiver.payload().into()], TAG_BOOL)?
        }
        "islower" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_islower", &[receiver.payload().into()], TAG_BOOL)?
        }
        "isupper" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_isupper", &[receiver.payload().into()], TAG_BOOL)?
        }
        "istitle" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_istitle", &[receiver.payload().into()], TAG_BOOL)?
        }
        "isascii" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_isascii", &[receiver.payload().into()], TAG_BOOL)?
        }
        "isprintable" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_isprintable", &[receiver.payload().into()], TAG_BOOL)?
        }
        "strip" | "lstrip" | "rstrip" => {
            if args.len() > 1 {
                return Err(error_at(
                    instruction,
                    format!("str.{name}() takes at most one argument, got {}", args.len()),
                ));
            }
            let chars = args.first().map(|arg| arg.runtime);
            emit_string_strip(state, receiver, name != "rstrip", name != "lstrip", chars)?
        }
        "split" | "rsplit" => {
            if args.len() > 2 {
                return Err(error_at(
                    instruction,
                    format!("str.{name}() takes at most two arguments"),
                ));
            }
            if !state.uses_list {
                return Err(error_at(instruction, "str split requires list support"));
            }
            if pattern_split_dispatch {
                let separator = args
                    .first()
                    .map(|a| a.runtime)
                    .unwrap_or_else(|| none_value(state));
                let has_sep = state
                    .context
                    .bool_type()
                    .const_int(u64::from(!args.is_empty()), false);
                let has_limit = state
                    .context
                    .bool_type()
                    .const_int(u64::from(args.len() >= 2), false);
                let limit = string_limit_argument(
                    state,
                    unit,
                    instruction,
                    args.get(1).map(|a| a.runtime),
                )?;
                emit_rt_string(
                    state,
                    "pyib_re_or_str_split",
                    &[
                        receiver.payload().into(),
                        receiver.tag().into(),
                        separator.payload().into(),
                        separator.tag().into(),
                        has_sep.into(),
                        limit.into(),
                        has_limit.into(),
                    ],
                    TAG_LIST,
                )?
            } else {
            let separator = args
                .first()
                .map(|a| a.runtime)
                .unwrap_or_else(|| none_value(state));
            let is_none = string_argument_has_tag(state, separator, TAG_NONE)?;
            let is_string = string_argument_has_tag(state, separator, TAG_STRING)?;
            let valid = state
                .builder
                .build_or(is_none, is_string, "split_separator_type")
                .map_err(builder_error)?;
            require_string_argument(
                state,
                unit,
                instruction,
                valid,
                EXC_CODE_TYPE,
                "separator must be str or None",
            )?;
            // None carries payload zero, which need not name a string. Only
            // read its length on the string arm.
            let function = state
                .builder
                .get_insert_block()
                .and_then(|b| b.get_parent())
                .unwrap();
            let check = state
                .context
                .append_basic_block(function, "split_check_separator");
            let ready = state.context.append_basic_block(function, "split_ready");
            state
                .builder
                .build_conditional_branch(is_string, check, ready)
                .map_err(builder_error)?;
            state.builder.position_at_end(check);
            let id = emit_id_index(state, separator.payload(), "split_separator_id")?;
            let length = emit_string_len(state, id)?;
            let nonempty = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::NE,
                    length,
                    state.i32_type.const_zero(),
                    "split_nonempty",
                )
                .map_err(builder_error)?;
            require_string_argument(
                state,
                unit,
                instruction,
                nonempty,
                EXC_CODE_VALUE,
                "empty separator",
            )?;
            state
                .builder
                .build_unconditional_branch(ready)
                .map_err(builder_error)?;
            state.builder.position_at_end(ready);
            let limit =
                string_limit_argument(state, unit, instruction, args.get(1).map(|a| a.runtime))?;
            emit_rt_string(
                state,
                "pyib_str_split_full",
                &[
                    receiver.payload().into(),
                    separator.payload().into(),
                    is_string.into(),
                    limit.into(),
                    state
                        .context
                        .bool_type()
                        .const_int((name == "rsplit") as u64, false)
                        .into(),
                ],
                TAG_LIST,
            )?
            }
        }
        "join" => {
            expect(1)?;
            if !state.uses_list {
                return Err(error_at(
                    instruction,
                    "str.join() needs list support, which this program does not enable",
                ));
            }
            // The runtime join reads a list row. A generator -- `"".join(f(x)
            // for x in xs)`, the commonest shape -- is drained first, since
            // that runs emitted code; anything else that is not already a
            // list (a tuple, set, dict, str, or a value only the runtime can
            // type) is materialised. Handing either payload over as a list
            // id read another table's row.
            let items = emit_iterable_as_list(state, unit, args[0])?;
            emit_protocol_call(state, unit, "pyib_value_join_check", items)?;
            emit_string_join(state, unit, receiver, items)?
        }
        "replace" => {
            if !(2..=3).contains(&args.len()) {
                return Err(error_at(
                    instruction,
                    "str.replace() takes two or three arguments",
                ));
            }
            for arg in args.iter().take(2) {
                let valid = string_argument_has_tag(state, arg.runtime, TAG_STRING)?;
                require_string_argument(
                    state,
                    unit,
                    instruction,
                    valid,
                    EXC_CODE_TYPE,
                    "str.replace arguments must be str",
                )?;
            }
            let limit =
                string_limit_argument(state, unit, instruction, args.get(2).map(|a| a.runtime))?;
            emit_rt_string(
                state,
                "pyib_str_replace_count",
                &[
                    receiver.payload().into(),
                    args[0].runtime.payload().into(),
                    args[1].runtime.payload().into(),
                    limit.into(),
                ],
                TAG_STRING,
            )?
        }
        // partition / rpartition hand the emitter a list id holding three
        // pieces, which is tagged `TAG_TUPLE` -- the tuple and the list share
        // the same row tables, so no tuple-specific machinery exists.
        "partition" => {
            expect(1)?;
            if !state.uses_list {
                return Err(error_at(
                    instruction,
                    "str.partition() needs list support, which this program does not enable",
                ));
            }
            emit_rt_string(
                state,
                "pyib_str_partition",
                &[receiver.payload().into(), args[0].runtime.payload().into()],
                TAG_TUPLE,
            )?
        }
        "rpartition" => {
            expect(1)?;
            if !state.uses_list {
                return Err(error_at(
                    instruction,
                    "str.rpartition() needs list support, which this program does not enable",
                ));
            }
            emit_rt_string(
                state,
                "pyib_str_rpartition",
                &[receiver.payload().into(), args[0].runtime.payload().into()],
                TAG_TUPLE,
            )?
        }
        "zfill" => {
            expect(1)?;
            emit_rt_string(
                state,
                "pyib_str_zfill",
                &[
                    receiver.payload().into(),
                    state
                        .builder
                        .build_float_to_signed_int(args[0].runtime.payload(), state.i32_type, "zfill_width")
                        .map_err(builder_error)?
                        .into(),
                ],
                TAG_STRING,
            )?
        }
        "center" | "ljust" | "rjust" => {
            if args.len() > 2 {
                return Err(error_at(
                    instruction,
                    format!("str.{name}() takes at most two arguments, got {}", args.len()),
                ));
            }
            // The width is an int; the optional second argument is the fill
            // character, passed with a flag rather than a sentinel id.
            let (has_pad, pad_payload) = match args.len() {
                2 => (
                    state.context.bool_type().const_int(1, false),
                    args[1].runtime.payload(),
                ),
                _ => (
                    state.context.bool_type().const_int(0, false),
                    state.f64_type.const_float(0.0),
                ),
            };
            emit_rt_string(
                state,
                &format!("pyib_str_{name}"),
                &[
                    receiver.payload().into(),
                    state
                        .builder
                        .build_float_to_signed_int(args[0].runtime.payload(), state.i32_type, "pad_width")
                        .map_err(builder_error)?
                        .into(),
                    has_pad.into(),
                    pad_payload.into(),
                ],
                TAG_STRING,
            )?
        }
        "splitlines" => {
            if args.len() > 1 {
                return Err(error_at(
                    instruction,
                    format!("str.splitlines() takes at most one argument, got {}", args.len()),
                ));
            }
            if !state.uses_list {
                return Err(error_at(
                    instruction,
                    "str.splitlines() needs list support, which this program does not enable",
                ));
            }
            let keepends = match args.first() {
                Some(arg) => state
                    .builder
                    .build_float_compare(
                        FloatPredicate::ONE,
                        arg.runtime.payload(),
                        state.f64_type.const_float(0.0),
                        "splitlines_keepends",
                    )
                    .map_err(builder_error)?,
                None => state.context.bool_type().const_zero(),
            };
            emit_rt_string(
                state,
                "pyib_str_splitlines",
                &[receiver.payload().into(), keepends.into()],
                TAG_LIST,
            )?
        }
        "find" | "rfind" | "index" | "rindex" | "count" => {
            if !(1..=3).contains(&args.len()) {
                return Err(error_at(
                    instruction,
                    format!("str.{name}() takes one to three arguments"),
                ));
            }
            let needle = args[0].runtime;
            let valid = string_argument_has_tag(state, needle, TAG_STRING)?;
            require_string_argument(
                state,
                unit,
                instruction,
                valid,
                EXC_CODE_TYPE,
                "str search argument must be str",
            )?;
            let mut bounds = [
                state.f64_type.const_zero(),
                state.f64_type.const_float(i32::MAX as f64),
            ];
            for (index, arg) in args.iter().skip(1).enumerate() {
                bounds[index] = string_integer_argument(
                    state,
                    unit,
                    instruction,
                    arg.runtime,
                    Some(if index == 0 { 0.0 } else { i32::MAX as f64 }),
                )?;
            }
            let mode = if name == "count" {
                2
            } else if name.starts_with('r') {
                1
            } else {
                0
            };
            let found = emit_rt_string(
                state,
                "pyib_str_search_range",
                &[
                    receiver.payload().into(),
                    needle.payload().into(),
                    bounds[0].into(),
                    bounds[1].into(),
                    state.i32_type.const_int(mode, false).into(),
                ],
                TAG_INT,
            )?;
            if matches!(name, "index" | "rindex") {
                require_string_match(state, unit, instruction, found)?
            } else {
                found
            }
        }
        _ => {
            return Err(error_at(
                instruction,
                format!("str.{name}() is not supported by native lowering"),
            ));
        }
    };
    push_value(state, unit, result)
}
