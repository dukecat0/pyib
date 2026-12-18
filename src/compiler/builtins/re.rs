//! `re`, over the Thompson NFA in `runtime/regex.c`.
//!
//! Everything here is a call: the engine is a byte scan that builds strings and
//! lists, which DESIGN.md#standard-library says belongs in `runtime/` rather than in builder
//! calls. What the emitters add is the three things the runtime cannot do for
//! itself.
//!
//! **Compiled patterns pass through.** String patterns are compiled at the call;
//! there is no persistent literal-pattern cache. Pattern and Match rows are
//! traced and recycled by the runtime collector, including retained strings.
//!
//! **`None` is not a row.** The engine answers `-1` for no match, because its
//! return is one `double`. `match_or_none` turns that into the `(payload, tag)`
//! pair the rest of the compiler reads, which is a `select` on each half.
//!
//! **A group can be a name or a number.** `m.group(1)` and `m.group("year")`
//! are one runtime function with a flag, decided here from the argument's tag.

use super::*;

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

/// A text operand of a `re` call -- a pattern source, a subject or a
/// replacement -- as the string id the engine reads.
///
/// The engine matches `str` only, so a `bytes` operand is refused by name: at
/// compile time when the tag says so, and at run time when the tag is unknown.
/// It used to go through as if its list id were a string id, which is how
/// `re.match(b'a', 'a')` printed `0.0` where CPython raises TypeError. Mixing
/// the two is a TypeError in CPython, and matching bytes against bytes is a
/// domain pyib does not have; both stop here rather than answer.
fn text_operand<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    value: &StackValueInfo<'ctx>,
    role: &str,
) -> Result<FloatValue<'ctx>, String> {
    let message = format!("re: a bytes {role} is not supported; pyib's re matches str only");
    match value.known_tag {
        Some(TAG_BYTES) => return Err(error_at(instruction, &message)),
        None => {
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| error_at(instruction, "no function for a re call"))?;
            let is_bytes = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.runtime.tag(),
                    tag_const(state, TAG_BYTES),
                    "re_operand_is_bytes",
                )
                .map_err(builder_error)?;
            let bytes_bb = state.context.append_basic_block(function, "re_operand_bytes");
            let ok_bb = state.context.append_basic_block(function, "re_operand_text");
            state
                .builder
                .build_conditional_branch(is_bytes, bytes_bb, ok_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(bytes_bb);
            emit_trap(state, &format!("pyib: {message}"))?;
            state.builder.position_at_end(ok_bb);
        }
        Some(_) => {}
    }
    Ok(value.runtime.payload())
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
        Some(TAG_STRING) | Some(TAG_BYTES) | None => {
            let source = text_operand(state, instruction, value, "pattern")?;
            call_re(state, "pyib_re_compile", &[source.into(), flags.into()], "re_compile")
        }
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
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let flags = flags_of(state, args, 1)?;
    let id = pattern_of(state, instruction, &args[0], flags)?;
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
    let subject = text_operand(state, instruction, &args[1], "subject")?;
    let id = call_re(state, func, &[pattern.into(), subject.into()], "re_find")?;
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
    let subject = text_operand(state, instruction, &args[1], "subject")?;
    let id = call_re(state, "pyib_re_findall", &[pattern.into(), subject.into()], "re_findall")?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_LIST)))
}

/// The count argument of `sub`/`subn`, or 0 for "every occurrence".
fn count_of<'ctx>(
    state: &mut CompilerState<'ctx>,
    args: &[StackValueInfo<'ctx>],
    at: usize,
) -> Result<IntValue<'ctx>, String> {
    match args.get(at) {
        Some(value) => {
            crate::compiler::codegen::refuse_bigint(state, value.runtime, "regex count/maxsplit")?;
            state
                .builder
                .build_float_to_signed_int(value.runtime.payload(), state.i32_type, "re_count")
                .map_err(builder_error)
        },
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
    let repl = text_operand(state, instruction, &args[1], "replacement")?;
    let subject = text_operand(state, instruction, &args[2], "subject")?;
    let id = call_re(
        state,
        "pyib_re_sub",
        &[pattern.into(), repl.into(), subject.into(), count.into()],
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
    let repl = text_operand(state, instruction, &args[1], "replacement")?;
    let subject = text_operand(state, instruction, &args[2], "subject")?;
    let id = call_re(
        state,
        "pyib_re_subn",
        &[pattern.into(), repl.into(), subject.into(), count.into()],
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
    let subject = text_operand(state, instruction, &args[1], "subject")?;
    let id = call_re(
        state,
        "pyib_re_split",
        &[pattern.into(), subject.into(), maxsplit.into()],
        "re_split",
    )?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_LIST)))
}

/// `re.escape(string)`.
pub(crate) fn emit_re_escape<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let text = text_operand(state, instruction, &args[0], "argument")?;
    let id = call_re(
        state,
        "pyib_re_escape",
        &[text.into()],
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
) -> Result<(FloatValue<'ctx>, IntValue<'ctx>), String> {
    Ok(match args.get(at) {
        Some(value) => {
            crate::compiler::codegen::refuse_bigint(state, value.runtime, "regex group index")?;
            let is_name = matches!(value.known_tag, Some(TAG_STRING));
            (
                value.runtime.payload(),
                state.i32_type.const_int(is_name as u64, false),
            )
        }
        // `m.group()` is `m.group(0)`.
        None => (state.f64_type.const_float(0.0), state.i32_type.const_zero()),
    })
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
            let (which, is_name) = group_operand(state, args, 0)?;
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
            let (which, is_name) = group_operand(state, args, 0)?;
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
            let (which, is_name) = group_operand(state, args, 0)?;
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
            let subject = text_operand(state, instruction, &args[0], "subject")?;
            let id = call_re(state, func, &[pattern.into(), subject.into()], "re_find")?;
            match_or_none(state, id)
        }
        "findall" => {
            let subject = text_operand(state, instruction, &args[0], "subject")?;
            let id = call_re(state, "pyib_re_findall", &[pattern.into(), subject.into()], "re_findall")?;
            Ok(RuntimeValue::new(id, tag_const(state, TAG_LIST)))
        }
        "sub" | "subn" => {
            let count = count_of(state, args, 2)?;
            let func = if name == "sub" {
                "pyib_re_sub"
            } else {
                "pyib_re_subn"
            };
            let repl = text_operand(state, instruction, &args[0], "replacement")?;
            let subject = text_operand(state, instruction, &args[1], "subject")?;
            let id = call_re(
                state,
                func,
                &[pattern.into(), repl.into(), subject.into(), count.into()],
                "re_sub",
            )?;
            let tag = if name == "sub" { TAG_STRING } else { TAG_TUPLE };
            Ok(RuntimeValue::new(id, tag_const(state, tag)))
        }
        "split" => {
            let maxsplit = count_of(state, args, 1)?;
            let subject = text_operand(state, instruction, &args[0], "subject")?;
            let id = call_re(
                state,
                "pyib_re_split",
                &[pattern.into(), subject.into(), maxsplit.into()],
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
