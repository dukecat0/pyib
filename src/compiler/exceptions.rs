use super::*;

// Exception handling for the Python 3.12 "zero-cost" model.
//
// CPython 3.12 has no SETUP_FINALLY/POP_BLOCK opcodes; instead each code object
// carries an exception table mapping instruction ranges to handler offsets. When
// an instruction inside a covered range raises, the interpreter unwinds the value
// stack to the recorded depth, pushes the exception, and jumps to the handler.
//
// We model an exception as an integer type code (see `exception_code_for_name`).
// Two module-level globals drive control flow:
//   * `pyib_exc_type`    - non-zero while an exception is propagating.
//   * `pyib_exc_current` - the code of the exception currently being handled,
//                          used by RERAISE (and bare `raise`) to re-raise it.
//
// A raising instruction (division by zero, RAISE_VARARGS, or a user-function call
// that propagated) sets `pyib_exc_type` and then transfers control to the
// enclosing handler's landing pad, or returns from the function to propagate to
// the caller. The landing pad unwinds the stack, pushes the exception value,
// clears `pyib_exc_type`, and branches to the handler block.

pub(crate) const EXC_CODE_EXCEPTION: u64 = 1;
pub(crate) const EXC_CODE_ZERO_DIVISION: u64 = 2;
pub(crate) const EXC_CODE_ARITHMETIC: u64 = 12;
pub(crate) const EXC_CODE_LOOKUP: u64 = 13;

/// Map an exception class name to its type code. Returns `None` for names that
/// are not modelled as exception classes.
pub(crate) fn exception_code_for_name(name: &str) -> Option<u64> {
    Some(match name {
        "BaseException" | "Exception" => EXC_CODE_EXCEPTION,
        "ZeroDivisionError" => EXC_CODE_ZERO_DIVISION,
        "ValueError" => 3,
        "TypeError" => 4,
        "IndexError" => 5,
        "KeyError" => 6,
        "RuntimeError" => 7,
        "StopIteration" => 8,
        "OverflowError" => 9,
        "NameError" => 10,
        "AssertionError" => 11,
        "ArithmeticError" => EXC_CODE_ARITHMETIC,
        "LookupError" => EXC_CODE_LOOKUP,
        _ => return None,
    })
}

pub(crate) fn exception_name_for_code(code: u64) -> &'static str {
    match code {
        EXC_CODE_EXCEPTION => "Exception",
        EXC_CODE_ZERO_DIVISION => "ZeroDivisionError",
        3 => "ValueError",
        4 => "TypeError",
        5 => "IndexError",
        6 => "KeyError",
        7 => "RuntimeError",
        8 => "StopIteration",
        9 => "OverflowError",
        10 => "NameError",
        11 => "AssertionError",
        EXC_CODE_ARITHMETIC => "ArithmeticError",
        EXC_CODE_LOOKUP => "LookupError",
        _ => "BaseException",
    }
}

pub(crate) fn uses_exceptions(units: &[CodeUnit]) -> bool {
    units.iter().any(|unit| {
        !unit.exception_table.is_empty()
            || unit.instructions.iter().any(|instruction| {
                matches!(
                    instruction.opname.as_str(),
                    "RAISE_VARARGS"
                        | "RERAISE"
                        | "PUSH_EXC_INFO"
                        | "CHECK_EXC_MATCH"
                        | "LOAD_ASSERTION_ERROR"
                )
            })
    })
}

/// Innermost exception-table entry whose range contains `offset`.
pub(crate) fn covering_entry(unit: &UnitState<'_>, offset: usize) -> Option<ExceptionEntry> {
    unit.exc_table
        .iter()
        .filter(|entry| offset >= entry.start && offset < entry.end)
        .min_by_key(|entry| entry.end - entry.start)
        .cloned()
}

pub(crate) fn store_exc_type<'ctx>(
    state: &CompilerState<'ctx>,
    value: IntValue<'ctx>,
) -> Result<(), String> {
    state
        .builder
        .build_store(state.exc_type_ptr, value)
        .map_err(builder_error)?;
    Ok(())
}

pub(crate) fn is_division_symbol(symbol: &str) -> bool {
    matches!(symbol, "/" | "/=" | "//" | "//=" | "%" | "%=")
}

/// Emit a binary op and, when it is a division that could raise
/// ZeroDivisionError, follow it with a propagation check.
pub(crate) fn emit_binary_op_checked<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    symbol: String,
) -> Result<(), String> {
    emit_binary_op(state, unit, &symbol)?;
    if state.uses_exceptions && is_division_symbol(&symbol) {
        emit_propagation_check(state, unit, instruction)?;
    }
    Ok(())
}

/// Set `pyib_exc_type` to ZeroDivisionError when `divisor` is zero. The caller
/// still computes (and later discards) the arithmetic result; the following
/// propagation check redirects control when the flag was set.
pub(crate) fn emit_zero_division_check<'ctx>(
    state: &CompilerState<'ctx>,
    divisor: FloatValue<'ctx>,
) -> Result<(), String> {
    let current = state
        .builder
        .build_load(state.i32_type, state.exc_type_ptr, "exc_before_div")
        .map_err(builder_error)?
        .into_int_value();
    let is_zero = state
        .builder
        .build_float_compare(FloatPredicate::OEQ, divisor, state.f64_type.const_float(0.0), "div_zero")
        .map_err(builder_error)?;
    let updated = state
        .builder
        .build_select(
            is_zero,
            state.i32_type.const_int(EXC_CODE_ZERO_DIVISION, false),
            current,
            "exc_after_div",
        )
        .map_err(builder_error)?
        .into_int_value();
    store_exc_type(state, updated)
}

/// Reset the compile-time shadow stacks to match the runtime stack the landing
/// pad establishes when entering a handler: `depth` unwound slots plus the
/// pushed exception (and a lasti placeholder when the entry records `lasti`).
pub(crate) fn reset_shadow_for_handler(unit: &mut UnitState<'_>, depth: usize, lasti: bool) {
    let len = depth + if lasti { 2 } else { 1 };
    unit.known_string_stack.clear();
    unit.known_tag_stack.clear();
    unit.none_stack.clear();
    unit.known_slice_stack.clear();
    for _ in 0..len {
        unit.known_string_stack.push(None);
        unit.known_tag_stack.push(None);
        unit.none_stack.push(false);
        unit.known_slice_stack.push(None);
    }
}

/// Raw runtime push that writes value+tag at the current stack pointer and
/// increments it, without touching the compile-time shadow stacks.
pub(crate) fn emit_runtime_push_raw<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    value: FloatValue<'ctx>,
    tag: IntValue<'ctx>,
) -> Result<(), String> {
    let sp = state
        .builder
        .build_load(state.i32_type, unit.sp_ptr, "exc_sp")
        .map_err(builder_error)?
        .into_int_value();
    let zero = state.i32_type.const_zero();
    let slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.stack_type, unit.stack_ptr, &[zero, sp], "exc_push_slot")
            .map_err(builder_error)?
    };
    state.builder.build_store(slot, value).map_err(builder_error)?;
    let tag_slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.tag_stack_type,
                unit.tag_stack_ptr,
                &[zero, sp],
                "exc_push_tag_slot",
            )
            .map_err(builder_error)?
    };
    state.builder.build_store(tag_slot, tag).map_err(builder_error)?;
    let next_sp = state
        .builder
        .build_int_add(sp, state.i32_type.const_int(1, false), "exc_sp_inc")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(unit.sp_ptr, next_sp)
        .map_err(builder_error)?;
    Ok(())
}

/// Create a landing-pad block and record handler metadata for every distinct
/// exception-table target in the unit.
pub(crate) fn build_exc_handler_maps<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    function: FunctionValue<'ctx>,
) {
    for entry in unit.exc_table.clone() {
        unit.exc_handler_info
            .entry(entry.target)
            .or_insert((entry.depth, entry.lasti));
        unit.exc_landing_pads.entry(entry.target).or_insert_with(|| {
            state
                .context
                .append_basic_block(function, &format!("exc_pad_{}", entry.target))
        });
    }
}

/// Emit the body of each landing pad after the main blocks exist.
pub(crate) fn emit_landing_pads<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
) -> Result<(), String> {
    for (target, pad) in unit
        .exc_landing_pads
        .iter()
        .map(|(target, pad)| (*target, *pad))
        .collect::<Vec<_>>()
    {
        let (depth, lasti) = unit.exc_handler_info[&target];
        let handler_bb = *unit
            .offset_to_block
            .get(&target)
            .ok_or_else(|| format!("exception handler target {target} has no block"))?;
        state.builder.position_at_end(pad);

        // Unwind the runtime stack to the handler depth.
        state
            .builder
            .build_store(unit.sp_ptr, state.i32_type.const_int(depth as u64, false))
            .map_err(builder_error)?;

        let code = state
            .builder
            .build_load(state.i32_type, state.exc_type_ptr, "exc_pad_code")
            .map_err(builder_error)?
            .into_int_value();
        state
            .builder
            .build_store(state.exc_current_ptr, code)
            .map_err(builder_error)?;

        if lasti {
            emit_runtime_push_raw(
                state,
                unit,
                state.f64_type.const_float(0.0),
                tag_const(state, TAG_NUMBER),
            )?;
        }
        let code_f64 = state
            .builder
            .build_unsigned_int_to_float(code, state.f64_type, "exc_pad_code_f64")
            .map_err(builder_error)?;
        emit_runtime_push_raw(state, unit, code_f64, tag_const(state, TAG_EXCEPTION))?;

        // The exception is now being handled; clear the in-flight flag.
        store_exc_type(state, state.i32_type.const_zero())?;

        state
            .builder
            .build_unconditional_branch(handler_bb)
            .map_err(builder_error)?;
    }
    Ok(())
}

/// Return from the current function with the exception still in flight so the
/// caller (or `main`) can observe it. No runtime cleanup runs: any lists/dicts
/// must stay alive for a caller that catches the exception.
pub(crate) fn emit_exc_return<'ctx>(state: &mut CompilerState<'ctx>) -> Result<(), String> {
    // The value is never read -- the caller checks `pyib_exc_type` first -- but
    // it still has to match the function's `{payload, tag}` return type.
    let packed = emit_pack_tagged(
        state,
        state.f64_type.const_float(0.0),
        tag_const(state, TAG_NONE),
    )?;
    state
        .builder
        .build_return(Some(&packed))
        .map_err(builder_error)?;
    Ok(())
}

/// After a possibly-raising instruction, branch to the enclosing handler (or
/// propagate out of the function) when `pyib_exc_type` is set, then continue in a
/// fresh block for the non-raising path.
pub(crate) fn emit_propagation_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    if !state.uses_exceptions {
        return Ok(());
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for exception check"))?;
    let code = state
        .builder
        .build_load(state.i32_type, state.exc_type_ptr, "exc_check")
        .map_err(builder_error)?
        .into_int_value();
    let raised = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            code,
            state.i32_type.const_zero(),
            "exc_raised",
        )
        .map_err(builder_error)?;
    let cont = state.context.append_basic_block(function, "exc_cont");
    match covering_entry(unit, instruction.offset) {
        Some(entry) => {
            let pad = unit.exc_landing_pads[&entry.target];
            state
                .builder
                .build_conditional_branch(raised, pad, cont)
                .map_err(builder_error)?;
        }
        None => {
            let propagate = state.context.append_basic_block(function, "exc_propagate");
            state
                .builder
                .build_conditional_branch(raised, propagate, cont)
                .map_err(builder_error)?;
            state.builder.position_at_end(propagate);
            emit_exc_return(state)?;
        }
    }
    state.builder.position_at_end(cont);
    Ok(())
}

/// Unconditionally transfer to the enclosing handler (or propagate). Used by
/// RAISE_VARARGS and RERAISE, which always raise. Terminates the current block.
pub(crate) fn emit_raise_transfer<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    match covering_entry(unit, instruction.offset) {
        Some(entry) => {
            let pad = unit.exc_landing_pads[&entry.target];
            state
                .builder
                .build_unconditional_branch(pad)
                .map_err(builder_error)?;
        }
        None => emit_exc_return(state)?,
    }
    Ok(())
}

pub(crate) fn emit_raise_varargs<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let argc = instruction.arg.unwrap_or(0);
    let code = if argc == 0 {
        // Bare `raise`: re-raise the exception currently being handled.
        state
            .builder
            .build_load(state.i32_type, state.exc_current_ptr, "reraise_current")
            .map_err(builder_error)?
            .into_int_value()
    } else {
        // `raise <exc>`: the exception object/class is on top of the stack, with
        // its type code stored in the value slot.
        let raised = pop_value(state, unit)?;
        state
            .builder
            .build_float_to_unsigned_int(raised.value, state.i32_type, "raise_code")
            .map_err(builder_error)?
    };
    store_exc_type(state, code)?;
    emit_raise_transfer(state, unit, instruction)
}

pub(crate) fn emit_reraise<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let code = state
        .builder
        .build_load(state.i32_type, state.exc_current_ptr, "reraise_code")
        .map_err(builder_error)?
        .into_int_value();
    store_exc_type(state, code)?;
    emit_raise_transfer(state, unit, instruction)
}

/// PUSH_EXC_INFO: stack `[.., exc]` becomes `[.., prev, exc]`.
pub(crate) fn emit_push_exc_info<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<(), String> {
    let exc = pop_value_info(state, unit)?;
    let prev = RuntimeValue {
        value: state.f64_type.const_float(0.0),
        tag: tag_const(state, TAG_EXCEPTION),
    };
    push_value(state, unit, prev)?;
    push_value_info(state, unit, exc)
}

/// Compute, at runtime, whether an exception with code `exc` is caught by a
/// handler for class code `cls`, honoring the modelled subclass relationships.
pub(crate) fn emit_exc_match_value<'ctx>(
    state: &CompilerState<'ctx>,
    exc: FloatValue<'ctx>,
    cls: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let feq = |a: FloatValue<'ctx>, b: f64, name: &str| {
        state
            .builder
            .build_float_compare(FloatPredicate::OEQ, a, state.f64_type.const_float(b), name)
            .map_err(builder_error)
    };
    let or = |a: IntValue<'ctx>, b: IntValue<'ctx>, name: &str| {
        state.builder.build_or(a, b, name).map_err(builder_error)
    };
    let and = |a: IntValue<'ctx>, b: IntValue<'ctx>, name: &str| {
        state.builder.build_and(a, b, name).map_err(builder_error)
    };

    let is_base = feq(cls, EXC_CODE_EXCEPTION as f64, "cls_is_exception")?;
    let eq_direct = state
        .builder
        .build_float_compare(FloatPredicate::OEQ, exc, cls, "exc_eq_cls")
        .map_err(builder_error)?;

    let is_arith = feq(cls, EXC_CODE_ARITHMETIC as f64, "cls_is_arith")?;
    let arith_sub = or(feq(exc, 2.0, "exc_zerodiv")?, feq(exc, 9.0, "exc_overflow")?, "arith_sub")?;
    let arith_match = and(is_arith, arith_sub, "arith_match")?;

    let is_lookup = feq(cls, EXC_CODE_LOOKUP as f64, "cls_is_lookup")?;
    let lookup_sub = or(feq(exc, 5.0, "exc_index")?, feq(exc, 6.0, "exc_key")?, "lookup_sub")?;
    let lookup_match = and(is_lookup, lookup_sub, "lookup_match")?;

    let m = or(is_base, eq_direct, "match_a")?;
    let m = or(m, arith_match, "match_b")?;
    or(m, lookup_match, "match_c")
}

/// CHECK_EXC_MATCH: stack `[.., exc, cls]` becomes `[.., exc, matched]`.
pub(crate) fn emit_check_exc_match<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<(), String> {
    let cls = pop_value_info(state, unit)?;
    let exc = pop_value_info(state, unit)?;
    // Both values were loaded from the runtime stack, so the match is computed
    // at runtime. `Exception` (code 1) catches everything we model; the base
    // classes ArithmeticError/LookupError additionally catch their subclasses.
    let is_tuple = cls.known_tag == Some(TAG_TUPLE) || cls.known_tag == Some(TAG_LIST);
    let matched = if is_tuple {
        // `except (A, B):` matches when the exception matches any tuple element.
        let acc_ptr = state
            .builder
            .build_alloca(state.context.bool_type(), "exc_tuple_match")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(acc_ptr, state.context.bool_type().const_zero())
            .map_err(builder_error)?;
        let index_ptr = state
            .builder
            .build_alloca(state.i32_type, "exc_tuple_i")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(index_ptr, state.i32_type.const_zero())
            .map_err(builder_error)?;
        let len = emit_list_length(state, unit, cls.runtime)?;
        let exc_value = exc.runtime.value;
        let cls_runtime = cls.runtime;
        emit_counted_loop(state, "exc_tuple", index_ptr, len, |state| {
            let index = state
                .builder
                .build_load(state.i32_type, index_ptr, "exc_tuple_idx")
                .map_err(builder_error)?
                .into_int_value();
            let elem = emit_list_load_index(state, unit, cls_runtime, index)?;
            let m = emit_exc_match_value(state, exc_value, elem.value)?;
            let cur = state
                .builder
                .build_load(state.context.bool_type(), acc_ptr, "exc_tuple_acc")
                .map_err(builder_error)?
                .into_int_value();
            let next = state.builder.build_or(cur, m, "exc_tuple_or").map_err(builder_error)?;
            state.builder.build_store(acc_ptr, next).map_err(builder_error)?;
            Ok(())
        })?;
        state
            .builder
            .build_load(state.context.bool_type(), acc_ptr, "exc_tuple_result")
            .map_err(builder_error)?
            .into_int_value()
    } else {
        emit_exc_match_value(state, exc.runtime.value, cls.runtime.value)?
    };

    push_value_info(state, unit, exc)?;
    let matched_f64 = state
        .builder
        .build_unsigned_int_to_float(matched, state.f64_type, "exc_matched_f64")
        .map_err(builder_error)?;
    push_bool(state, unit, matched_f64)
}

/// POP_EXCEPT: the handler finished normally; discard the saved exception info
/// and mark the exception as fully handled.
pub(crate) fn emit_pop_except<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<(), String> {
    let _ = pop_value_info(state, unit)?;
    store_exc_type(state, state.i32_type.const_zero())
}

/// COPY n: push a copy of the n-th value from the top of the stack (1-based).
pub(crate) fn emit_copy<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let depth = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .filter(|value| *value >= 1)
        .ok_or_else(|| error_at(instruction, "COPY has an invalid depth"))?;
    let mut items = Vec::with_capacity(depth);
    for _ in 0..depth {
        items.push(pop_value_info(state, unit)?);
    }
    let copied = items[depth - 1];
    for item in items.into_iter().rev() {
        push_value_info(state, unit, item)?;
    }
    push_value_info(state, unit, copied)
}

pub(crate) fn emit_load_assertion_error<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<(), String> {
    push_value(
        state,
        unit,
        RuntimeValue {
            value: state.f64_type.const_float(11.0),
            tag: tag_const(state, TAG_EXC_CLASS),
        },
    )
}

/// In `main`, report an exception that propagated out of `py_main` and exit(1).
/// CPython prints a full traceback to stderr; we emit a single diagnostic line
/// to stderr (fd 2) via `write` so the executable still exits non-zero.
pub(crate) fn emit_uncaught_report<'ctx>(
    state: &mut CompilerState<'ctx>,
    main_fn: FunctionValue<'ctx>,
) -> Result<(), String> {
    let code = state
        .builder
        .build_load(state.i32_type, state.exc_type_ptr, "main_exc")
        .map_err(builder_error)?
        .into_int_value();
    let raised = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            code,
            state.i32_type.const_zero(),
            "main_exc_raised",
        )
        .map_err(builder_error)?;
    let report_bb = state.context.append_basic_block(main_fn, "uncaught");
    let done_bb = state.context.append_basic_block(main_fn, "main_done");
    state
        .builder
        .build_conditional_branch(raised, report_bb, done_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(report_bb);
    let write_fn = state.module.get_function("write").unwrap_or_else(|| {
        state.module.add_function(
            "write",
            state.i32_type.fn_type(
                &[state.i32_type.into(), state.ptr_type.into(), state.i32_type.into()],
                false,
            ),
            None,
        )
    });
    // Build a switch over the known exception codes, each mapping to a global
    // "<Name>\n" message written to stderr.
    let mut cases = Vec::new();
    for code_value in 1..=13u64 {
        let name = exception_name_for_code(code_value);
        let (msg_ptr, len) = intern_cstr_global(state, &format!("{name}\n"));
        let case_bb = state.context.append_basic_block(main_fn, "uncaught_case");
        cases.push((state.i32_type.const_int(code_value, false), case_bb, msg_ptr, len));
    }
    let default_bb = state.context.append_basic_block(main_fn, "uncaught_default");
    let switch_cases: Vec<_> = cases.iter().map(|(v, bb, _, _)| (*v, *bb)).collect();
    state
        .builder
        .build_switch(code, default_bb, &switch_cases)
        .map_err(builder_error)?;

    for (_, case_bb, msg_ptr, len) in &cases {
        state.builder.position_at_end(*case_bb);
        state
            .builder
            .build_call(
                write_fn,
                &[
                    state.i32_type.const_int(2, false).into(),
                    (*msg_ptr).into(),
                    state.i32_type.const_int(*len as u64, false).into(),
                ],
                "write_stderr",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_call(state.exit_fn, &[state.i32_type.const_int(1, false).into()], "exit_exc")
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
    }

    state.builder.position_at_end(default_bb);
    let (msg_ptr, len) = intern_cstr_global(state, "BaseException\n");
    state
        .builder
        .build_call(
            write_fn,
            &[
                state.i32_type.const_int(2, false).into(),
                msg_ptr.into(),
                state.i32_type.const_int(len as u64, false).into(),
            ],
            "write_stderr_default",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_call(state.exit_fn, &[state.i32_type.const_int(1, false).into()], "exit_exc_default")
        .map_err(builder_error)?;
    state.builder.build_unreachable().map_err(builder_error)?;

    state.builder.position_at_end(done_bb);
    Ok(())
}

/// Create (or reuse) a private global holding `text` as raw bytes and return a
/// pointer to its first byte plus its length.
pub(crate) fn intern_cstr_global<'ctx>(
    state: &CompilerState<'ctx>,
    text: &str,
) -> (PointerValue<'ctx>, usize) {
    let bytes = text.as_bytes();
    let name = format!("pyib_msg_{}", sanitize_ident(text));
    if let Some(existing) = state.module.get_global(&name) {
        return (existing.as_pointer_value(), bytes.len());
    }
    let array_ty = state.context.i8_type().array_type(bytes.len() as u32);
    let global = state.module.add_global(array_ty, None, &name);
    global.set_linkage(Linkage::Internal);
    global.set_constant(true);
    let values: Vec<_> = bytes
        .iter()
        .map(|byte| state.context.i8_type().const_int(*byte as u64, false))
        .collect();
    global.set_initializer(&state.context.i8_type().const_array(&values));
    (global.as_pointer_value(), bytes.len())
}
