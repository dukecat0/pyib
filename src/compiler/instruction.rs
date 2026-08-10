use super::*;

pub(crate) fn emit_instruction<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    next_bb: Option<BasicBlock<'ctx>>,
) -> Result<(), String> {
    match instruction.opname.as_str() {
        "CACHE" | "EXTENDED_ARG" | "NOP" | "PRECALL" => Ok(()),
        // Resuming a generator: CPython leaves the value passed to `send()` on
        // the stack, and the `POP_TOP` that follows discards it. Iteration
        // always sends `None`. Pushing it is not cosmetic -- without it that
        // `POP_TOP` underflows the operand stack, and since a generator's stack
        // lives in its heap frame the next push writes *below* the buffer, into
        // whatever was allocated before it. That showed up as one generator
        // corrupting another's locals.
        "RESUME" => {
            let resumes_here = unit
                .gen_frame
                .is_some()
                .then(|| state.generators.get(&unit.unit_name))
                .flatten()
                .is_some_and(|info| {
                    info.resume_offsets
                        .iter()
                        .skip(1)
                        .any(|offset| *offset == instruction.offset)
                });
            if resumes_here {
                let none = none_value(state);
                return push_value(state, unit, none);
            }
            Ok(())
        }
        // CPython emits PUSH_NULL exactly where a callable is about to be
        // loaded, so it is the marker for "a call is coming". Pushing it here
        // keeps `call_targets` one entry per CALL even when the callee is a
        // value rather than a resolvable name -- a load that *does* resolve
        // replaces this marker (see `push_call_target`). Without it, the inner
        // call in `print(pick("dog")("Rex"))` popped print's target.
        "PUSH_NULL" => {
            unit.call_targets.push(CallTarget::Value);
            Ok(())
        }
        "LOAD_CONST" => {
            if instruction.argval.as_array().is_some() {
                return emit_const_array_tuple(state, unit, instruction);
            }
            let value = const_runtime_value(state, instruction)?;
            push_value(state, unit, value)?;
            if instruction.argval.is_null() {
                if let Some(entry) = unit.none_stack.last_mut() {
                    *entry = true;
                }
            }
            Ok(())
        }
        "LOAD_SMALL_INT" => {
            let value = instruction
                .arg
                .ok_or_else(|| error_at(instruction, "LOAD_SMALL_INT is missing arg"))?;
            push_int(state, unit, state.f64_type.const_float(value as f64))
        }
        "LOAD_NAME" | "LOAD_FAST" | "LOAD_GLOBAL" => emit_load(state, unit, instruction),
        "STORE_NAME" | "STORE_FAST" | "STORE_GLOBAL" => {
            let name = extract_name(instruction)
                .ok_or_else(|| error_at(instruction, "unable to resolve store target"))?;
            let value_info = pop_value_info(state, unit)?;
            // `from m import x` ends in STORE_NAME x, but the value on the stack
            // is the placeholder IMPORT_FROM left behind. The binding is already
            // resolved at compile time, and storing here would overwrite the
            // exporting module's global with that placeholder.
            // Only at module level: there the name resolves through the alias
            // map, and storing would overwrite the exporting module's global
            // with the placeholder. Inside a function the same name is an
            // ordinary local that `LOAD_FAST` reads directly, so it has to be
            // stored or it reads zero.
            let key = qualify(&unit.module, &name);
            if unit.is_module_body
                && (state.aliases.contains_key(&key) || state.module_refs.contains_key(&key))
            {
                return Ok(());
            }
            emit_store_local(state, unit, instruction, &name, value_info)
        }
        "UNARY_NEGATIVE" => {
            let value = pop_value_info(state, unit)?;
            let out = state
                .builder
                .build_float_neg(value.runtime.payload(), "fneg")
                .map_err(builder_error)?;
            // `-x` keeps its operand's type, so `print(-1)` says `-1` rather
            // than `-1.0`. Where the tag never settled it travels unchanged,
            // which is right for both kinds and costs nothing.
            match value.known_tag {
                Some(TAG_INT) | Some(TAG_BOOL) => push_int(state, unit, out),
                Some(TAG_FLOAT) => push_number(state, unit, out),
                _ => push_value(state, unit, RuntimeValue::new(out, value.runtime.tag())),
            }
        }
        "UNARY_NOT" => {
            // `not x` inverts truthiness, and shares `emit_truthy` with
            // `emit_conditional_jump` so `not x` and `if x:` can never disagree.
            let value = pop_value_info(state, unit)?;
            let is_truthy = emit_truthy(state, unit, value)?;
            let is_falsy = state
                .builder
                .build_not(is_truthy, "not_is_falsy")
                .map_err(builder_error)?;
            let out = state
                .builder
                .build_unsigned_int_to_float(is_falsy, state.f64_type, "not_f64")
                .map_err(builder_error)?;
            push_bool(state, unit, out)
        }
        "BINARY_OP" => emit_binary_op_checked(state, unit, instruction, instruction.argrepr.clone()),
        "BINARY_ADD" => emit_binary_op(state, unit, "+"),
        "INPLACE_ADD" => emit_binary_op(state, unit, "+="),
        "BINARY_SUBTRACT" => emit_binary_op(state, unit, "-"),
        "BINARY_MULTIPLY" => emit_binary_op(state, unit, "*"),
        "INPLACE_MULTIPLY" => emit_binary_op(state, unit, "*="),
        "BINARY_FLOOR_DIVIDE" => emit_binary_op_checked(state, unit, instruction, "//".to_owned()),
        "BINARY_MODULO" => emit_binary_op_checked(state, unit, instruction, "%".to_owned()),
        "COMPARE_OP" => emit_compare_op(state, unit, instruction.argrepr.as_str()),
        "CONTAINS_OP" => emit_contains_op(state, unit, instruction),
        "IS_OP" => emit_is_op(state, unit, instruction),
        "STORE_ATTR" => emit_store_attr(state, unit, instruction),
        // Imports are resolved at compile time by `collect_import_aliases`;
        // these only have to keep the value stack balanced. IMPORT_NAME
        // consumes the level and fromlist constants and leaves the module,
        // IMPORT_FROM leaves a member without consuming the module.
        "IMPORT_NAME" => {
            // Resolved by `collect_import_names`, which is the only place that
            // knows how to put the package back on a relative import.
            let source = state
                .import_names
                .get(&(unit.unit_name.clone(), instruction.offset))
                .cloned()
                .unwrap_or_else(|| extract_name(instruction).unwrap_or_default());
            // A module pyib cannot build binds nothing rather than failing the
            // compile or trapping here. Trapping at the import would kill the
            // program at startup for a name it may never use --
            // `platformdirs/unix.py` imports `configparser` at module level and
            // touches it in one method. What the names bind to is poison:
            // reading one traps (see `emit_load`), so the failure lands where
            // the missing module is actually needed.
            //
            // `resolve_unavailable_modules` has already refused outright if the
            // script's own imports are the problem.
            if state.unavailable_modules.contains(&source) {
                let _fromlist = pop_value(state, unit)?;
                let _level = pop_value(state, unit)?;
                return push_number(state, unit, state.f64_type.const_float(0.0));
            }
            if !state.known_modules.contains(&source) {
                return Err(error_at(
                    instruction,
                    format!(
                        "cannot import '{source}': only modules compiled alongside this script \
                         and pyib's builtin modules are supported"
                    ),
                ));
            }
            let _fromlist = pop_value(state, unit)?;
            let _level = pop_value(state, unit)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        // A module-level import binds through the alias map, so the value here
        // is only a placeholder for the store that follows. Inside a function
        // the binding *is* a local, and a class is the one imported thing that
        // has a value pyib can carry -- so give it a real one.
        "IMPORT_FROM" => {
            let resolved = state
                .import_from_symbols
                .get(&(unit.unit_name.clone(), instruction.offset))
                .map(|target| state.resolve_symbol_key(target));
            if let Some(info) = resolved.and_then(|key| state.classes.get(&key)) {
                let index = info.index;
                return push_value(
                    state,
                    unit,
                    RuntimeValue::new(
                        state.f64_type.const_float(index as f64),
                        tag_const(state, TAG_CLASS),
                    ),
                );
            }
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        // The class object itself is never materialised: `collect_classes` has
        // already read everything needed off the bytecode. Push a marker so the
        // matching CALL knows to discard its arguments.
        "LOAD_BUILD_CLASS" => {
            // Through the helper, so the `PUSH_NULL` that precedes every class
            // definition does not leave its marker stranded below this one --
            // the matching CALL removes only one entry.
            push_call_target(unit, CallTarget::BuildClass);
            Ok(())
        }
        // `LIST_TO_TUPLE` is how a star-unpacked call finishes assembling its
        // arguments: the compiler builds a list, extends it with each starred
        // iterable, then converts. Lists and tuples share storage here, and the
        // list being converted was just built by the compiler for this purpose,
        // so retagging it is the whole conversion -- nothing else can be
        // holding it.
        "CALL_INTRINSIC_1" => {
            // CPython's generator epilogue: reached only when a `StopIteration`
            // escapes the body, which it turns into a `RuntimeError`. pyib has
            // no such exception to convert, and normal completion never gets
            // here, so it is a trap rather than a translation.
            if instruction.argrepr.trim() == "INTRINSIC_STOPITERATION_ERROR" {
                return emit_trap(state, "pyib: StopIteration escaped a generator");
            }
            if instruction.argrepr.trim() != "INTRINSIC_LIST_TO_TUPLE" {
                return Err(error_at(
                    instruction,
                    format!("intrinsic '{}' is not supported", instruction.argrepr.trim()),
                ));
            }
            let list = pop_value_info(state, unit)?;
            push_value_info(
                state,
                unit,
                StackValueInfo {
                    runtime: RuntimeValue::new(list.runtime.payload(), tag_const(state, TAG_TUPLE)),
                    known_string_id: None,
                    known_tag: Some(TAG_TUPLE),
                    known_argparser_id: None,
                },
            )
        }
        "CALL_FUNCTION_EX" => emit_call_function_ex(state, unit, instruction),
        // `with cm as name:`. CPython pops the manager and pushes its bound
        // `__exit__` followed by `__enter__()`'s result. pyib has no objects
        // with those methods -- only builtin managers, and a file is its own
        // `__enter__` -- so both slots get the manager itself, and the marker
        // tells the eventual `CALL 3` that it is the exit call.
        "BEFORE_WITH" => {
            let manager = pop_value_info(state, unit)?;
            if !matches!(manager.known_tag, Some(TAG_FILE)) {
                return Err(error_at(
                    instruction,
                    "`with` is only supported for a file from Path.open(); user-defined \
                     context managers need __enter__/__exit__, which pyib does not model",
                ));
            }
            unit.call_targets.push(CallTarget::ContextExit);
            push_value_info(state, unit, manager)?;
            push_value_info(state, unit, manager)
        }
        // The exception path's `__exit__` call. Same answer as the normal one:
        // nothing to release, and falsy so the exception is re-raised.
        "WITH_EXCEPT_START" => push_bool(state, unit, state.f64_type.const_float(0.0)),
        "FORMAT_VALUE" => emit_format_value(state, unit, instruction),
        "BUILD_STRING" => emit_build_string(state, unit, instruction),
        "BUILD_LIST" => emit_build_sequence(state, unit, instruction, TAG_LIST),
        "BUILD_TUPLE" => emit_build_sequence(state, unit, instruction, TAG_TUPLE),
        "UNPACK_SEQUENCE" => emit_unpack_sequence(state, unit, instruction),
        "UNPACK_EX" => emit_unpack_ex(state, unit, instruction),
        "SWAP" => emit_swap(state, unit, instruction),
        "BUILD_MAP" => emit_build_map(state, unit, instruction),
        "BUILD_CONST_KEY_MAP" => emit_build_const_key_map(state, unit, instruction),
        "LIST_EXTEND" => emit_list_extend(state, unit, instruction),
        "BINARY_SUBSCR" => emit_binary_subscr(state, unit, instruction),
        "STORE_SUBSCR" => emit_store_subscr(state, unit, instruction),
        "LOAD_ATTR" | "LOAD_METHOD" => emit_load_attr(state, unit, instruction),
        // 3.12 inlines a comprehension into the enclosing frame, so it borrows
        // the loop variable's slot: this saves the old value, and the
        // `STORE_FAST` after `END_FOR` puts it back. pyib has no unbound
        // locals -- every slot always holds something -- so there is nothing
        // to clear, and the saved value is only ever stored back, never read.
        "LOAD_FAST_AND_CLEAR" => {
            let name = extract_name(instruction)
                .ok_or_else(|| error_at(instruction, "LOAD_FAST_AND_CLEAR is missing a name"))?;
            if unit.local_reprs.contains_key(&name) {
                emit_load_local(state, unit, instruction, &name)
            } else {
                let none = none_value(state);
                push_value(state, unit, none)
            }
        }
        // `LIST_APPEND(n)` pops the element and appends it to the list `n`
        // slots down -- the list stays put while the loop fills it. Popping
        // down to it and pushing back mirrors `emit_swap`, which keeps the
        // compile-time shadow stacks in step for free.
        "LIST_APPEND" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .filter(|value| *value >= 1)
                .ok_or_else(|| error_at(instruction, "LIST_APPEND has an invalid depth"))?;
            let value = pop_value_info(state, unit)?;
            let mut held = Vec::with_capacity(depth - 1);
            for _ in 0..depth - 1 {
                held.push(pop_value_info(state, unit)?);
            }
            let list = pop_value_info(state, unit)?;
            emit_list_append_value(state, unit, list.runtime, value.runtime)?;
            push_value_info(state, unit, list)?;
            for item in held.into_iter().rev() {
                push_value_info(state, unit, item)?;
            }
            Ok(())
        }
        // The generator was built at the call site, so by the time the body
        // runs there is nothing left to do -- and the entry switch skipped
        // past this and its POP_TOP anyway.
        "RETURN_GENERATOR" => push_number(state, unit, state.f64_type.const_float(0.0)),
        // Suspend: record where to come back to, then return the value with
        // `done` clear. The frame keeps the locals and the operand stack, so
        // resuming needs nothing but the switch at the top of the function.
        "YIELD_VALUE" => {
            let frame = unit
                .gen_frame
                .clone()
                .ok_or_else(|| error_at(instruction, "yield outside a generator"))?;
            let resume = state
                .generators
                .get(&unit.unit_name)
                .and_then(|info| info.yield_resume.get(&instruction.offset).copied())
                .ok_or_else(|| error_at(instruction, "yield has no resume point"))?;
            let value = pop_value(state, unit)?;
            state
                .builder
                .build_store(
                    frame.state_ptr,
                    state.i32_type.const_int(resume as u64, false),
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_store(state.gen_done_ptr, state.i32_type.const_zero())
                .map_err(builder_error)?;
            emit_tagged_return(state, value)
        }
        // `iter(x)`, except that a generator is already its own iterator and
        // passes through. `emit_get_iter` makes that same distinction from the
        // compile-time tag, so `yield from` sets its sub-iterator up exactly
        // the way a `for` loop does.
        "GET_ITER" | "GET_YIELD_FROM_ITER" => emit_get_iter(state, unit, instruction),
        "FOR_ITER" => emit_for_iter(state, unit, instruction, next_bb),
        "END_FOR" => Ok(()),
        "SEND" => emit_send(state, unit, instruction, next_bb),
        "END_SEND" => emit_end_send(state, unit),
        // Only reached when `throw()` is resumed into a `yield from`, which
        // pyib does not model. Ordinary iteration never enters this block.
        "CLEANUP_THROW" => emit_trap(state, "pyib: generator.throw() is not supported"),
        "CALL" | "CALL_FUNCTION" | "CALL_METHOD" => emit_call(state, unit, instruction),
        "PUSH_EXC_INFO" => emit_push_exc_info(state, unit),
        "CHECK_EXC_MATCH" => emit_check_exc_match(state, unit),
        "POP_EXCEPT" => emit_pop_except(state, unit),
        "RERAISE" => emit_reraise(state, unit, instruction),
        "RAISE_VARARGS" => emit_raise_varargs(state, unit, instruction),
        "COPY" => emit_copy(state, unit, instruction),
        "LOAD_ASSERTION_ERROR" => emit_load_assertion_error(state, unit),
        "DELETE_NAME" | "DELETE_FAST" => Ok(()),
        "POP_TOP" => {
            let _ = pop_value(state, unit)?;
            Ok(())
        }
        "POP_JUMP_IF_FALSE"
        | "POP_JUMP_FORWARD_IF_FALSE"
        | "POP_JUMP_BACKWARD_IF_FALSE"
        | "POP_JUMP_IF_TRUE"
        | "POP_JUMP_FORWARD_IF_TRUE"
        | "POP_JUMP_BACKWARD_IF_TRUE" => emit_conditional_jump(state, unit, instruction, next_bb),
        "POP_JUMP_IF_NONE" | "POP_JUMP_IF_NOT_NONE" => {
            emit_none_jump(state, unit, instruction, next_bb)
        }
        "JUMP_FORWARD" | "JUMP_BACKWARD" | "JUMP_ABSOLUTE" | "JUMP_BACKWARD_NO_INTERRUPT" => {
            let target = jump_target(instruction)?;
            let target_bb = *unit
                .offset_to_block
                .get(&target)
                .ok_or_else(|| error_at(instruction, format!("jump target {target} not found")))?;
            state
                .builder
                .build_unconditional_branch(target_bb)
                .map_err(builder_error)?;
            Ok(())
        }
        // Names the trailing arguments of the next CALL. No stack effect.
        "KW_NAMES" => {
            let names = instruction
                .argval
                .as_array()
                .ok_or_else(|| error_at(instruction, "KW_NAMES operand is not a tuple"))?
                .iter()
                .map(|value| {
                    value
                        .as_str()
                        .map(str::to_owned)
                        .ok_or_else(|| error_at(instruction, "KW_NAMES entry is not a string"))
                })
                .collect::<Result<Vec<_>, _>>()?;
            unit.pending_kw_names = Some(names);
            Ok(())
        }
        "MAKE_FUNCTION" => {
            // The oparg is a flag set, each bit meaning one more operand was
            // pushed below the code object. Defaults are read separately by
            // `collect_function_defaults`; here they just need popping.
            let flags = instruction.arg.unwrap_or(0);
            if flags & 0x02 != 0 {
                return Err(error_at(
                    instruction,
                    "keyword-only default arguments are not supported",
                ));
            }
            if flags & 0x08 != 0 {
                return Err(error_at(
                    instruction,
                    "closures are not supported by native lowering",
                ));
            }
            let _code_object = pop_value(state, unit)?;
            // 0x01 defaults, 0x04 annotations. Annotations are erased.
            for mask in [0x01, 0x04] {
                if flags & mask != 0 {
                    let _ = pop_value(state, unit)?;
                }
            }
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "RETURN_VALUE" => {
            let ret = pop_value(state, unit)?;
            emit_unit_return(state, unit, ret)?;
            Ok(())
        }
        "BUILD_SLICE" => emit_build_slice(state, unit, instruction),
        "BINARY_SLICE" => emit_binary_slice(state, unit, instruction),
        "RETURN_CONST" => {
            // Not `unwrap_or(0.0)`: swallowing the error here turned an
            // un-interned constant into a silent `return 0`.
            let ret = const_runtime_value(state, instruction)?;
            emit_unit_return(state, unit, ret)?;
            Ok(())
        }
        _ => Err(error_at(
            instruction,
            "opcode is not supported by native lowering",
        )),
    }
}

pub(crate) fn emit_build_slice<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let argc = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "BUILD_SLICE missing arg"))?;
    if argc != 2 && argc != 3 {
        return Err(error_at(
            instruction,
            format!("BUILD_SLICE supports 2 or 3 arguments, got {argc}"),
        ));
    }

    let step = if argc == 3 {
        let step_none = unit.none_stack.last().copied().unwrap_or(false);
        let step_val = pop_value_info(state, unit)?;
        (step_val, step_none)
    } else {
        let fake = RuntimeValue::new(state.f64_type.const_float(1.0), tag_const(state, TAG_FLOAT));
        (
            StackValueInfo {
                runtime: fake,
                known_string_id: None,
                known_tag: Some(TAG_FLOAT),
                known_argparser_id: None,
            },
            true,
        )
    };

    let end_none = unit.none_stack.last().copied().unwrap_or(false);
    let end_val = pop_value_info(state, unit)?;
    let start_none = unit.none_stack.last().copied().unwrap_or(false);
    let start_val = pop_value_info(state, unit)?;

    let slice_id = unit.next_slice_id;
    unit.next_slice_id += 1;

    let alloc_f64 = |name: &str| -> Result<_, String> {
        state
            .builder
            .build_alloca(state.f64_type, name)
            .map_err(builder_error)
    };
    let alloc_i32 = |name: &str| -> Result<_, String> {
        state
            .builder
            .build_alloca(state.i32_type, name)
            .map_err(builder_error)
    };

    let start_val_ptr = alloc_f64(&format!("slice{slice_id}_start_val"))?;
    let start_tag_ptr = alloc_i32(&format!("slice{slice_id}_start_tag"))?;
    let end_val_ptr = alloc_f64(&format!("slice{slice_id}_end_val"))?;
    let end_tag_ptr = alloc_i32(&format!("slice{slice_id}_end_tag"))?;
    let step_val_ptr = alloc_f64(&format!("slice{slice_id}_step_val"))?;
    let step_tag_ptr = alloc_i32(&format!("slice{slice_id}_step_tag"))?;
    let start_none_ptr = alloc_i32(&format!("slice{slice_id}_start_none"))?;
    let end_none_ptr = alloc_i32(&format!("slice{slice_id}_end_none"))?;
    let step_none_ptr = alloc_i32(&format!("slice{slice_id}_step_none"))?;

    state
        .builder
        .build_store(start_val_ptr, start_val.runtime.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(start_tag_ptr, start_val.runtime.tag())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(end_val_ptr, end_val.runtime.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(end_tag_ptr, end_val.runtime.tag())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(step_val_ptr, step.0.runtime.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(step_tag_ptr, step.0.runtime.tag())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(
            start_none_ptr,
            state.i32_type.const_int(start_none as u64, false),
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_store(
            end_none_ptr,
            state.i32_type.const_int(end_none as u64, false),
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_store(
            step_none_ptr,
            state.i32_type.const_int(step.1 as u64, false),
        )
        .map_err(builder_error)?;

    unit.slice_slots.insert(
        slice_id,
        SliceSlots {
            start_val: start_val_ptr,
            start_tag: start_tag_ptr,
            end_val: end_val_ptr,
            end_tag: end_tag_ptr,
            step_val: step_val_ptr,
            step_tag: step_tag_ptr,
            start_none: start_none_ptr,
            end_none: end_none_ptr,
            step_none: step_none_ptr,
        },
    );

    let slice_marker = RuntimeValue::new(
        state
        .builder
        .build_unsigned_int_to_float(
        state.i32_type.const_int(slice_id as u64, false),
        state.f64_type,
        "slice_id_f64",
        )
        .map_err(builder_error)?,
        tag_const(state, TAG_SLICE),
    );

    let is_slice_none = start_none || end_none || step.1;
    push_value(state, unit, slice_marker)?;
    if is_slice_none {
        if let Some(entry) = unit.none_stack.last_mut() {
            *entry = true;
        }
    }
    if let Some(entry) = unit.known_slice_stack.last_mut() {
        *entry = Some(slice_id);
    }
    Ok(())
}
