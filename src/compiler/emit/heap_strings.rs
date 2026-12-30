use super::*;

// Heap-backed runtime strings.
//
// Every string value is `TAG_STRING` with its `value` slot holding an integer id
// into a pair of module-global tables:
//   * `pyib_string_ptrs`    - `char**`, each entry a NUL-terminated byte buffer
//   * `pyib_string_lengths` - `i32*`, the character count of each string
//
// Compile-time string constants occupy ids `0..num_string_constants` and are
// preloaded at program start (their buffers point at static globals). Values
// produced at runtime (`str(n)`, concatenation, f-strings) allocate a fresh
// buffer with `malloc` and are appended with ids `>= num_string_constants`; the
// tables grow via `realloc`, mirroring the list/dict id tables. Strings are
// immutable, so buffers are never mutated in place and are intentionally leaked
// (the process is short-lived).

/// Populate the string table with the compile-time constants. Emitted once at
/// the start of `main`, before `py_main` runs.
///
/// The constants become two module-global arrays -- the buffers and their
/// lengths -- handed to the runtime in one call. The table borrows those
/// pointers rather than copying, so the buffers stay the static globals they
/// already were.
pub(crate) fn emit_string_table_init<'ctx>(state: &mut CompilerState<'ctx>) -> Result<(), String> {
    state.builder.build_call(state.rt.get("pyib_bigint_init"), &[], "")
        .map_err(builder_error)?;
    let count = state.num_string_constants;
    if count == 0 {
        // No constants: the tables stay null with capacity 0 and grow lazily.
        return Ok(());
    }

    let string_values = state.string_values.clone();
    let mut buffers = Vec::with_capacity(count);
    let mut lengths = Vec::with_capacity(count);
    for (index, text) in string_values.iter().enumerate() {
        // LLVMBuildGlobalStringPtr takes a C string and truncates at the first
        // embedded NUL. Keep the explicit byte length, or the runtime reads
        // beyond that truncated global using the full Python string length.
        let bytes = state.context.const_string(text.as_bytes(), true);
        let buffer = state.module.add_global(bytes.get_type(), None, &format!("str_data_{index}"));
        buffer.set_initializer(&bytes);
        buffer.set_constant(true);
        buffer.set_linkage(Linkage::Internal);
        buffers.push(buffer.as_pointer_value());
        // Bytes, matching what `pyib_str_adopt` records for a runtime string.
        //
        // This was the character count, on the reasoning that the two agree for
        // ASCII. They do -- but every byte operation in the runtime reads this
        // field as a length to `memcpy` or `memcmp`, so for a non-ASCII constant
        // it copied too few bytes and sheared the last character in half.
        // `len()` is the one caller that wants characters, and it counts them
        // from the bytes; see `pyib_str_char_count`.
        lengths.push(state.i32_type.const_int(text.len() as u64, false));
    }

    let buffers_global = state.module.add_global(
        state.ptr_type.array_type(count as u32),
        None,
        "pyib_string_constants",
    );
    buffers_global.set_initializer(&state.ptr_type.const_array(&buffers));
    buffers_global.set_constant(true);
    buffers_global.set_linkage(Linkage::Internal);

    let lengths_global = state.module.add_global(
        state.i32_type.array_type(count as u32),
        None,
        "pyib_string_constant_lengths",
    );
    lengths_global.set_initializer(&state.i32_type.const_array(&lengths));
    lengths_global.set_constant(true);
    lengths_global.set_linkage(Linkage::Internal);

    state
        .builder
        .build_call(
            state.rt.get("pyib_str_table_init"),
            &[
                buffers_global.as_pointer_value().into(),
                lengths_global.as_pointer_value().into(),
                state.i32_type.const_int(count as u64, false).into(),
            ],
            "str_table_init",
        )
        .map_err(builder_error)?;

    // Where the interner put "None", "True" and "False". `pyib_str_of` renders
    // a None or a bool as one of these ids, and only this side knows them.
    state
        .builder
        .build_call(
            state.rt.get("pyib_str_wellknown_init"),
            &[
                state
                    .i32_type
                    .const_int(state.none_string_id as u64, false)
                    .into(),
                state
                    .i32_type
                    .const_int(state.true_string_id as u64, false)
                    .into(),
                state
                    .i32_type
                    .const_int(state.false_string_id as u64, false)
                    .into(),
            ],
            "str_wellknown_init",
        )
        .map_err(builder_error)?;
    Ok(())
}


/// `len(s)` for a string whose text is not known at compile time.
///
/// Separate from `emit_string_len`, which reads the table field directly: that
/// field is a *byte* count, and `len()` is the one operation Python defines over
/// characters. `pyib_str_char_count` walks the bytes.
pub(crate) fn emit_string_char_count<'ctx>(
    state: &CompilerState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_str_char_count"),
            &[value.into()],
            "str_char_count",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_char_count returned void".to_owned())?
        .into_int_value())
}

/// Hand the collector everything it cannot find for itself.
///
/// DESIGN.md#memory Layer 2. What is registered is exactly what the *generated module*
/// owns rather than the runtime: the module globals, which are the root set a
/// module body's loop is collected against; the exception tables, which hold a
/// message string and an args tuple per instance; and `os.environ`'s dict,
/// which lives in an internal global rather than a named one. (The object table
/// used to be registered here too and is the runtime's own now.)
///
/// The globals go across as two arrays of *pointers* rather than as values,
/// because the collector reads them at every collection and they are rebound
/// between collections -- what it needs is where they live, not what they hold
/// at the moment `main` starts.
pub(crate) fn emit_gc_init<'ctx>(
    state: &mut CompilerState<'ctx>,
    uses_environ: bool,
) -> Result<(), String> {
    // A stable order, since a HashMap's is not: two compiles of the same
    // program should produce the same module.
    //
    // A complex-slotted global is left out: its value slot holds a real part
    // rather than a row id, and there is no row behind it to keep alive. Handing
    // it over would have the collector read that double as a complex id and mark
    // whatever row the bit pattern lands on. See `complex_globals` in `entry.rs`.
    let mut globals: Vec<(&String, &(PointerValue<'ctx>, PointerValue<'ctx>))> = state
        .module_globals
        .iter()
        .filter(|(name, _)| !state.complex_globals.contains_key(*name))
        .collect();
    globals.sort_by(|left, right| left.0.cmp(right.0));
    let count = globals.len();

    let value_ptrs: Vec<PointerValue<'ctx>> = globals.iter().map(|(_, (value, _))| *value).collect();
    let tag_ptrs: Vec<PointerValue<'ctx>> = globals.iter().map(|(_, (_, tag))| *tag).collect();

    let values_global = state.module.add_global(
        state.ptr_type.array_type(count as u32),
        None,
        "pyib_gc_global_value_slots",
    );
    values_global.set_initializer(&state.ptr_type.const_array(&value_ptrs));
    values_global.set_constant(true);
    values_global.set_linkage(Linkage::Internal);

    let tags_global = state.module.add_global(
        state.ptr_type.array_type(count as u32),
        None,
        "pyib_gc_global_tag_slots",
    );
    tags_global.set_initializer(&state.ptr_type.const_array(&tag_ptrs));
    tags_global.set_constant(true);
    tags_global.set_linkage(Linkage::Internal);

    state
        .builder
        .build_call(
            state.rt.get("pyib_gc_init"),
            &[
                values_global.as_pointer_value().into(),
                tags_global.as_pointer_value().into(),
                state.i32_type.const_int(count as u64, false).into(),
            ],
            "gc_init",
        )
        .map_err(builder_error)?;

    // The object table needed a registration call here while it was the
    // generated module's. `collect.c` reads it directly now that it is the
    // runtime's own, so there is nothing to hand over.

    // The function-defaults table: one payload per function index, each the
    // packed id of the tuple the `def` built. Marked as a root, since nothing
    // else names those tuples -- a global default (`bodies=SYSTEM`) would
    // otherwise be swept at the first safepoint and the call that reads it back
    // would read a recycled row.
    {
        let count = state.default_indices.len().max(1);
        // The table is an array global; the runtime reads it as `const double *`,
        // so hand over the address of its first element.
        let first = unsafe {
            state.builder.build_in_bounds_gep(
                state.f64_type,
                state.fn_defaults_ptr,
                &[state.i32_type.const_zero(), state.i32_type.const_zero()],
                "fn_defaults_elem0",
            )
        }
        .map_err(builder_error)?;
        state
            .builder
            .build_call(
                state.rt.get("pyib_gc_register_defaults"),
                &[
                    first.into(),
                    state.i32_type.const_int(count as u64, false).into(),
                ],
                "gc_defaults",
            )
            .map_err(builder_error)?;
    }
    if state.uses_exceptions {
        state
            .builder
            .build_call(
                state.rt.get("pyib_gc_register_exceptions"),
                &[
                    state.exc_messages_ptr.into(),
                    state.exc_args_ptr.into(),
                    state.exc_causes_ptr.into(),
                    state.next_exc_id_ptr.into(),
                    state.exc_value_ptr.into(),
                    state.exc_current_value_ptr.into(),
                    // What the sweep needs to hand a row back: the class column
                    // it marks dead, the generation it bumps, the link column
                    // the free list runs through, and the head that
                    // `pyib_new_exception` reads.
                    state.exc_codes_ptr.into(),
                    state.exc_gens_ptr.into(),
                    state.exc_links_ptr.into(),
                    state.exc_free_head_ptr.into(),
                ],
                "gc_exceptions",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_call(
                state.rt.get("pyib_gc_register_exception_objects"),
                &[state.exc_objects_ptr.into()],
                "",
            )
            .map_err(builder_error)?;
    }

    // A suspended generator's locals live in the frame buffers, which are the
    // generated module's own tables -- so the collector is handed the addresses
    // of those globals, plus one slot count per generator *kind*, which is what
    // says how much of a frame holds tagged values. `local_count` is that
    // number: it was grown to the lowered function's local count before any
    // unit compiled, so it covers `degen`'s spills as well as the named locals.
    if !state.generators.is_empty() {
        let mut counts: Vec<IntValue<'ctx>> =
            vec![state.i32_type.const_zero(); state.generators.len()];
        for info in state.generators.values() {
            counts[info.index as usize] = state.i32_type.const_int(info.local_count as u64, false);
        }
        let counts_global = state.module.add_global(
            state.i32_type.array_type(counts.len() as u32),
            None,
            "pyib_gc_gen_slot_counts",
        );
        counts_global.set_initializer(&state.i32_type.const_array(&counts));
        counts_global.set_constant(true);
        counts_global.set_linkage(Linkage::Internal);
        let count = counts.len();
        state
            .builder
            .build_call(
                state.rt.get("pyib_gc_register_generators"),
                &[
                    state.gen_values_ptr.into(),
                    state.gen_tags_ptr.into(),
                    state.gen_kind_ptr.into(),
                    state.gen_done_flags_ptr.into(),
                    state.next_gen_id_ptr.into(),
                    counts_global.as_pointer_value().into(),
                    state.i32_type.const_int(count as u64, false).into(),
                    // The release path, which the sweep shares with the step
                    // that finishes a generator: the free list is threaded
                    // through the `state` column, so that is what `links` is.
                    state.gen_generation_ptr.into(),
                    state.gen_state_ptr.into(),
                    state.gen_free_head_ptr.into(),
                ],
                "gc_generators",
            )
            .map_err(builder_error)?;
    }

    // `os.environ` lives in an internal global rather than a named one, so it
    // is not in the module-globals table above. Registered by pointer to its
    // index -- only when the program uses it, since otherwise the global holds
    // a zero that names some real dict.
    if uses_environ {
        state
            .builder
            .build_call(
                state.rt.get("pyib_gc_register_environ"),
                &[state.env_dict_ptr.into()],
                "gc_environ",
            )
            .map_err(builder_error)?;
    }
    Ok(())
}

/// Load the byte-buffer pointer for string `id`.
pub(crate) fn emit_string_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    let base = state
        .builder
        .build_load(state.ptr_type, state.string_ptrs_ptr, "string_ptrs_base")
        .map_err(builder_error)?
        .into_pointer_value();
    // `id` is already the row: the call site ran `emit_id_index`, which masks
    // the generation off. The string table recycles its rows, which is why the
    // mask has to happen somewhere; it is at the conversion, not here.
    let slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.ptr_type, base, &[id], "string_ptr_slot")
            .map_err(builder_error)?
    };
    Ok(state
        .builder
        .build_load(state.ptr_type, slot, "string_ptr")
        .map_err(builder_error)?
        .into_pointer_value())
}

/// Load the character length of string `id`.
pub(crate) fn emit_string_len<'ctx>(
    state: &CompilerState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let base = state
        .builder
        .build_load(state.ptr_type, state.string_lengths_ptr, "string_lengths_base")
        .map_err(builder_error)?
        .into_pointer_value();
    let slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.i32_type, base, &[id], "string_len_slot")
            .map_err(builder_error)?
    };
    Ok(state
        .builder
        .build_load(state.i32_type, slot, "string_len")
        .map_err(builder_error)?
        .into_int_value())
}

/// Append a freshly built buffer to the string table, returning the new id as a
/// float (ready to store in a `TAG_STRING` value slot).
///
/// This used to write the table itself -- grow it, then store the pointer and
/// the length. That made the emitter a *second* writer alongside
/// `pyib_str_adopt`, and the two drifted the moment the table grew a third
/// column for cached character counts: strings built here left that slot
/// unwritten, so `len(os.path.basename("/a/bc"))` came back 0. Handing the
/// buffer to the runtime instead leaves one writer, which is the only way the
/// columns cannot disagree.
pub(crate) fn emit_register_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    buffer: PointerValue<'ctx>,
    length: IntValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_str_adopt"),
            &[buffer.into(), length.into()],
            "str_adopt",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_adopt returned void".to_owned())?
        .into_float_value())
}

/// `str(n)`, and every f-string interpolation of a number.
/// `pyib_str_from_number` in runtime/strings.c, which renders the shortest
/// decimal that reads back as the same double -- CPython's rule -- and holds
/// the reason a whole float still prints as `42` rather than `42.0`.
pub(crate) fn emit_number_to_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_str_from_number"),
            &[value.into()],
            "str_from_number",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_from_number returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

/// Apply a constant f-string format spec. Parsing and rendering live in the C
/// runtime so fixed-point, grouping and integer bases share one implementation.
pub(crate) fn emit_format_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: StackValueInfo<'ctx>,
    spec: &str,
    conversion: u8,
) -> Result<RuntimeValue<'ctx>, String> {
    let spec_ptr = state
        .builder
        .build_global_string_ptr(spec, "fstring_spec")
        .map_err(builder_error)?
        .as_pointer_value();
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_str_format_value"),
            &[
                value.runtime.payload().into(),
                value.runtime.tag().into(),
                spec_ptr.into(),
                state.i32_type.const_int(spec.len() as u64, false).into(),
                state.i32_type.const_int(conversion as u64, false).into(),
            ],
            "format_value",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_format_value returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

/// `int(s)` / `float(s)`: parse a string's bytes into a number.
///
/// Both used to truncate the payload as a float, and a string's payload is its
/// table id -- so `int("42")` gave back whichever id `"42"` happened to occupy.
/// libc does the parsing; the work here is deciding whether it consumed the
/// whole string, since a partial parse is a `ValueError` in CPython rather than
/// the prefix's value.
pub(crate) fn emit_string_to_number<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    subject: RuntimeValue<'ctx>,
    want_int: bool,
) -> Result<FloatValue<'ctx>, String> {
    // `pyib_str_parse_number` in runtime/strings.c does the parsing and the
    // whole-string check; only the ValueError stays here, because the runtime
    // cannot build a Python exception. Same split as `pyib_str_find`.
    let out_slot = entry_alloca(state, state.f64_type, "parse_out")?;
    let valid = state
        .builder
        .build_call(
            state.rt.get("pyib_str_parse_number"),
            &[
                subject.payload().into(),
                state
                    .context
                    .bool_type()
                    .const_int(want_int as u64, false)
                    .into(),
                out_slot.into(),
            ],
            "parse_number",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_parse_number returned void".to_owned())?
        .into_int_value();
    let parsed = state
        .builder
        .build_load(state.f64_type, out_slot, "parse_value")
        .map_err(builder_error)?
        .into_float_value();

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for a numeric conversion"))?;
    let bad_bb = state.context.append_basic_block(function, "parse_bad");
    let ok_bb = state.context.append_basic_block(function, "parse_ok");
    state
        .builder
        .build_conditional_branch(valid, ok_bb, bad_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(bad_bb);
    if state.uses_exceptions {
        // CPython names the offending text, so the message is built here rather
        // than interned whole.
        let prefix = runtime_string_value(
            state,
            string_id(
                state,
                if want_int {
                    "invalid literal for int() with base 10: "
                } else {
                    "could not convert string to float: "
                },
            )?,
        )?;
        let quote = runtime_string_value(state, string_id(state, "'")?)?;
        let opened = emit_runtime_concat(state, prefix, quote)?;
        let with_text = emit_runtime_concat(state, opened, subject)?;
        let message = emit_runtime_concat(state, with_text, quote)?;
        let code = state.i32_type.const_int(EXC_CODE_VALUE, false);
        let instance = emit_construct_exception(
            state,
            unit,
            code,
            &[StackValueInfo {
                runtime: message,
                known_tag: Some(TAG_STRING),
                known_string_id: None,
                known_argparser_id: None,
            known_global_name: None,
            }],
        )?;
        // exception table id
        let instance_id = emit_id_index(state, instance.payload(), "parse_error_instance")?;
        store_raised(state, code, instance_id)?;
        emit_raise_transfer(state, unit, instruction)?;
    } else {
        // Nothing could catch it, so the program stops here -- silently, the
        // same way `list.remove` of an absent value does.
        state
            .builder
            .build_call(
                state.exit_fn,
                &[state.i32_type.const_int(1, false).into()],
                "parse_bad_exit",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
    }

    state.builder.position_at_end(ok_bb);
    Ok(parsed)
}

/// Convert any value to its `str()` representation.
pub(crate) fn emit_to_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let known = value
        .known_tag
        .or_else(|| value.runtime.tag().get_zero_extended_constant());
    match known {
        // A Path's payload is a string id, so its text is the value itself.
        Some(TAG_STRING) if state.classes.values().any(|info| info.native_str) => emit_to_string_runtime(state, value.runtime),
        Some(TAG_STRING) | Some(TAG_PATH) => Ok(RuntimeValue::new(
            value.runtime.payload(),
            tag_const(state, TAG_STRING)),
        ),
        Some(TAG_BOOL) => Ok(RuntimeValue::new(
            emit_bool_string_id(state, value.runtime.payload())?,
            tag_const(state, TAG_STRING),
        )),
        // A float renders through the shortest-round-trip search; an int is
        // integral and goes straight to decimal. That difference is the whole
        // observable point of the split: `42` against `42.0`.
        Some(TAG_FLOAT) => emit_number_to_string(state, value.runtime.payload()),
        Some(TAG_INT) | Some(TAG_BIGINT) | Some(TAG_LIST) | Some(TAG_TUPLE) | Some(TAG_DICT)
        | Some(TAG_SET) | Some(TAG_RANGE) | Some(TAG_CLASS) => emit_to_string_runtime(state, value.runtime),
        Some(TAG_NONE) => Ok(RuntimeValue::new(
            state.f64_type.const_float(state.none_string_id as f64),
            tag_const(state, TAG_STRING),
        )),
        // An exception renders as its message, which was built when the
        // instance was. Several constructor arguments render as the args tuple
        // in CPython, which needs a list to format: those keep an empty
        // message here, and only `print(e)` shows them.
        Some(TAG_EXCEPTION) => {
            if state.module.get_function("pyib_exc_text_dispatch").is_some() {
                let text = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_exc_text_of"),
                        &[value.runtime.payload().into(), state.i32_type.const_zero().into()],
                        "str_exc_text",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_exc_text_of returned void".to_owned())?
                    .into_float_value();
                Ok(RuntimeValue::new(text, tag_const(state, TAG_STRING)))
            } else {
                // exception table id
                let id = emit_id_index(state, value.runtime.payload(), "str_exc_id")?;
                let message = emit_exc_value_field(state, state.exc_messages_ptr, id, "str_exc_message")?;
                Ok(RuntimeValue::new(message, tag_const(state, TAG_STRING)))
            }
        }
        // An instance renders through `__str__`, falling back to `__repr__`,
        // which is the same dispatch function the printer holds -- so `str(a)`,
        // `f"{a}"` and `print(a)` cannot disagree. A program whose classes
        // define neither has no dispatch function and keeps the refusal.
        Some(TAG_OBJECT) => match emit_dunder_str(state, value.runtime)? {
            Some(text) => Ok(text),
            None => emit_to_string_runtime(state, value.runtime),
        },
        Some(TAG_BYTES) | Some(TAG_BYTEARRAY) | Some(TAG_MEMORYVIEW) | Some(TAG_MODULE) | Some(TAG_ARRAY) | Some(TAG_COMPLEX) | Some(TAG_NOTIMPLEMENTED) => emit_to_string_runtime(state, value.runtime),
        Some(other) => Err(format!(
            "str() of a value with tag {other} is not supported"
        )),
        None => emit_to_string_runtime(state, value.runtime),
    }
}

pub(crate) fn emit_bool_string_id<'ctx>(
    state: &CompilerState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    let is_true = state
        .builder
        .build_float_compare(FloatPredicate::ONE, value, state.f64_type.const_float(0.0), "bool_str_true")
        .map_err(builder_error)?;
    Ok(state
        .builder
        .build_select(
            is_true,
            state.f64_type.const_float(state.true_string_id as f64),
            state.f64_type.const_float(state.false_string_id as f64),
            "bool_str_id",
        )
        .map_err(builder_error)?
        .into_float_value())
}

/// Runtime `str()` dispatch when the value's tag is not known at compile time.
///
/// `pyib_str_of` in runtime/strings.c. This was seven basic blocks of tag
/// comparisons emitted at every such call site; the dispatch is the same one
/// `pyib_print_value` already does next door, and keeping the two as neighbours
/// in C is what makes it obvious they agree on a Path and an exception.
///
/// The *known*-tag cases deliberately stay in `emit_to_string`: with a constant
/// tag this folds to a single arm, and then the call would be the whole cost --
/// the lesson the printer port recorded under *The runtime moves out*.
pub(crate) fn emit_to_string_runtime<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_str_of"),
            &[value.payload().into(), value.tag().into()],
            "str_of",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_of returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_STRING)))
}

/// `a + b` on two strings. `pyib_str_concat` in runtime/strings.c.
///
/// This had nine call sites, each emitting the same two memcpys and a
/// terminator store, so it is the largest per-call-site duplication left in the
/// string paths.
pub(crate) fn emit_runtime_concat<'ctx>(
    state: &mut CompilerState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let value = state
        .builder
        .build_call(
            state.rt.get("pyib_str_concat"),
            &[lhs.payload().into(), rhs.payload().into()],
            "str_concat",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_concat returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(value, tag_const(state, TAG_STRING)))
}

/// `s * n` on a string. `pyib_str_repeat` in runtime/strings.c.
pub(crate) fn emit_runtime_repeat<'ctx>(
    state: &mut CompilerState<'ctx>,
    subject: RuntimeValue<'ctx>,
    count: FloatValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let count_i32 = state
        .builder
        .build_float_to_signed_int(count, state.i32_type, "repeat_count")
        .map_err(builder_error)?;
    let value = state
        .builder
        .build_call(
            state.rt.get("pyib_str_repeat"),
            &[subject.payload().into(), count_i32.into()],
            "str_repeat",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_str_repeat returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(value, tag_const(state, TAG_STRING)))
}
