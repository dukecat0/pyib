use super::*;

// String methods over the heap string table (`heap_strings.rs`).
//
// Every method here is emitted inline rather than as a shared LLVM function:
// the string tables are module globals, so the code can live anywhere, and none
// of these sit in a recursive path the way `pyib_print_value` does.
//
// Lengths are byte counts and comparisons are on raw bytes, so all of this is
// ASCII-correct only -- consistent with `len()` and `pyib_string_cmp`.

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

/// `haystack[at .. at + needle_len] == needle`, assuming the caller has already
/// bounds-checked `at`.
pub(crate) fn emit_bytes_match<'ctx>(
    state: &CompilerState<'ctx>,
    haystack: PointerValue<'ctx>,
    at: IntValue<'ctx>,
    needle: PointerValue<'ctx>,
    needle_len: IntValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    let from = emit_byte_ptr(state, haystack, at, &format!("{name}_from"))?;
    let cmp = state
        .builder
        .build_call(
            state.memcmp_fn,
            &[from.into(), needle.into(), needle_len.into()],
            &format!("{name}_memcmp"),
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "memcmp returned void".to_owned())?
        .into_int_value();
    state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            cmp,
            state.i32_type.const_zero(),
            name,
        )
        .map_err(builder_error)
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

/// `s.index(sub)` and `s.rindex(sub)`: the offset of an occurrence, or
/// `ValueError` when there is none.
///
/// `search` is the runtime scan to use — `pyib_str_find` for `index`,
/// `pyib_str_rfind` for `rindex`. Both report a miss the same way, as -1, and
/// CPython raises the same message for either, so the two methods differ by
/// nothing but that name. Raising stays here because it needs the unit's
/// handler and the instruction's location, neither of which the runtime has.
pub(crate) fn emit_string_index_of<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    search: &str,
    subject: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let found = emit_rt_string(
        state,
        search,
        &[subject.payload().into(), needle.payload().into()],
        TAG_INT,
    )?;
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


/// `s.split(sep)`. `pyib_str_split` in runtime/strings.c, which returns the
/// list of pieces as a payload.
///
/// It was the last string method left in the emitter, and only because it
/// builds a list; the list tables moved to the runtime, so the reason is gone.
/// The two divergences from CPython -- no whitespace-splitting form, and `[s]`
/// for an empty separator rather than `ValueError` -- moved with it and are
/// documented at the definition.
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

/// `s.split()` -- no separator, so runs of whitespace break the string and the
/// empty pieces are dropped, exactly as CPython has it. The one form
/// `word_count` in Codon's benchmark suite needs.
pub(crate) fn emit_string_split_whitespace<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    subject: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_call(
            state.rt.get("pyib_str_split_whitespace"),
            &[subject.payload().into()],
            "str_split_ws",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_split_whitespace returned void".to_owned())?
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
pub(crate) fn emit_string_count<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    emit_rt_string(
        state,
        "pyib_str_count",
        &[subject.payload().into(), needle.payload().into()],
        TAG_INT,
    )
}


/// Method names that only ever belong to `str`.
pub(crate) fn is_string_method(name: &str) -> bool {
    matches!(
        name,
        "startswith"
            | "endswith"
            | "lower"
            | "upper"
            | "strip"
            | "lstrip"
            | "rstrip"
            | "split"
            | "join"
            | "replace"
            | "partition"
            | "rpartition"
            | "zfill"
            | "center"
            | "ljust"
            | "rjust"
            | "splitlines"
            | "rsplit"
            | "find"
            | "rfind"
            | "rindex"
            | "removeprefix"
            | "removesuffix"
            | "expandtabs"
            | "casefold"
            | "translate"
            | "isidentifier"
    )
}

/// Method names `str` shares with `list`. Dispatching on the name alone cannot
/// tell the two receivers apart, so these reach the string path only where the
/// receiver's tag is known to be a string; anywhere else they stay on the list
/// path, which is where a receiver of unknown type has always gone.
pub(crate) fn is_shared_string_method(name: &str) -> bool {
    matches!(name, "count" | "index")
}

pub(crate) fn emit_string_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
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

    let result = match name {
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
        // Full case folding, and a fourth table again rather than `.lower()`:
        // `ß` lowercases to itself and folds to `ss`, which is the whole reason
        // `casefold` exists as a separate method.
        "casefold" => {
            expect(0)?;
            emit_rt_string(state, "pyib_str_casefold", &[receiver.payload().into()], TAG_STRING)?
        }
        // The `is*` family. Each is one runtime call over the whole string, so
        // the "at least one character" rule and the two that are true for the
        // empty string live there rather than being re-derived per call site.
        // `isidentifier` is the twelfth and reads two generated tables of its
        // own -- XID_Start and XID_Continue -- because it is a grammar rather
        // than a character class, and its answer depends on position.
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
        "isidentifier" => {
            expect(0)?;
            emit_rt_string(
                state,
                "pyib_str_isidentifier",
                &[receiver.payload().into()],
                TAG_BOOL,
            )?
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
        "split" => {
            if args.len() > 1 {
                return Err(error_at(
                    instruction,
                    "str.split() takes at most one argument".to_owned(),
                ));
            }
            if !state.uses_list {
                return Err(error_at(
                    instruction,
                    "str.split() needs list support, which this program does not enable",
                ));
            }
            match args.first() {
                // The whitespace form: runs of any whitespace, empty pieces
                // dropped -- `" a b ".split()` is `["a", "b"]` where
                // `split(" ")` keeps the empties.
                None => emit_string_split_whitespace(state, unit, receiver)?,
                Some(arg) => emit_string_split(state, unit, receiver, arg.runtime)?,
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
            emit_string_join(state, unit, receiver, args[0].runtime)?
        }
        "replace" => {
            expect(2)?;
            emit_rt_string(
                state,
                "pyib_str_replace",
                &[
                    receiver.payload().into(),
                    args[0].runtime.payload().into(),
                    args[1].runtime.payload().into(),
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
        "rsplit" => {
            expect(1)?;
            if !state.uses_list {
                return Err(error_at(
                    instruction,
                    "str.rsplit() needs list support, which this program does not enable",
                ));
            }
            emit_rt_string(
                state,
                "pyib_str_rsplit",
                &[receiver.payload().into(), args[0].runtime.payload().into()],
                TAG_LIST,
            )?
        }
        // CPython also takes optional `start`/`end` bounds; `expect` rejects
        // those rather than ignoring them.
        "count" => {
            expect(1)?;
            emit_rt_string(
                state,
                "pyib_str_count",
                &[receiver.payload().into(), args[0].runtime.payload().into()],
                TAG_INT,
            )?
        }
        "index" => {
            expect(1)?;
            emit_string_index_of(
                state,
                unit,
                instruction,
                "pyib_str_find",
                receiver,
                args[0].runtime,
            )?
        }
        // `find` and `rfind` report a miss as -1 rather than raising, which is
        // the whole of what separates them from `index` and `rindex`.
        "find" | "rfind" => {
            expect(1)?;
            emit_rt_string(
                state,
                match name {
                    "find" => "pyib_str_find",
                    _ => "pyib_str_rfind",
                },
                &[receiver.payload().into(), args[0].runtime.payload().into()],
                TAG_INT,
            )?
        }
        "rindex" => {
            expect(1)?;
            emit_string_index_of(
                state,
                unit,
                instruction,
                "pyib_str_rfind",
                receiver,
                args[0].runtime,
            )?
        }
        "removeprefix" | "removesuffix" => {
            expect(1)?;
            emit_rt_string(
                state,
                match name {
                    "removeprefix" => "pyib_str_removeprefix",
                    _ => "pyib_str_removesuffix",
                },
                &[receiver.payload().into(), args[0].runtime.payload().into()],
                TAG_STRING,
            )?
        }
        // The table is a dict the program already holds, so this needs dict
        // support the way `partition` needs list support -- and a program
        // reaching here without it would be calling into columns the module
        // never emitted.
        "translate" => {
            expect(1)?;
            if !state.uses_dict {
                return Err(error_at(
                    instruction,
                    "str.translate() needs dict support, which this program does not enable",
                ));
            }
            emit_rt_string(
                state,
                "pyib_str_translate",
                &[receiver.payload().into(), args[0].runtime.payload().into()],
                TAG_STRING,
            )?
        }
        // `expandtabs()` and `expandtabs(n)`. The default is 8 and it is
        // spelled here rather than in the runtime, because the runtime takes
        // the width it is given and a default that lived in two places would
        // be a default that can disagree with itself.
        "expandtabs" => {
            if args.len() > 1 {
                return Err(error_at(
                    instruction,
                    format!("str.expandtabs() takes at most one argument, got {}", args.len()),
                ));
            }
            let tabsize = match args.first() {
                Some(arg) => state
                    .builder
                    .build_float_to_signed_int(arg.runtime.payload(), state.i32_type, "tabsize")
                    .map_err(builder_error)?,
                None => state.i32_type.const_int(8, false),
            };
            emit_rt_string(
                state,
                "pyib_str_expandtabs",
                &[receiver.payload().into(), tabsize.into()],
                TAG_STRING,
            )?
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
