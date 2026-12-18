use super::*;

// The `urllib.parse` module.
//
// The parsing and encoding are `runtime/urllib.c`; everything here is the
// boundary, and every emitter is one runtime call with the arguments checked.
//
// What is deliberately absent is recorded at the top of `runtime/urllib.c`:
// `urlsplit`, `urlparse`, `urlunsplit`, `urljoin` and `urldefrag`, which in
// CPython return a `SplitResult` -- indexable *and* attribute-addressable. A
// bare tuple would answer indexing correctly and then fail `.scheme`
// differently from CPython's own error, so they wait for a tag of their own.

/// The safe-set argument a quoter was given: the second positional, the `safe=`
/// keyword, or none. `None` reaches the runtime as payload zero, which is each
/// wrapper's signal to apply its own default.
fn url_safe_argument<'ctx>(
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<inkwell::values::FloatValue<'ctx>, String> {
    if let Some(index) = names.iter().position(|name| name == "safe") {
        return Ok(args[args.len() - names.len() + index].runtime.payload());
    }
    if args.len() > 1 {
        return Ok(args[1].runtime.payload());
    }
    Ok(args[0]
        .runtime
        .payload()
        .get_type()
        .const_zero())
}

/// One runtime call taking `(string_id)` and returning a string id.
fn emit_url_string_call1<'ctx>(
    state: &mut CompilerState<'ctx>,
    function: &str,
    text: &StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let result = state
        .builder
        .build_call(
            state.rt.get(function),
            &[text.runtime.payload().into()],
            "url_result",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{function} returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(result, tag_const(state, TAG_STRING)))
}

/// One runtime call taking `(string_id, string_id)` and returning a string id.
fn emit_url_string_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    function: &str,
    text: &StackValueInfo<'ctx>,
    extra: inkwell::values::FloatValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let result = state
        .builder
        .build_call(
            state.rt.get(function),
            &[text.runtime.payload().into(), extra.into()],
            "url_result",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{function} returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(result, tag_const(state, TAG_STRING)))
}

/// `urllib.parse.quote(string, safe='/')`.
pub(crate) fn emit_url_quote<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let safe = url_safe_argument(args, names)?;
    emit_url_string_call(state, "pyib_url_quote", &args[0], safe)
}

/// `urllib.parse.quote_plus(string, safe='')`.
pub(crate) fn emit_url_quote_plus<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let safe = url_safe_argument(args, names)?;
    emit_url_string_call(state, "pyib_url_quote_plus", &args[0], safe)
}

/// `urllib.parse.unquote(string)`.
pub(crate) fn emit_url_unquote<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_url_string_call1(state, "pyib_url_unquote", &args[0])
}

/// `urllib.parse.unquote_plus(string)`.
pub(crate) fn emit_url_unquote_plus<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    emit_url_string_call1(state, "pyib_url_unquote_plus", &args[0])
}

/// The `keep_blank_values` flag `parse_qs` and `parse_qsl` take, as the second
/// positional or the keyword; absent means false, which is CPython's default.
fn url_keep_blank_values<'ctx>(
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<inkwell::values::FloatValue<'ctx>, String> {
    if let Some(index) = names.iter().position(|name| name == "keep_blank_values") {
        return Ok(args[args.len() - names.len() + index].runtime.payload());
    }
    if args.len() > 1 {
        return Ok(args[1].runtime.payload());
    }
    Ok(args[0]
        .runtime
        .payload()
        .get_type()
        .const_zero())
}

/// `urllib.parse.parse_qsl(qs, keep_blank_values=False)`: a list of pairs.
pub(crate) fn emit_url_parse_qsl<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let keep = url_keep_blank_values(args, names)?;
    let pairs = state
        .builder
        .build_call(
            state.rt.get("pyib_url_parse_qsl"),
            &[args[0].runtime.payload().into(), keep.into()],
            "url_pairs",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_url_parse_qsl returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(pairs, tag_const(state, TAG_LIST)))
}

/// `urllib.parse.parse_qs(qs, keep_blank_values=False)`: a dict of lists.
pub(crate) fn emit_url_parse_qs<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    _instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let keep = url_keep_blank_values(args, names)?;
    let mapping = state
        .builder
        .build_call(
            state.rt.get("pyib_url_parse_qs"),
            &[args[0].runtime.payload().into(), keep.into()],
            "url_query",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_url_parse_qs returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(mapping, tag_const(state, TAG_DICT)))
}

/// `urllib.parse.urlencode(query)`: a dict or a sequence of pairs.
///
/// A dict goes through `.items()` first so the runtime sees one shape. A bare
/// string is refused here rather than at run time: CPython raises
/// `TypeError("not a valid non-string sequence or mapping object")`, and the
/// refusal names `urlencode` where a trap would not.
pub(crate) fn emit_url_encode<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    _names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    let items = match args[0].known_tag {
        Some(TAG_DICT) => {
            let pairs = state
                .builder
                .build_call(
                    state.rt.get("pyib_dict_items"),
                    &[args[0].runtime.payload().into()],
                    "url_query_items",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_dict_items returned void".to_owned())?
                .into_float_value();
            pairs
        }
        Some(TAG_STRING) | Some(TAG_WFILE) | Some(TAG_FILE) => {
            return Err(error_at(
                instruction,
                "urlencode() needs a dict or a sequence of pairs",
            ))
        }
        // An unknown tag may still be a list; the runtime traps on anything
        // that is not, which keeps `urlencode(list(build_pairs()))` working.
        _ => args[0].runtime.payload(),
    };
    let encoded = state
        .builder
        .build_call(
            state.rt.get("pyib_url_encode_pairs"),
            &[items.into()],
            "url_encoded",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_url_encode_pairs returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(encoded, tag_const(state, TAG_STRING)))
}
