use super::*;

// `==` on containers is *structural* in Python: `[1, 2] == [1, 2]` is true for
// two distinct lists, and nesting is unbounded. Element tags are only known at
// runtime, so the recursion cannot happen during emission -- which is why the
// comparison is a call into `runtime/equal.c` rather than emitted logic, in the
// same shape and for the same reason as `pyib_print_value`.
//
// What is left here is the call and the compile-time question `emit_runtime_equal`
// asks before making it.

/// Tags whose payload is a table id, i.e. where a payload compare would mean
/// identity rather than equality.
pub(crate) fn is_container_tag(tag: u64) -> bool {
    matches!(tag, TAG_LIST | TAG_TUPLE | TAG_DICT | TAG_BYTES | TAG_BYTEARRAY | TAG_MEMORYVIEW | TAG_BIGINT)
}

/// `pyib_deep_equal` for one pair of values, with the number case inline.
///
/// The runtime call inlines to a compare only when both tags are constants.
/// A result whose tag is a phi -- an `Integer` that may be a BigInt, such as
/// `n % i` -- made every `== 0` a call. Two inline numbers (int, bool or
/// float payloads) compare as doubles here, which is Python's numeric
/// equality for them: `1 == 1.0`, `True == 1`, NaN unequal to itself; a
/// BigInt, a container or anything else takes the call.
pub(crate) fn emit_deep_equal_call<'ctx>(
    state: &CompilerState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let constant = |value: RuntimeValue<'ctx>| value.tag().get_zero_extended_constant();
    if constant(lhs).is_some() && constant(rhs).is_some() {
        return emit_runtime_deep_equal(state, lhs, rhs);
    }
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("equality outside a function")?;
    let numeric = |value: RuntimeValue<'ctx>, label: &str| -> Result<IntValue<'ctx>, String> {
        let low = state.builder.build_int_compare(inkwell::IntPredicate::ULE, value.tag(),
            state.i32_type.const_int(TAG_BOOL, false), label).map_err(builder_error)?;
        let int = state.builder.build_int_compare(inkwell::IntPredicate::EQ, value.tag(),
            state.i32_type.const_int(TAG_INT, false), label).map_err(builder_error)?;
        state.builder.build_or(low, int, label).map_err(builder_error)
    };
    let both = state.builder.build_and(numeric(lhs, "equal_lhs_number")?, numeric(rhs, "equal_rhs_number")?,
        "equal_numbers").map_err(builder_error)?;
    let fast = state.context.append_basic_block(function, "equal_numbers_inline");
    let slow = state.context.append_basic_block(function, "equal_runtime");
    let done = state.context.append_basic_block(function, "equal_done");
    state.builder.build_conditional_branch(both, fast, slow).map_err(builder_error)?;
    state.builder.position_at_end(fast);
    let inline = state.builder.build_float_compare(inkwell::FloatPredicate::OEQ, lhs.payload(),
        rhs.payload(), "equal_number_payloads").map_err(builder_error)?;
    state.builder.build_unconditional_branch(done).map_err(builder_error)?;
    state.builder.position_at_end(slow);
    let called = emit_runtime_deep_equal(state, lhs, rhs)?;
    let slow_end = state.builder.get_insert_block().ok_or("no block after equality call")?;
    state.builder.build_unconditional_branch(done).map_err(builder_error)?;
    state.builder.position_at_end(done);
    let phi = state.builder.build_phi(called.get_type(), "equal_result").map_err(builder_error)?;
    let inline = if called.get_type().get_bit_width() == 1 {
        inline
    } else {
        state.builder.build_int_z_extend(inline, called.get_type(), "equal_number_widened")
            .map_err(builder_error)?
    };
    phi.add_incoming(&[(&inline, fast), (&called, slow_end)]);
    Ok(phi.as_basic_value().into_int_value())
}

fn emit_runtime_deep_equal<'ctx>(
    state: &CompilerState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(
            state.deep_equal_fn,
            &[
                lhs.payload().into(),
                lhs.tag().into(),
                rhs.payload().into(),
                rhs.tag().into(),
            ],
            "deep_equal",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_deep_equal returned void".to_owned())?
        .into_int_value())
}

