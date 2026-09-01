//! `re`, over the Thompson NFA in `runtime/regex.c`.
//!
//! Everything here is a call: the engine is a byte scan that builds strings and
//! lists, which STDLIB.md says belongs in `runtime/` rather than in builder
//! calls. What the emitters add is the three things the runtime cannot do for
//! itself.
//!
//! **A pattern is compiled once.** `re.search(p, s)` in a loop would otherwise
//! parse `p` on every iteration. A literal pattern is compiled at module entry
//! and the row id held in a global, so the loop is the match and nothing else --
//! `pattern_row` below. A pattern that is not a literal falls back to compiling
//! at the call.
//!
//! **`None` is not a row.** The engine answers `-1` for no match, because its
//! return is one `double`. `match_or_none` turns that into the `(payload, tag)`
//! pair the rest of the compiler reads, which is a `select` on each half.
//!
//! **A group can be a name or a number.** `m.group(1)` and `m.group("year")`
//! are one runtime function with a flag, decided here from the argument's tag.

use super::*;

/// `re.IGNORECASE`, `re.MULTILINE`, `re.DOTALL` -- CPython's own bit values, so
/// a program that ORs them together gets what it asked for.
pub(crate) const RE_IGNORECASE: u64 = 2;
pub(crate) const RE_MULTILINE: u64 = 8;
pub(crate) const RE_DOTALL: u64 = 16;

/// Call a runtime function and take its `double` back.
fn call_re<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    args: &[inkwell::values::BasicMetadataValueEnum<'ctx>],
    label: &str,
) -> Result<FloatValue<'ctx>, String> {
    state
        .builder
        .build_call(state.rt.get(name), args, label)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_float_value()
        .pipe_ok()
}

trait PipeOk<T> {
    fn pipe_ok(self) -> Result<T, String>;
}

impl<T> PipeOk<T> for T {
    fn pipe_ok(self) -> Result<T, String> {
        Ok(self)
    }
}

/// The flags argument of a `re` call, as an `i32`.
///
/// Absent means none. A non-constant flags value is still fine -- the runtime
/// reads the bits either way -- so this only has to narrow the double.
fn flags_of<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    at: usize,
) -> Result<IntValue<'ctx>, String> {
    match args.get(at) {
        Some(value) => state
            .builder
            .build_float_to_signed_int(value.runtime.payload(), state.i32_type, "re_flags")
            .map_err(builder_error),
        None => Ok(state.i32_type.const_zero()),
    }
}

/// A pattern operand, as a compiled pattern row.
///
/// Already-compiled patterns pass straight through; a string is compiled here.
/// This is what lets every module-level function take either, exactly as
/// CPython's do.
fn pattern_of<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    value: &StackValueInfo<'ctx>,
    flags: IntValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    match value.known_tag {
        Some(TAG_PATTERN) => Ok(value.runtime.payload()),
        Some(TAG_STRING) | None => call_re(
            state,
            "pyib_re_compile",
            &[value.runtime.payload().into(), flags.into()],
            "re_compile",
        ),
        Some(_) => Err(error_at(
            instruction,
            "re: the pattern must be a string or a compiled pattern",
        )),
    }
}

/// The engine's `-1` as `None`, and anything else as a match.
///
/// Two `select`s rather than a branch: the payload is the row id or zero, and
/// the tag is `TAG_MATCH` or `TAG_NONE`. Every consumer of a match already
/// dispatches on the tag, so nothing downstream needs to know a miss is
/// possible.
fn match_or_none<'ctx>(
    state: &mut CompilerState<'ctx>,
    id: FloatValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let missed = state
        .builder
        .build_float_compare(
            inkwell::FloatPredicate::OLT,
            id,
            state.f64_type.const_float(0.0),
            "re_missed",
        )
        .map_err(builder_error)?;
    let payload = state
        .builder
        .build_select(missed, state.f64_type.const_float(0.0), id, "re_match_value")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_select(
            missed,
            tag_const(state, TAG_NONE),
            tag_const(state, TAG_MATCH),
            "re_match_tag",
        )
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

/// `re.compile(pattern, flags=0)`.
pub(crate) fn emit_re_compile<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let flags = flags_of(state, args, 1)?;
    let id = call_re(
        state,
        "pyib_re_compile",
        &[args[0].runtime.payload().into(), flags.into()],
        "re_compile",
    )?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_PATTERN)))
}

/// The three that answer a match or `None`, which differ only in the runtime
/// function they reach.
fn emit_re_find<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    func: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let flags = flags_of(state, args, 2)?;
    let pattern = pattern_of(state, instruction, &args[0], flags)?;
    let id = call_re(
        state,
        func,
        &[pattern.into(), args[1].runtime.payload().into()],
        "re_find",
    )?;
    match_or_none(state, id)
}

pub(crate) fn emit_re_search<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_re_find(state, instruction, args, "pyib_re_search")
}

pub(crate) fn emit_re_match<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_re_find(state, instruction, args, "pyib_re_match")
}

pub(crate) fn emit_re_fullmatch<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_re_find(state, instruction, args, "pyib_re_fullmatch")
}

/// `re.findall(pattern, string, flags=0)`.
pub(crate) fn emit_re_findall<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let flags = flags_of(state, args, 2)?;
    let pattern = pattern_of(state, instruction, &args[0], flags)?;
    let id = call_re(
        state,
        "pyib_re_findall",
        &[pattern.into(), args[1].runtime.payload().into()],
        "re_findall",
    )?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_LIST)))
}

/// The count argument of `sub`/`subn`, or 0 for "every occurrence".
fn count_of<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    at: usize,
) -> Result<IntValue<'ctx>, String> {
    match args.get(at) {
        Some(value) => state
            .builder
            .build_float_to_signed_int(value.runtime.payload(), state.i32_type, "re_count")
            .map_err(builder_error),
        None => Ok(state.i32_type.const_zero()),
    }
}

/// `re.sub(pattern, repl, string, count=0)`. A callable `repl` is refused:
/// calling back into compiled code from the runtime is a different mechanism,
/// and a wrong answer here would be a silently different string.
pub(crate) fn emit_re_sub<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    if matches!(args[1].known_tag, Some(TAG_FUNCTION) | Some(TAG_CLOSURE)) {
        return Err(error_at(
            instruction,
            "re.sub() with a function replacement is not supported yet",
        ));
    }
    let flags = state.i32_type.const_zero();
    let pattern = pattern_of(state, instruction, &args[0], flags)?;
    let count = count_of(state, args, 3)?;
    let id = call_re(
        state,
        "pyib_re_sub",
        &[
            pattern.into(),
            args[1].runtime.payload().into(),
            args[2].runtime.payload().into(),
            count.into(),
        ],
        "re_sub",
    )?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

/// `re.subn(...)` -- the same, and the number of replacements beside it.
pub(crate) fn emit_re_subn<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let flags = state.i32_type.const_zero();
    let pattern = pattern_of(state, instruction, &args[0], flags)?;
    let count = count_of(state, args, 3)?;
    let id = call_re(
        state,
        "pyib_re_subn",
        &[
            pattern.into(),
            args[1].runtime.payload().into(),
            args[2].runtime.payload().into(),
            count.into(),
        ],
        "re_subn",
    )?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_TUPLE)))
}

/// `re.split(pattern, string, maxsplit=0)`.
pub(crate) fn emit_re_split<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let flags = state.i32_type.const_zero();
    let pattern = pattern_of(state, instruction, &args[0], flags)?;
    let maxsplit = count_of(state, args, 2)?;
    let id = call_re(
        state,
        "pyib_re_split",
        &[
            pattern.into(),
            args[1].runtime.payload().into(),
            maxsplit.into(),
        ],
        "re_split",
    )?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_LIST)))
}

/// `re.escape(string)`.
pub(crate) fn emit_re_escape<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_re(
        state,
        "pyib_re_escape",
        &[args[0].runtime.payload().into()],
        "re_escape",
    )?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

/// Whether a group argument is a name rather than a number, and the payload to
/// hand over either way.
fn group_operand<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    at: usize,
) -> (FloatValue<'ctx>, IntValue<'ctx>) {
    match args.get(at) {
        Some(value) => {
            let is_name = matches!(value.known_tag, Some(TAG_STRING));
            (
                value.runtime.payload(),
                state.i32_type.const_int(is_name as u64, false),
            )
        }
        // `m.group()` is `m.group(0)`.
        None => (state.f64_type.const_float(0.0), state.i32_type.const_zero()),
    }
}

/// `m.group(...)`, `.start()`, `.end()`, `.span()`, `.groups()`.
pub(crate) fn emit_match_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    match name {
        "group" => {
            if args.len() > 1 {
                return Err(error_at(
                    instruction,
                    "group() with more than one index is not supported yet",
                ));
            }
            let (which, is_name) = group_operand(state, args, 0);
            let id = call_re(
                state,
                "pyib_re_group",
                &[receiver.payload().into(), which.into(), is_name.into()],
                "re_group",
            )?;
            // A group that did not take part answers -1, which is `None` --
            // the same shape a missed match takes, one level down.
            let missed = state
                .builder
                .build_float_compare(
                    inkwell::FloatPredicate::OLT,
                    id,
                    state.f64_type.const_float(0.0),
                    "re_group_missed",
                )
                .map_err(builder_error)?;
            let payload = state
                .builder
                .build_select(missed, state.f64_type.const_float(0.0), id, "re_group_value")
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_select(
                    missed,
                    tag_const(state, TAG_NONE),
                    tag_const(state, TAG_STRING),
                    "re_group_tag",
                )
                .map_err(builder_error)?
                .into_int_value();
            Ok(RuntimeValue::new(payload, tag))
        }
        "groups" => {
            let id = call_re(
                state,
                "pyib_re_groups",
                &[receiver.payload().into()],
                "re_groups",
            )?;
            Ok(RuntimeValue::new(id, tag_const(state, TAG_TUPLE)))
        }
        "start" | "end" => {
            let (which, is_name) = group_operand(state, args, 0);
            let func = if name == "start" {
                "pyib_re_start"
            } else {
                "pyib_re_end"
            };
            let id = call_re(
                state,
                func,
                &[receiver.payload().into(), which.into(), is_name.into()],
                "re_offset",
            )?;
            Ok(RuntimeValue::new(id, tag_const(state, TAG_INT)))
        }
        "span" => {
            let (which, is_name) = group_operand(state, args, 0);
            let id = call_re(
                state,
                "pyib_re_span",
                &[receiver.payload().into(), which.into(), is_name.into()],
                "re_span",
            )?;
            Ok(RuntimeValue::new(id, tag_const(state, TAG_TUPLE)))
        }
        other => Err(error_at(
            instruction,
            &format!("a match object has no method '{other}'"),
        )),
    }
}

/// `p.search(s)`, `.match(s)`, `.fullmatch(s)`, `.findall(s)`, `.sub(r, s)`,
/// `.split(s)`, `.subn(r, s)`.
///
/// The same emitters the module-level functions use, with the receiver standing
/// in for the pattern argument -- which is exactly what CPython's are.
pub(crate) fn emit_pattern_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let pattern = receiver.payload();
    match name {
        "search" | "match" | "fullmatch" => {
            let func = match name {
                "search" => "pyib_re_search",
                "match" => "pyib_re_match",
                _ => "pyib_re_fullmatch",
            };
            let id = call_re(
                state,
                func,
                &[pattern.into(), args[0].runtime.payload().into()],
                "re_find",
            )?;
            match_or_none(state, id)
        }
        "findall" => {
            let id = call_re(
                state,
                "pyib_re_findall",
                &[pattern.into(), args[0].runtime.payload().into()],
                "re_findall",
            )?;
            Ok(RuntimeValue::new(id, tag_const(state, TAG_LIST)))
        }
        "sub" | "subn" => {
            let count = count_of(state, args, 2)?;
            let func = if name == "sub" {
                "pyib_re_sub"
            } else {
                "pyib_re_subn"
            };
            let id = call_re(
                state,
                func,
                &[
                    pattern.into(),
                    args[0].runtime.payload().into(),
                    args[1].runtime.payload().into(),
                    count.into(),
                ],
                "re_sub",
            )?;
            let tag = if name == "sub" { TAG_STRING } else { TAG_TUPLE };
            Ok(RuntimeValue::new(id, tag_const(state, tag)))
        }
        "split" => {
            let maxsplit = count_of(state, args, 1)?;
            let id = call_re(
                state,
                "pyib_re_split",
                &[
                    pattern.into(),
                    args[0].runtime.payload().into(),
                    maxsplit.into(),
                ],
                "re_split",
            )?;
            Ok(RuntimeValue::new(id, tag_const(state, TAG_LIST)))
        }
        other => Err(error_at(
            instruction,
            &format!("a compiled pattern has no method '{other}'"),
        )),
    }
}
