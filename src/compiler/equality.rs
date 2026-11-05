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
    matches!(tag, TAG_LIST | TAG_TUPLE | TAG_DICT | TAG_BYTES | TAG_BIGINT)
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

