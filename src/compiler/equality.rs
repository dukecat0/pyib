use super::*;

// `==` on containers is *structural* in Python: `[1, 2] == [1, 2]` is true for
// two distinct lists, and nesting is unbounded. Element tags are only known at
// runtime, so the recursion cannot happen during emission -- it has to be a
// self-calling function, exactly like `pyib_print_value`. Tags are compared
// first, so a list never equals a tuple with the same elements.

/// Tags whose payload is a table id, i.e. where a payload compare would mean
/// identity rather than equality.
pub(crate) fn is_container_tag(tag: u64) -> bool {
    matches!(tag, TAG_LIST | TAG_TUPLE | TAG_DICT)
}

/// Call `pyib_deep_equal` for one pair of values.
pub(crate) fn emit_deep_equal_call<'ctx>(
    state: &CompilerState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(
            state.deep_equal_fn,
            &[
                lhs.value.into(),
                lhs.tag.into(),
                rhs.value.into(),
                rhs.tag.into(),
            ],
            "deep_equal",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_deep_equal returned void".to_owned())?
        .into_int_value())
}

/// Emit the body of `pyib_deep_equal(lhs, lhs_tag, rhs, rhs_tag) -> i1`.
///
/// The rules mirror `emit_runtime_equal`'s compile-time cases -- numbers and
/// bools compare across tags, strings and paths by content, mismatched tags are
/// unequal -- and add the two that need runtime recursion: sequences compare
/// element-wise and dicts key-by-key.
pub(crate) fn emit_deep_equal_function<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<(), String> {
    let function = state.deep_equal_fn;
    let entry_bb = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry_bb);

    let lhs = RuntimeValue {
        value: function
            .get_nth_param(0)
            .ok_or_else(|| "deep equal helper is missing its lhs value parameter".to_owned())?
            .into_float_value(),
        tag: function
            .get_nth_param(1)
            .ok_or_else(|| "deep equal helper is missing its lhs tag parameter".to_owned())?
            .into_int_value(),
    };
    let rhs = RuntimeValue {
        value: function
            .get_nth_param(2)
            .ok_or_else(|| "deep equal helper is missing its rhs value parameter".to_owned())?
            .into_float_value(),
        tag: function
            .get_nth_param(3)
            .ok_or_else(|| "deep equal helper is missing its rhs tag parameter".to_owned())?
            .into_int_value(),
    };

    let unit = helper_unit_state(state)?;
    let result_ptr = state
        .builder
        .build_alloca(state.context.bool_type(), "deep_eq_result")
        .map_err(builder_error)?;

    let numeric_bb = state.context.append_basic_block(function, "deep_eq_numeric");
    let tagged_bb = state.context.append_basic_block(function, "deep_eq_same_tag");
    let identical_bb = state.context.append_basic_block(function, "deep_eq_identical");
    let dispatch_bb = state.context.append_basic_block(function, "deep_eq_dispatch");
    let string_bb = state.context.append_basic_block(function, "deep_eq_string");
    let payload_bb = state.context.append_basic_block(function, "deep_eq_payload");
    let false_bb = state.context.append_basic_block(function, "deep_eq_false");
    let done_bb = state.context.append_basic_block(function, "deep_eq_done");
    // Lists and tuples share the list id tables, dicts the dict tables. When the
    // program never builds them those tables are dummy globals, so leave the
    // block out entirely rather than emitting loads of a dummy -- the tag can
    // never occur.
    let seq_bb = state
        .uses_list
        .then(|| state.context.append_basic_block(function, "deep_eq_seq"));
    let dict_bb = state
        .uses_dict
        .then(|| state.context.append_basic_block(function, "deep_eq_dict"));

    let store_result = |state: &CompilerState<'ctx>, bit: IntValue<'ctx>| -> Result<(), String> {
        state
            .builder
            .build_store(result_ptr, bit)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(done_bb)
            .map_err(builder_error)?;
        Ok(())
    };

    // Numbers and bools compare by value across their two tags, so `1 == True`.
    let lhs_numeric = emit_is_numeric_tag(state, lhs.tag, "deep_eq_lhs")?;
    let rhs_numeric = emit_is_numeric_tag(state, rhs.tag, "deep_eq_rhs")?;
    let both_numeric = state
        .builder
        .build_and(lhs_numeric, rhs_numeric, "deep_eq_both_numeric")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(both_numeric, numeric_bb, tagged_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(numeric_bb);
    let numeric_eq = state
        .builder
        .build_float_compare(FloatPredicate::OEQ, lhs.value, rhs.value, "deep_eq_numeric_eq")
        .map_err(builder_error)?;
    store_result(state, numeric_eq)?;

    // Anything else has to carry the same tag: `None == 0` and `[1] == (1,)`
    // are both false in Python.
    state.builder.position_at_end(tagged_bb);
    let tag_eq = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs.tag,
            rhs.tag,
            "deep_eq_tag_eq",
        )
        .map_err(builder_error)?;
    let tag_match_bb = state.context.append_basic_block(function, "deep_eq_tag_match");
    state
        .builder
        .build_conditional_branch(tag_eq, tag_match_bb, false_bb)
        .map_err(builder_error)?;

    // Same tag and same payload is the same object, which is equal to itself
    // without a walk. NaN cannot reach here (it is TAG_NUMBER, handled above),
    // so this is also what stops a self-referential list from recursing
    // forever.
    state.builder.position_at_end(tag_match_bb);
    let same_payload = state
        .builder
        .build_float_compare(
            FloatPredicate::OEQ,
            lhs.value,
            rhs.value,
            "deep_eq_same_payload",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(same_payload, identical_bb, dispatch_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(identical_bb);
    store_result(state, state.context.bool_type().const_int(1, false))?;

    // Both tags are equal from here, so testing one is enough. Paths compare by
    // text like strings; their payload is a string id.
    state.builder.position_at_end(dispatch_bb);
    let is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs.tag,
            tag_const(state, TAG_STRING),
            "deep_eq_is_string",
        )
        .map_err(builder_error)?;
    let is_path = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs.tag,
            tag_const(state, TAG_PATH),
            "deep_eq_is_path",
        )
        .map_err(builder_error)?;
    let is_texty = state
        .builder
        .build_or(is_string, is_path, "deep_eq_texty")
        .map_err(builder_error)?;
    let non_string_bb = state
        .context
        .append_basic_block(function, "deep_eq_non_string");
    state
        .builder
        .build_conditional_branch(is_texty, string_bb, non_string_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(non_string_bb);
    if let Some(seq_bb) = seq_bb {
        let is_list = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                lhs.tag,
                tag_const(state, TAG_LIST),
                "deep_eq_is_list",
            )
            .map_err(builder_error)?;
        let is_tuple = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                lhs.tag,
                tag_const(state, TAG_TUPLE),
                "deep_eq_is_tuple",
            )
            .map_err(builder_error)?;
        let is_seq = state
            .builder
            .build_or(is_list, is_tuple, "deep_eq_is_seq")
            .map_err(builder_error)?;
        let next_bb = state
            .context
            .append_basic_block(function, "deep_eq_non_seq");
        state
            .builder
            .build_conditional_branch(is_seq, seq_bb, next_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(next_bb);
    }
    if let Some(dict_bb) = dict_bb {
        let is_dict = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                lhs.tag,
                tag_const(state, TAG_DICT),
                "deep_eq_is_dict",
            )
            .map_err(builder_error)?;
        let next_bb = state
            .context
            .append_basic_block(function, "deep_eq_non_dict");
        state
            .builder
            .build_conditional_branch(is_dict, dict_bb, next_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(next_bb);
    }
    state
        .builder
        .build_unconditional_branch(payload_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(string_bb);
    let content_eq = emit_string_eq_call(state, lhs.value, rhs.value)?;
    store_result(state, content_eq)?;

    // Objects, generators, ranges, files: the payload compare is identity,
    // which is what Python's default `__eq__` does.
    state.builder.position_at_end(payload_bb);
    let payload_eq = state
        .builder
        .build_float_compare(FloatPredicate::OEQ, lhs.value, rhs.value, "deep_eq_payload_eq")
        .map_err(builder_error)?;
    store_result(state, payload_eq)?;

    state.builder.position_at_end(false_bb);
    store_result(state, state.context.bool_type().const_zero())?;

    if let Some(seq_bb) = seq_bb {
        state.builder.position_at_end(seq_bb);
        emit_deep_equal_sequence(state, &unit, lhs, rhs, result_ptr, done_bb)?;
    }
    if let Some(dict_bb) = dict_bb {
        state.builder.position_at_end(dict_bb);
        emit_deep_equal_dict(state, &unit, lhs, rhs, result_ptr, done_bb)?;
    }

    state.builder.position_at_end(done_bb);
    let result = state
        .builder
        .build_load(state.context.bool_type(), result_ptr, "deep_eq_load")
        .map_err(builder_error)?;
    state
        .builder
        .build_return(Some(&result))
        .map_err(builder_error)?;
    Ok(())
}

/// Two lists (or two tuples): same length, then element-wise. Elements recurse
/// through `pyib_deep_equal` again, which is what makes nesting work.
fn emit_deep_equal_sequence<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
    result_ptr: PointerValue<'ctx>,
    done_bb: BasicBlock<'ctx>,
) -> Result<(), String> {
    let function = current_function(state, "comparing sequences")?;
    let lhs_len = emit_list_length(state, unit, lhs)?;
    let rhs_len = emit_list_length(state, unit, rhs)?;
    let same_len = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs_len,
            rhs_len,
            "deep_eq_seq_same_len",
        )
        .map_err(builder_error)?;
    let scan_bb = state.context.append_basic_block(function, "deep_eq_seq_scan");
    let mismatch_bb = state
        .context
        .append_basic_block(function, "deep_eq_seq_len_mismatch");
    state
        .builder
        .build_conditional_branch(same_len, scan_bb, mismatch_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(mismatch_bb);
    state
        .builder
        .build_store(result_ptr, state.context.bool_type().const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(done_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(scan_bb);
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "deep_eq_seq_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, state.context.bool_type().const_int(1, false))
        .map_err(builder_error)?;
    emit_counted_loop(state, "deep_eq_seq", index_ptr, lhs_len, |state| {
        let continue_bb = emit_still_equal_guard(state, result_ptr, "deep_eq_seq")?;
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "deep_eq_seq_index")
            .map_err(builder_error)?
            .into_int_value();
        let left = emit_list_load_index(state, unit, lhs, index)?;
        let right = emit_list_load_index(state, unit, rhs, index)?;
        let eq = emit_deep_equal_call(state, left, right)?;
        state
            .builder
            .build_store(result_ptr, eq)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(continue_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(continue_bb);
        Ok(())
    })?;
    state
        .builder
        .build_unconditional_branch(done_bb)
        .map_err(builder_error)?;
    Ok(())
}

/// Two dicts: same length, then every key of the left one must appear in the
/// right with an equal value. Order does not matter, matching Python -- and
/// equal lengths plus unique keys make the one-way check enough.
fn emit_deep_equal_dict<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
    result_ptr: PointerValue<'ctx>,
    done_bb: BasicBlock<'ctx>,
) -> Result<(), String> {
    let function = current_function(state, "comparing dicts")?;
    let lhs_len = emit_dict_length(state, unit, lhs)?;
    let rhs_len = emit_dict_length(state, unit, rhs)?;
    let same_len = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            lhs_len,
            rhs_len,
            "deep_eq_dict_same_len",
        )
        .map_err(builder_error)?;
    let scan_bb = state.context.append_basic_block(function, "deep_eq_dict_scan");
    let mismatch_bb = state
        .context
        .append_basic_block(function, "deep_eq_dict_len_mismatch");
    state
        .builder
        .build_conditional_branch(same_len, scan_bb, mismatch_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(mismatch_bb);
    state
        .builder
        .build_store(result_ptr, state.context.bool_type().const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(done_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(scan_bb);
    let lhs_id = float_to_i32(state, lhs.value, "deep_eq_dict_lhs_id")?;
    let rhs_id = float_to_i32(state, rhs.value, "deep_eq_dict_rhs_id")?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "deep_eq_dict_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, state.context.bool_type().const_int(1, false))
        .map_err(builder_error)?;
    let missing = state.i32_type.const_int(u32::MAX as u64, false);
    emit_counted_loop(state, "deep_eq_dict", index_ptr, lhs_len, |state| {
        let continue_bb = emit_still_equal_guard(state, result_ptr, "deep_eq_dict")?;
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "deep_eq_dict_index")
            .map_err(builder_error)?
            .into_int_value();
        let key = RuntimeValue {
            value: state
                .builder
                .build_load(
                    state.f64_type,
                    emit_dict_key_value_ptr(state, unit, lhs_id, index)?,
                    "deep_eq_dict_key",
                )
                .map_err(builder_error)?
                .into_float_value(),
            tag: state
                .builder
                .build_load(
                    state.i32_type,
                    emit_dict_key_tag_ptr(state, unit, lhs_id, index)?,
                    "deep_eq_dict_key_tag",
                )
                .map_err(builder_error)?
                .into_int_value(),
        };
        // The probe compares keys with the same equality rules, so a tuple key
        // matches by content.
        let found = emit_dict_find_index(state, unit, rhs_id, rhs_len, key)?;
        let was_found = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::NE,
                found,
                missing,
                "deep_eq_dict_found",
            )
            .map_err(builder_error)?;
        let function = current_function(state, "comparing dict values")?;
        let value_bb = state
            .context
            .append_basic_block(function, "deep_eq_dict_value");
        let absent_bb = state
            .context
            .append_basic_block(function, "deep_eq_dict_absent");
        state
            .builder
            .build_conditional_branch(was_found, value_bb, absent_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(absent_bb);
        state
            .builder
            .build_store(result_ptr, state.context.bool_type().const_zero())
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(continue_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(value_bb);
        let left = RuntimeValue {
            value: state
                .builder
                .build_load(
                    state.f64_type,
                    emit_dict_value_ptr(state, unit, lhs_id, index)?,
                    "deep_eq_dict_lhs_value",
                )
                .map_err(builder_error)?
                .into_float_value(),
            tag: state
                .builder
                .build_load(
                    state.i32_type,
                    emit_dict_value_tag_ptr(state, unit, lhs_id, index)?,
                    "deep_eq_dict_lhs_value_tag",
                )
                .map_err(builder_error)?
                .into_int_value(),
        };
        let right = RuntimeValue {
            value: state
                .builder
                .build_load(
                    state.f64_type,
                    emit_dict_value_ptr(state, unit, rhs_id, found)?,
                    "deep_eq_dict_rhs_value",
                )
                .map_err(builder_error)?
                .into_float_value(),
            tag: state
                .builder
                .build_load(
                    state.i32_type,
                    emit_dict_value_tag_ptr(state, unit, rhs_id, found)?,
                    "deep_eq_dict_rhs_value_tag",
                )
                .map_err(builder_error)?
                .into_int_value(),
        };
        let eq = emit_deep_equal_call(state, left, right)?;
        state
            .builder
            .build_store(result_ptr, eq)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(continue_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(continue_bb);
        Ok(())
    })?;
    state
        .builder
        .build_unconditional_branch(done_bb)
        .map_err(builder_error)?;
    Ok(())
}

/// Open the "still equal so far" branch of a comparison loop: the caller emits
/// the element compare into the current block and jumps to the returned block,
/// which is where an already-known mismatch skips straight to. The scan still
/// runs to the end, but a mismatch costs no further recursion.
fn emit_still_equal_guard<'ctx>(
    state: &mut CompilerState<'ctx>,
    result_ptr: PointerValue<'ctx>,
    name: &str,
) -> Result<BasicBlock<'ctx>, String> {
    let function = current_function(state, "scanning for equality")?;
    let compare_bb = state
        .context
        .append_basic_block(function, &format!("{name}_compare"));
    let continue_bb = state
        .context
        .append_basic_block(function, &format!("{name}_continue"));
    let still_equal = state
        .builder
        .build_load(
            state.context.bool_type(),
            result_ptr,
            &format!("{name}_still_equal"),
        )
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_conditional_branch(still_equal, compare_bb, continue_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(compare_bb);
    Ok(continue_bb)
}

fn current_function<'ctx>(
    state: &CompilerState<'ctx>,
    what: &str,
) -> Result<FunctionValue<'ctx>, String> {
    state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| format!("missing function while {what}"))
}
