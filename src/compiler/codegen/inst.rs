use super::*;

pub(super) fn emit_inst<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    func: &ir::Func,
    inst: &ir::Inst,
    // Where this instruction sits, which `released_exceptions` names its sites
    // by: an `ExcHandled` is a program point rather than a value.
    (block_id, inst_index): (ir::BlockId, usize),
    region: &FrameRegion<'ctx>,
    slots: &[Slot<'ctx>],
    values: &mut HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    dict_updates: &HashMap<usize, ir::ValueId>,
    dict_indices: &mut HashMap<ir::ValueId, IntValue<'ctx>>,
    iters: &mut HashMap<ir::ValueId, IteratorSlots<'ctx>>,
    ranges: &mut HashMap<ir::ValueId, (FloatValue<'ctx>, FloatValue<'ctx>, FloatValue<'ctx>)>,
    // The parser ids minted while emitting, keyed by the value that built each
    // one. A use finds its entry through `origins`, which is what carries the id
    // across a block edge and through a global -- the payload cannot, being a
    // memory read by then.
    argparsers: &mut HashMap<ir::ValueId, usize>,
    csv_delimiters: &mut HashMap<ir::ValueId, u64>,
    // The index-loop rewrite's state: which `enumerate`/`zip` calls the
    // pre-scan proved are consumed directly by an unpacking `for`, and the
    // source lists each call will iterate. See `enumerate_index_loops`.
    call_loops: &HashMap<ir::ValueId, Vec<ir::ValueId>>,
    enumerate_sources: &mut HashMap<ir::ValueId, Vec<RuntimeValue<'ctx>>>,
    index_loops: &mut HashMap<ir::ValueId, (FloatValue<'ctx>, Vec<RuntimeValue<'ctx>>)>,
    // The complex values the pre-scan proved need no row, and the `(re, im)`
    // pairs standing in for them. See `unboxed_complexes`.
    unboxed_complex: &HashSet<ir::ValueId>,
    complex_parts: &mut HashMap<ir::ValueId, (FloatValue<'ctx>, FloatValue<'ctx>)>,
    // The `ExcHandled` sites where the exception being handled may be released
    // -- see `escape::handled_exceptions`.
    released_exceptions: &std::collections::BTreeSet<(ir::BlockId, usize)>,
    origins: &ir::origin::Origins,
    tags: &ir::tags::TagInfo,
    degen: Option<&ir::degen::Degen>,
) -> Result<(), String> {
    match inst {
        // The value the step that resumed this generator delivered. The pair is
        // a module global rather than a frame slot because it belongs to the
        // *step*, not to the generator: it is written immediately before the
        // call and read as the first thing the resume block does, so no second
        // generator can run in between.
        ir::Inst::SentValue { dst } => {
            let value = state
                .builder
                .build_load(state.f64_type, emit_exec_field_ptr(state, ExecField::GenSentValue)?, "gen_sent_value")
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::GenSentTag)?, "gen_sent_tag")
                .map_err(builder_error)?
                .into_int_value();
            values.insert(*dst, RuntimeValue::new(value, tag));
        }
        // `yield from`'s own send: the value the delegating step passes down,
        // written where the step that reads it will find it.
        ir::Inst::SetSent { val } => {
            let value = lookup(values, *val, &func.name)?;
            state
                .builder
                .build_store(emit_exec_field_ptr(state, ExecField::GenSentValue)?, value.payload())
                .map_err(builder_error)?;
            state
                .builder
                .build_store(emit_exec_field_ptr(state, ExecField::GenSentTag)?, value.tag())
                .map_err(builder_error)?;
        }
        ir::Inst::Const { dst, value } => {
            // A complex constant is a row like any other value -- unless the
            // pre-scan proved nothing wants the row, in which case it is two
            // literals and no table traffic at all.
            if let (ir::Const::Complex(re, im), true) = (value, unboxed_complex.contains(dst)) {
                complex_parts.insert(
                    *dst,
                    (
                        state.f64_type.const_float(*re),
                        state.f64_type.const_float(*im),
                    ),
                );
                return Ok(());
            }
            let runtime = emit_const(state, scratch, value)?;
            // A constant tuple is the one constant that allocates -- see
            // `emit_const`, which builds it row and all. Nothing else here is
            // ever in the region's set, so this call costs nothing for them.
            region.track(state, *dst, runtime)?;
            values.insert(*dst, runtime);
        }
        ir::Inst::LoadLocal { dst, local } => {
            let slot = &slots[local.0 as usize];
            let value = state
                .builder
                .build_load(state.f64_type, slot.value, "ir_load")
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_load(state.i32_type, slot.tag, "ir_load_tag")
                .map_err(builder_error)?
                .into_int_value();
            values.insert(*dst, RuntimeValue::new(value, tag));
        }
        ir::Inst::LoadGlobal { dst, name } => {
            let (value_ptr, tag_ptr) = global_slot(state, scratch, name)?;
            // A two-slot global reads back as the two doubles it was stored as:
            // no table row is touched, and with the pre-scan's blessing no row
            // is built either. `complex_parts_globals` is what makes the second
            // half of `deliver_complex` unreachable for one of these -- a name
            // with a reader that wants the row is not two-slot in the first
            // place -- so this really is the end of the table traffic rather
            // than a move of it.
            if let Some(im_ptr) = complex_global_slot(state, scratch, name) {
                let re = state
                    .builder
                    .build_load(state.f64_type, value_ptr, "ir_load_global_re")
                    .map_err(builder_error)?
                    .into_float_value();
                let im = state
                    .builder
                    .build_load(state.f64_type, im_ptr, "ir_load_global_im")
                    .map_err(builder_error)?
                    .into_float_value();
                return deliver_complex(
                    state,
                    *dst,
                    (re, im),
                    unboxed_complex,
                    complex_parts,
                    values,
                    region,
                );
            }
            let value = state
                .builder
                .build_load(state.f64_type, value_ptr, "ir_load_global")
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_load(state.i32_type, tag_ptr, "ir_load_global_tag")
                .map_err(builder_error)?
                .into_int_value();
            values.insert(*dst, RuntimeValue::new(value, tag));
        }
        ir::Inst::CheckBound { val, name } => {
            let local = name.strip_prefix(ir::lower::UNBOUND_LOCAL_PREFIX);
            let value = lookup(values, *val, &func.name)?;
            let unbound = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
                value.tag(), tag_const(state, TAG_UNSET), "binding_unbound").map_err(builder_error)?;
            let (exception, message) = match local {
                Some(local) => ("UnboundLocalError", ir::lower::unbound_local_message(local)),
                None => {
                    let bare = name.rsplit(':').next().unwrap_or(name);
                    ("NameError", format!("name '{bare}' is not defined"))
                }
            };
            let code = state.exc_classes.builtin_code(exception)
                .ok_or_else(|| format!("missing native {exception}"))?;
            if state.uses_exceptions {
                emit_condition_error_check(state, scratch, &placeholder_instruction("LOAD_GLOBAL", 0),
                    unbound, code, &message)?;
            } else {
                // Nothing can catch it: end as CPython's uncaught exception
                // does, with its last traceback line and status 1.
                let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
                    .ok_or("no function for an unbound check")?;
                let raise = state.context.append_basic_block(function, "unbound_exit");
                let ok = state.context.append_basic_block(function, "bound");
                state.builder.build_conditional_branch(unbound, raise, ok).map_err(builder_error)?;
                state.builder.position_at_end(raise);
                emit_trap(state, &format!("{exception}: {message}"))?;
                state.builder.position_at_end(ok);
            }
        }
        // The function value a `def` produces: its compile-time index under
        // `TAG_FUNCTION`, so a later `CallValue` on it runs the right body.
        // `func` is already the qualified name the index is keyed on. A
        // generator or a class body has no index -- the former is called by
        // name and never read as a value, the latter is consumed by the class
        // creation -- so those keep the placeholder the emitter pushed.
        ir::Inst::MakeFunction { dst, func: qualname, defaults, kwdefaults } => {
            if defaults.is_some() || kwdefaults.is_some() {
                let positional = match defaults {
                    Some(value) => lookup(values, *value, &func.name)?,
                    None => emit_build_tuple_value(state, scratch, &[])?,
                };
                let keyword = match kwdefaults {
                    Some(value) => lookup(values, *value, &func.name)?,
                    None => RuntimeValue::new(allocate_dict(state, scratch)?, tag_const(state, TAG_DICT)),
                };
                let bundle = emit_build_tuple_value(state, scratch, &[positional, keyword])?;
                let index = *state.default_indices.get(qualname)
                    .ok_or_else(|| format!("'{qualname}' has no defaults index"))?;
                let slot = unsafe { state.builder.build_in_bounds_gep(state.f64_type,
                    state.fn_defaults_ptr, &[state.i32_type.const_int(index, false)], "fn_defaults_slot") }
                    .map_err(builder_error)?;
                state.builder.build_store(slot, bundle.payload()).map_err(builder_error)?;
            }
            match state.function_indices.get(qualname).copied() {
                Some(index) => {
                    // The defaults tuple the `def` built goes into the
                    // function-defaults table, one slot per function index.
                    // The collector marks the table as a root, so the tuple --
                    // and whatever it names -- lives as long as the program,
                    // which is CPython's rule: defaults are evaluated once, at
                    // the definition, and every defaulted call reads that value.
                    values.insert(
                        *dst,
                        RuntimeValue::new(
                            state.f64_type.const_float(index as f64),
                            tag_const(state, TAG_FUNCTION),
                        ),
                    );
                }
                None => {
                    // Generators are called by name, so their value remains a
                    // placeholder. Their defaults were stored above using the
                    // independent defaults index shared with plain functions.
                    values.insert(
                        *dst,
                        RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_FLOAT)),
                    );
                }
            };
        }
        // A closure: the same compile-time index a `MakeFunction` produces,
        // with the captured cells behind it in one list. `[index, cell, ...]`
        // rather than a table row of its own, because a list is already
        // collected, already reclaimed and already carries a generation -- see
        // `TAG_CLOSURE` in types.rs for the whole of the argument.
        ir::Inst::MakeClosure { dst, func: qualname, cells } => {
            let Some(index) = state.function_indices.get(qualname).copied() else {
                return Err(format!("'{qualname}' is a closure with no function index"));
            };
            let closure = RuntimeValue::new(
                allocate_list(state, scratch)?,
                tag_const(state, TAG_CLOSURE),
            );
            let head = RuntimeValue::new(
                state.f64_type.const_float(index as f64),
                tag_const(state, TAG_INT),
            );
            emit_list_append_value(state, scratch, closure, head)?;
            let captured = lookup(values, *cells, &func.name)?;
            emit_list_extend_method(state, scratch, closure, captured)?;
            // Tracked like any other allocation this frame made: it is a list,
            // so the region frees it and the collector walks it -- and walking
            // it is what keeps a captured value alive for exactly as long as
            // the closure is.
            region.track(state, *dst, closure)?;
            values.insert(*dst, closure);
        }
        // The closure this unit was called through, read from the global the
        // call site wrote. First instruction of the body, so nothing can have
        // overwritten it yet.
        ir::Inst::BindClosure { dst } => {
            let closure = if func.is_generator {
                let Some(slot_index) = state
                    .generators
                    .get(&func.name)
                    .and_then(|info| info.closure_slot)
                else {
                    return Err(format!(
                        "generator '{}' binds a closure with no closure slot",
                        func.name
                    ));
                };
                state
                    .builder
                    .build_load(state.f64_type, slots[slot_index].value, "bound_gen_closure")
                    .map_err(builder_error)?
                    .into_float_value()
            } else {
                state
                    .builder
                    .build_load(state.f64_type, emit_exec_field_ptr(state, ExecField::CurrentClosure)?, "bound_closure")
                    .map_err(builder_error)?
                    .into_float_value()
            };
            values.insert(
                *dst,
                RuntimeValue::new(closure, tag_const(state, TAG_TUPLE)),
            );
        }
        ir::Inst::GetAttr { dst, obj, name } => {
            // A complex the emitter is carrying unboxed: the part is the part,
            // with no row to read it out of and none to look up.
            if let Some((re, im)) = complex_parts.get(obj).copied() {
                let part = match name.as_str() {
                    "real" => re,
                    "imag" => im,
                    other => return Err(format!("a complex has no attribute '{other}'")),
                };
                values.insert(*dst, RuntimeValue::new(part, tag_const(state, TAG_FLOAT)));
                return Ok(());
            }
            let receiver = lookup(values, *obj, &func.name)?;
            // An attribute set on a function somewhere (`wrapper.calls = 0`)
            // read off a value of unknown type: a function or closure reads the
            // function-attribute table, anything else the paths below.
            let function_tagged = matches!(tags.tag(*obj), ir::tags::Tag::Function | ir::tags::Tag::Closure);
            if (function_tagged || matches!(tags.tag(*obj), ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                && state.runtime_method_names.contains(name.as_str()))
                && state.pending_compare_join.is_none()
            {
                // The name is built inside the function arm only: built before
                // the branch, every instance attribute read allocated a str.
                let read = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| {
                    let name_value = emit_static_str(state, name)?;
                    emit_protocol_tagged(state, unit, "pyib_function_attr_get",
                        &[receiver.payload().into(), receiver.tag().into(), name_value.into()])
                };
                if !state.uses_objects() || function_tagged {
                    let result = read(state, scratch)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                    .ok_or("attribute load outside a function")?;
                let function_bb = state.context.append_basic_block(function, "function_attr_read");
                let rest_bb = state.context.append_basic_block(function, "instance_attr_read");
                let is_function = emit_tag_in(state, receiver.tag(), &[TAG_FUNCTION, TAG_CLOSURE])?;
                state.builder.build_conditional_branch(is_function, function_bb, rest_bb).map_err(builder_error)?;
                state.builder.position_at_end(function_bb);
                let result = read(state, scratch)?;
                let payload = entry_alloca(state, state.f64_type, "function_attr_payload")?;
                let tag = entry_alloca(state, state.i32_type, "function_attr_tag")?;
                state.builder.build_store(payload, result.payload()).map_err(builder_error)?;
                state.builder.build_store(tag, result.tag()).map_err(builder_error)?;
                let join = state.context.append_basic_block(function, "attr_read_join");
                state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                state.pending_compare_join = Some((join, payload, tag));
                state.builder.position_at_end(rest_bb);
            }
            if native_class_attribute(state, tags.tag(*obj), name) {
                emit_ensure_local_receiver(state, scratch, receiver)?;
                let class = emit_class_or_exception_class(state, scratch, receiver)?;
                values.insert(*dst, class);
                return Ok(());
            }
            if tags.tag(*obj) == ir::tags::Tag::Class {
                if let Some(attribute) = builtin_type_attribute(name) {
                    let result = if attribute == 0 {
                        emit_native_class_name(state, receiver)?
                    } else {
                        emit_class_meta_attr(state, receiver, attribute)?
                    };
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            if matches!(tags.tag(*obj), ir::tags::Tag::Function | ir::tags::Tag::Closure) {
                if let Some(attribute) = builtin_type_attribute(name) {
                    let result = emit_callable_meta_attr(state, receiver, attribute)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            if tags.tag(*obj) == ir::tags::Tag::Tuple ||
                matches!(tags.tag(*obj), ir::tags::Tag::Top | ir::tags::Tag::Bottom) && has_namedtuple_field(state, name) {
                let result = if state.is_property_name(name) {
                    emit_property_load(state, scratch, &placeholder_instruction("LOAD_ATTR", 0), name, receiver)?;
                    pop_value(state, scratch)?
                } else {
                    emit_namedtuple_attribute(state, scratch, name, receiver)?
                };
                values.insert(*dst, result);
                return Ok(());
            }
            // An exception carries `args` and `__cause__` in the exception
            // tables rather than in an attribute storage, and the emitter routes
            // them off exactly this tag. Sending them to the instance path
            // instead finds no slot and traps -- which is what `e.__cause__` did
            // before this arm existed.
            if tags.tag(*obj) == ir::tags::Tag::Exception {
                let instruction = placeholder_instruction("LOAD_ATTR", 0);
                let value = emit_exception_attribute(state, scratch, &instruction, name, receiver)?;
                values.insert(*dst, value);
                return Ok(());
            }
            // An array's attributes are shape metadata rather than storage:
            // `a.ndim` is a column of the array table, and `a.shape` is a tuple
            // built on the spot. Routed off the tag like the exception arm
            // above, and for the same reason -- the instance path would index
            // the object tables with an array id.
            if tags.tag(*obj) == ir::tags::Tag::NumpyDtype {
                let value = emit_numpy_dtype_attribute(state, name, receiver)?;
                values.insert(*dst, value);
                return Ok(());
            }
            if tags.tag(*obj) == ir::tags::Tag::Array {
                let value = emit_array_attribute(state, scratch, name, receiver)?;
                values.insert(*dst, value);
                return Ok(());
            }
            // A complex's attributes are its two parts, read out of the row.
            // `z.real` is a float however integral it looks -- the `.0` CPython
            // shows is real.
            if tags.tag(*obj) == ir::tags::Tag::Complex {
                let helper = match name.as_str() {
                    "real" => "pyib_complex_real",
                    "imag" => "pyib_complex_imag",
                    other => return Err(format!("a complex has no attribute '{other}'")),
                };
                let part = state
                    .builder
                    .build_call(
                        state.rt.get(helper),
                        &[receiver.payload().into()],
                        "complex_part",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| format!("{helper} returned void"))?
                    .into_float_value();
                values.insert(*dst, RuntimeValue::new(part, tag_const(state, TAG_FLOAT)));
                return Ok(());
            }
            // A `@property` is a method body wearing an attribute's clothes, so
            // it is dispatched over the classes implementing it and called.
            // `emit_property_load` pushes, so the result comes back off the
            // scratch stack.
            if tags.tag(*obj) == ir::tags::Tag::BuiltinType {
                let attribute = builtin_type_attribute(name).ok_or_else(|| format!("unsupported built-in type attribute '{name}'"))?;
                let result = emit_class_meta_attr(state, receiver, attribute)?;
                values.insert(*dst, result);
                return Ok(());
            }
            if tags.tag(*obj) == ir::tags::Tag::ExcClass {
                if let Some(attribute) = builtin_type_attribute(name) {
                    let result = emit_class_meta_attr(state, receiver, attribute)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            if tags.tag(*obj) == ir::tags::Tag::Object
                && matches!(name.as_str(), "__module__" | "__doc__")
                && !state.classes.values().any(|info| {
                    info.attr_slots.iter().any(|s| s == name)
                        || info.methods.contains_key(name)
                        || info.properties.contains_key(name)
                        || info.class_consts.contains_key(name)
                        || info.class_globals.contains_key(name)
                })
            {
                let attribute = if name == "__module__" { 2 } else { 3 };
                let result = emit_class_meta_attr(state, receiver, attribute)?;
                values.insert(*dst, result);
                return Ok(());
            }
            if state.is_property_name(name) {
                let instruction = placeholder_instruction("LOAD_ATTR", 0);
                let property = |state: &mut CompilerState<'ctx>, scratch: &mut UnitState<'ctx>| {
                    emit_property_load(state, scratch, &instruction, name, receiver)?;
                    pop_value(state, scratch)
                };
                // `self.data.shape` in a class that defines its own `shape`
                // property: the untyped receiver may be the ndarray it wraps,
                // which answers from its own metadata.
                let result = if untyped_array_attribute(state, tags.tag(*obj), name) {
                    emit_untyped_array_attribute(state, scratch, name, receiver, property)?
                } else {
                    property(state, scratch)?
                };
                values.insert(*dst, result);
                return Ok(());
            }
            // Stage 0/1 of `DESIGN.md#enums` — `class C: RED = 1` then `C.RED`, or
            // `class Color(Enum): RED = 1` then `Color.RED`. The receiver is
            // `Tag::Class` (a `ClassRef` value). For a plain class the member is a
            // `class_const`; for an `Enum` it is a packed `TAG_ENUM` value.
            // `Top`/`Bottom` must also be considered — a class loaded from a
            // module global is `Top` until the global fixpoint settles (DESIGN.md#enums
            // Stage 0 checklist, item 3).
            if matches!(
                tags.tag(*obj),
                ir::tags::Tag::Class | ir::tags::Tag::Top | ir::tags::Tag::Bottom
            ) {
                // `Color.__members__` (DESIGN.md#enums Stage 2): every member and alias
                // name in class-body order, as a fresh list of strings.
                if name == "__members__" {
                    if let Some(enum_cls) =
                        enum_receiver_class(state, func, *obj)
                    {
                        let result = emit_enum_names_list(state, &enum_cls)?;
                        values.insert(*dst, result);
                        return Ok(());
                    }
                }
                if state.has_enum_member(name) {
                    // Find the specific enum class for this `ClassRef` ValueId.
                    let mut packed_opt = None;
                    for block in &func.blocks {
                        for inst in &block.insts {
                            if let ir::Inst::ClassRef { dst, name: cls } = inst {
                                if *dst == *obj {
                                    // `ClassRef` carries the bare class name (`Color`),
                                    // while `state.classes` is keyed by qualified
                                    // (`__main__:Color`). Resolve via the
                                    // `Symbols` table so `enum_member_packed` sees
                                    // the key it expects (`src/compiler/entry.rs`
                                    // builds `Symbols` from `classes.keys()`).
                                    let module = func
                                        .name
                                        .split_once(':')
                                        .map(|(m, _)| m)
                                        .unwrap_or("__main__");
                                    let qualified = state.symbols.resolve(module, cls);
                                    // `resolve` returns the original bare name when
                                    // it cannot resolve (e.g. a class from another
                                    // module not in `Symbols`); fall back to the
                                    // module-qualified form, which is what
                                    // `collect_classes` used (`qualify`).
                                    let qualified = if state.classes.contains_key(&qualified) {
                                        qualified
                                    } else {
                                        format!("{module}:{cls}")
                                    };
                                    if let Some(packed) = state.enum_member_packed(&qualified, name) {
                                        packed_opt = Some(packed);
                                        break;
                                    }
                                    // Last try: bare name directly (defensive; the
                                    // map is keyed qualified, but a synthetic enum
                                    // test could use a bare key).
                                    if let Some(packed) = state.enum_member_packed(cls, name) {
                                        packed_opt = Some(packed);
                                        break;
                                    }
                                }
                            }
                        }
                        if packed_opt.is_some() {
                            break;
                        }
                    }
                    // `Top`/`Bottom`: the receiver is not a `ClassRef` but a
                    // `LoadGlobal` of the class. Fall back to a unique enum
                    // member, which is what `can_emit` allowed. If the member
                    // is not unique, we cannot resolve it statically and must
                    // let the object path trap (it will be refused at runtime
                    // via the class-const table miss).
                    if packed_opt.is_none()
                        && matches!(
                            tags.tag(*obj),
                            ir::tags::Tag::Top | ir::tags::Tag::Bottom
                        )
                    {
                        let mut found: Option<String> = None;
                        let mut count = 0;
                        for (cls_name, info) in &state.classes {
                            if info.enum_kind.is_some()
                                && (info.enum_members.iter().any(|m| m.name.as_str() == name.as_str())
                                    || info.enum_aliases.contains_key(name))
                            {
                                found = Some(cls_name.clone());
                                count += 1;
                                if count > 1 {
                                    break;
                                }
                            }
                        }
                        if count == 1 {
                            if let Some(cls) = found {
                                packed_opt = state.enum_member_packed(&cls, name);
                            }
                        }
                    }
                    if let Some(packed) = packed_opt {
                        let payload = state.f64_type.const_float(packed as f64);
                        let tag = tag_const(state, TAG_ENUM);
                        let result = RuntimeValue::new(payload, tag);
                        values.insert(*dst, result);
                        return Ok(());
                    }
                }
                if name == "__abstractmethods__" && tags.tag(*obj) == ir::tags::Tag::Class {
                    let function = state
                        .builder
                        .get_insert_block()
                        .and_then(|b| b.get_parent())
                        .ok_or("missing function for __abstractmethods__")?;
                    let class_id = float_to_i32(state, receiver.payload(), "abs_class_id")?;
                    let done_bb = state.context.append_basic_block(function, "abs_done");
                    let empty_bb = state.context.append_basic_block(function, "abs_empty");
                    let out_slot = entry_alloca(state, state.f64_type, "abs_frozenset")?;
                    let mut rows: Vec<(u64, Vec<String>)> = state
                        .classes
                        .values()
                        .filter_map(|info| {
                            info.abstract_methods
                                .as_ref()
                                .filter(|m| !m.is_empty())
                                .map(|m| (info.index, m.clone()))
                        })
                        .collect();
                    rows.sort_by_key(|(idx, _)| *idx);
                    let blocks: Vec<_> = rows
                        .iter()
                        .map(|_| state.context.append_basic_block(function, "abs_cls"))
                        .collect();
                    let cases: Vec<_> = rows
                        .iter()
                        .zip(&blocks)
                        .map(|((idx, _), bb)| (state.i32_type.const_int(*idx, false), *bb))
                        .collect();
                    state
                        .builder
                        .build_switch(class_id, empty_bb, &cases)
                        .map_err(builder_error)?;
                    for ((_, names), bb) in rows.iter().zip(blocks) {
                        state.builder.position_at_end(bb);
                        let list = state
                            .builder
                            .build_call(
                                state.rt.get("pyib_list_new_reserved"),
                                &[state.i32_type.const_int(names.len() as u64, false).into()],
                                "abs_list",
                            )
                            .map_err(builder_error)?
                            .try_as_basic_value()
                            .basic()
                            .ok_or_else(|| "pyib_list_new_reserved returned void".to_owned())?
                            .into_float_value();
                        for m in names {
                            let raw = state
                                .builder
                                .build_global_string_ptr(m, "abs_name")
                                .map_err(builder_error)?
                                .as_pointer_value();
                            let sid = state
                                .builder
                                .build_call(
                                    state.rt.get("pyib_str_new"),
                                    &[raw.into(), state.i32_type.const_int(m.len() as u64, false).into()],
                                    "abs_name_str",
                                )
                                .map_err(builder_error)?
                                .try_as_basic_value()
                                .basic()
                                .ok_or_else(|| "pyib_str_new returned void".to_owned())?
                                .into_float_value();
                            state
                                .builder
                                .build_call(
                                    state.rt.get("pyib_list_append"),
                                    &[list.into(), sid.into(), tag_const(state, TAG_STRING).into()],
                                    "",
                                )
                                .map_err(builder_error)?;
                        }
                        let fs = emit_frozenset_from_list(state, RuntimeValue::new(list, tag_const(state, TAG_LIST)))?;
                        state.builder.build_store(out_slot, fs.payload()).map_err(builder_error)?;
                        state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
                    }
                    state.builder.position_at_end(empty_bb);
                    let empty = emit_frozenset_new(state)?;
                    state.builder.build_store(out_slot, empty.payload()).map_err(builder_error)?;
                    state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
                    state.builder.position_at_end(done_bb);
                    let payload = state
                        .builder
                        .build_load(state.f64_type, out_slot, "abs_result")
                        .map_err(builder_error)?
                        .into_float_value();
                    values.insert(*dst, RuntimeValue::new(payload, tag_const(state, TAG_SET)));
                    return Ok(());
                }
                if state.has_class_const(name)
                    || name == "__name__"
                    || (tags.tag(*obj) == ir::tags::Tag::Class
                        && state.classes.values().any(|info| info.metaclass.is_some()))
                {
                    let result = if tags.tag(*obj) == ir::tags::Tag::Class {
                        emit_class_load_const(state, scratch, receiver, name)?
                    } else {
                        emit_class_or_object_load_const(state, scratch, name, receiver)?
                    };
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            if tags.tag(*obj) == ir::tags::Tag::Enum {
                if matches!(name.as_str(), "name" | "value") {
                    let result = emit_enum_attribute(state, receiver, name)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // `.name` / `.value` on a member whose tag the lattice lost (a loop
            // variable over `Color`, most often). Only routed here when no
            // class in the program claims those names for itself -- otherwise
            // an ordinary instance could reach this site and the enum answer
            // would be wrong for it.
            if matches!(
                tags.tag(*obj),
                ir::tags::Tag::Top | ir::tags::Tag::Bottom
            ) && matches!(name.as_str(), "name" | "value")
                && state.has_enums()
                && state.enum_attr_unambiguous(name)
            {
                let result = emit_enum_attribute(state, receiver, name)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // A receiver the lattice could not settle, where some builtin in
            // this program claims the name: `emit_object_load_attr` would
            // assume an instance and index the object tables with, say, a
            // string id. The emitter reached this same wall and answered it
            // with a runtime tag test, so use that -- it pushes, like
            // `emit_property_load` above. `can_emit` has already refused the
            // receivers it has no arm for.
            if untyped_slice_attribute(state, tags.tag(*obj), name) {
                let result = emit_untyped_slice_attribute(state, scratch, name, receiver, |state, scratch| {
                    emit_object_load_attr(state, scratch, name, receiver)
                })?;
                values.insert(*dst, result);
                return Ok(());
            }
            if untyped_array_attribute(state, tags.tag(*obj), name) {
                let result = emit_untyped_array_attribute(state, scratch, name, receiver, |state, scratch| {
                    emit_object_load_attr(state, scratch, name, receiver)
                })?;
                values.insert(*dst, result);
                return Ok(());
            }
            if let Some(claimed) = ambiguous_builtin_member(state, name) {
                let instruction = placeholder_instruction("LOAD_ATTR", 0);
                let result = if claimed == ir::tags::Tag::Exception {
                    emit_exception_or_object_attr(state, scratch, &instruction, name, receiver)?
                } else {
                    emit_dynamic_load_attr(state, scratch, &instruction, name, receiver)?;
                    pop_value(state, scratch)?
                };
                values.insert(*dst, result);
                return Ok(());
            }
            if tags.tag(*obj) == ir::tags::Tag::Memoryview
                || (name == "__name__" && !state.uses_objects())
            {
                let raw = state
                    .builder
                    .build_global_string_ptr(name, "mv_attr_name")
                    .map_err(builder_error)?
                    .as_pointer_value();
                let name_id = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_str_new"),
                        &[raw.into(), state.i32_type.const_int(name.len() as u64, false).into()],
                        "mv_attr_str",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_str_new returned void".to_owned())?
                    .into_float_value();
                let name_val = RuntimeValue::new(name_id, tag_const(state, TAG_STRING));
                let none = none_value(state);
                let out_tag = entry_alloca(state, state.i32_type, "mv_attr_tag")?;
                let payload = emit_attribute_call(state, scratch, "pyib_object_getattr", &[
                    receiver.payload().into(), receiver.tag().into(),
                    name_val.payload().into(), name_val.tag().into(),
                    state.i32_type.const_zero().into(),
                    none.payload().into(), none.tag().into(),
                    out_tag.into(),
                ])?;
                let tag = state.builder.build_load(state.i32_type, out_tag, "mv_attr_tag_val")
                    .map_err(builder_error)?.into_int_value();
                values.insert(*dst, RuntimeValue::new(payload, tag));
                return Ok(());
            }
            let result = emit_object_load_attr(state, scratch, name, receiver)?;
            values.insert(*dst, result);
        }
        ir::Inst::SetAttr { obj, name, val } => {
            let receiver = lookup(values, *obj, &func.name)?;
            let value = lookup(values, *val, &func.name)?;
            // `wrapper.calls = 0`: a function or closure keeps the attribute in
            // the function-attribute table; any other receiver stores as below.
            let function_tagged = matches!(tags.tag(*obj), ir::tags::Tag::Function | ir::tags::Tag::Closure);
            if (function_tagged || matches!(tags.tag(*obj), ir::tags::Tag::Top | ir::tags::Tag::Bottom))
                && state.pending_compare_join.is_none()
            {
                // As for the read: the name is built in the function arm, not
                // before the branch, where every instance store allocated it.
                let store = |state: &mut CompilerState<'ctx>| -> Result<(), String> {
                    let name_value = emit_static_str(state, name)?;
                    state.builder.build_call(state.rt.get("pyib_function_attr_set"), &[
                        receiver.payload().into(), receiver.tag().into(), name_value.into(),
                        value.payload().into(), value.tag().into(),
                    ], "").map_err(builder_error)?;
                    Ok(())
                };
                if !state.uses_objects() || function_tagged {
                    return store(state);
                }
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                    .ok_or("attribute store outside a function")?;
                let function_bb = state.context.append_basic_block(function, "function_attr_store");
                let rest_bb = state.context.append_basic_block(function, "instance_attr_store");
                let join = state.context.append_basic_block(function, "attr_store_join");
                let is_function = emit_tag_in(state, receiver.tag(), &[TAG_FUNCTION, TAG_CLOSURE])?;
                state.builder.build_conditional_branch(is_function, function_bb, rest_bb).map_err(builder_error)?;
                state.builder.position_at_end(function_bb);
                store(state)?;
                state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                let payload = entry_alloca(state, state.f64_type, "attr_store_unused")?;
                let tag = entry_alloca(state, state.i32_type, "attr_store_unused_tag")?;
                state.pending_compare_join = Some((join, payload, tag));
                state.builder.position_at_end(rest_bb);
            }
            // `emit_store_attr` reads its operands off the stack and its name
            // off the instruction, so both go in the shape it expects rather
            // than being reimplemented here.
            push_value(state, scratch, value)?;
            push_value(state, scratch, receiver)?;
            let mut instruction = placeholder_instruction("STORE_ATTR", 0);
            instruction.argval = JsonValue::String(name.clone());
            emit_store_attr(state, scratch, &instruction)?;
        }
        ir::Inst::StoreGlobal { name, val } => {
            // The value is looked up *after* the two early returns below and
            // after the two-slot path, because an unboxed complex has no entry
            // in `values` to find -- the same ordering the four consumer sites
            // in `Bin`, `Un`, `GetAttr` and `abs()` keep, and for the same
            // reason.
            // `from m import x` ends in a `STORE_NAME x` whose value is the
            // placeholder `ImportFrom` left behind, and the name resolves
            // through the alias map to *m*'s global -- so storing here would
            // overwrite the exporting module's real value with a zero. Only at
            // module level: inside a function the same name is an ordinary
            // local, which the lowerer would have made a `StoreLocal` anyway.
            let bound = qualify(&scratch.module, name);
            if func.is_module_body
                && (state.aliases.contains_key(&bound) || state.module_refs.contains_key(&bound))
            {
                return Ok(());
            }
            // Binding a `def` or a class: `collect_module_globals` gives those
            // no storage, because a call resolves them by name at its own site.
            // The emitter writes them into a local alloca nothing reads, so
            // dropping the store is the same program with one less store.
            let key = resolve_ir_name(state, &scratch.module, name);
            if !state.module_globals.contains_key(&key) {
                return Ok(());
            }
            let (value_ptr, tag_ptr) = global_slot(state, scratch, name)?;
            // A two-slot global is stored as its parts, which is the whole
            // point: the carrier of a complex loop -- `z` in `z = z**2 + c` --
            // is written here every iteration, and the row it used to mint
            // existed only to be something to store. The parts are already in
            // registers.
            if let Some(im_ptr) = complex_global_slot(state, scratch, name) {
                // A tag the lattice settled reaches its parts without a branch:
                // the unboxed map, the row's two columns, or `(x, 0)` for a
                // proved number. Anything else -- an unreachable store, a value
                // the join left `Top` -- goes the long way through
                // `coerce_complex`, which is a branch and a row, and is what the
                // one-slot store would have paid anyway.
                let (re, im) = match complex_parts.contains_key(val)
                    || matches!(
                        tags.tag(*val),
                        ir::tags::Tag::Complex
                            | ir::tags::Tag::Int
                            | ir::tags::Tag::Float
                            | ir::tags::Tag::Bool
                            | ir::tags::Tag::Number
                    ) {
                    true => complex_parts_of(state, values, complex_parts, tags, *val, &func.name)?,
                    false => {
                        let row = coerce_complex(state, lookup(values, *val, &func.name)?)?;
                        (
                            emit_complex_part(state, row.payload(), "pyib_complex_real")?,
                            emit_complex_part(state, row.payload(), "pyib_complex_imag")?,
                        )
                    }
                };
                state.builder.build_store(value_ptr, re).map_err(builder_error)?;
                state.builder.build_store(im_ptr, im).map_err(builder_error)?;
                // The tag is a constant for a name the whole program only ever
                // stores a complex into, but it is still written: a load that
                // reads the slots as parts synthesises the tag, and nothing
                // else reads this one, so this is for the debugger and for the
                // next reader of the module rather than for the program.
                state
                    .builder
                    .build_store(tag_ptr, tag_const(state, TAG_COMPLEX))
                    .map_err(builder_error)?;
                return Ok(());
            }
            let runtime = lookup(values, *val, &func.name)?;
            if name.starts_with("$pyib$class_value$") {
                emit_require_class_data(state, scratch, runtime)?;
            }
            if name.starts_with("$pyib$method$") {
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                    .ok_or("missing method decorator initialization function")?;
                let bad = state.context.append_basic_block(function, "decorator_result_unsupported");
                let good = state.context.append_basic_block(function, "decorator_result_function");
                state.builder.build_switch(runtime.tag(), bad,
                    &[(tag_const(state, TAG_FUNCTION), good), (tag_const(state, TAG_CLOSURE), good)])
                    .map_err(builder_error)?;
                state.builder.position_at_end(bad);
                emit_trap(state, "pyib: method decorators must return a native function or closure; other descriptor layouts are not supported")?;
                state.builder.position_at_end(good);
            }
            state
                .builder
                .build_store(value_ptr, runtime.payload())
                .map_err(builder_error)?;
            state
                .builder
                .build_store(tag_ptr, runtime.tag())
                .map_err(builder_error)?;
        }
        ir::Inst::StoreLocal { local, val } => {
            let runtime = lookup(values, *val, &func.name)?;
            let slot = &slots[local.0 as usize];
            // Before the store, while the slot still names the dying value --
            // and after `val` was computed, so a value built *from* the old one
            // is already in hand.
            region.release_before_rebind(state, *local, slot)?;
            state
                .builder
                .build_store(slot.value, runtime.payload())
                .map_err(builder_error)?;
            state
                .builder
                .build_store(slot.tag, runtime.tag())
                .map_err(builder_error)?;
        }
        ir::Inst::Bin {
            dst,
            op,
            lhs,
            rhs,
            offset,
        } => {
            let lhs_id = *lhs;
            let rhs_id = *rhs;
            // Scalar operands the checked helper dispatches on by runtime tag:
            // machine numbers, or integers of either representation. A float
            // never meets a heap integer here -- that mix stays on the
            // generic path, which refuses it by name.
            let machine = |tag| matches!(tag, ir::tags::Tag::Int | ir::tags::Tag::Float | ir::tags::Tag::Bool);
            let integer = |tag| matches!(tag, ir::tags::Tag::Int | ir::tags::Tag::Bool
                | ir::tags::Tag::BigInt | ir::tags::Tag::Integer);
            let (lhs_tag, rhs_tag) = (tags.tag(lhs_id), tags.tag(rhs_id));
            if state.new_optimizations && matches!(op.base(), ir::types::BinOp::Add | ir::types::BinOp::Sub | ir::types::BinOp::Mul)
                && ((machine(lhs_tag) && machine(rhs_tag)) || (integer(lhs_tag) && integer(rhs_tag)))
            {
                let l = lookup(values, lhs_id, &func.name)?;
                let r = lookup(values, rhs_id, &func.name)?;
                let result = emit_checked_scalar_arithmetic(state, None, l, r, op.base().symbol())?;
                region.track(state, *dst, result)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // Complex arithmetic in registers, before anything is looked up:
            // an unboxed operand is two SSA doubles and has no entry in
            // `values` to find. Either operand being a complex decides the
            // path, which is the same rule the row version below uses.
            if (tags.tag(lhs_id) == ir::tags::Tag::Complex
                || tags.tag(rhs_id) == ir::tags::Tag::Complex)
                && (unboxed_complex.contains(dst)
                    || complex_parts.contains_key(&lhs_id)
                    || complex_parts.contains_key(&rhs_id))
            {
                let a = complex_parts_of(state, values, complex_parts, tags, lhs_id, &func.name)?;
                // `**` reads its exponent as the number it is, never as parts:
                // the power needs the integer, not a row carrying it.
                let parts = match op {
                    ir::types::BinOp::Pow => {
                        let exponent = lookup(values, rhs_id, &func.name)?;
                        refuse_bigint(state, exponent, "complex exponentiation")?;
                        Some(emit_complex_parts_pow(state, a, exponent.payload())?)
                    }
                    _ => {
                        let b =
                            complex_parts_of(state, values, complex_parts, tags, rhs_id, &func.name)?;
                        emit_complex_parts_binary(state, *op, a, b)?
                    }
                };
                if let Some(parts) = parts {
                    deliver_complex(
                        state,
                        *dst,
                        parts,
                        unboxed_complex,
                        complex_parts,
                        values,
                        region,
                    )?;
                    return Ok(());
                }
            }
            let lhs = lookup(values, lhs_id, &func.name)?;
            let rhs = lookup(values, rhs_id, &func.name)?;
            // Set algebra, taken before anything is pushed: `a - b` is a
            // difference rather than a subtraction, and `|`/`&`/`^` have no
            // arithmetic meaning in pyib at all -- an `int` is a double, so
            // there are no bits to operate on.
            if !op.is_inplace() && tags.tag(lhs_id) == ir::tags::Tag::Set && tags.tag(rhs_id) == ir::tags::Tag::Set {
                if let Some(result) = emit_set_binary(state, op.symbol(), lhs, rhs)? {
                    emit_propagation_check(state, scratch, &placeholder_instruction("BINARY_OP", *offset))?;
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // Elementwise arithmetic and comparison, taken here for the same
            // reason: `a + b` between arrays is a loop over two buffers, not an
            // addition of two payloads, and `a == b` yields an *array* where
            // every other pair of operands yields a bool. One operand being an
            // array is enough -- the other is broadcast, which is how `a * 2`
            // works -- so this is not the symmetric test the set arm uses.
            if tags.tag(lhs_id) == ir::tags::Tag::Array
                || tags.tag(rhs_id) == ir::tags::Tag::Array
            {
                if op.is_inplace() && tags.tag(lhs_id) == ir::tags::Tag::Array {
                    match emit_array_inplace(state, op.symbol(), lhs, rhs)? {
                        Some(result) => {
                            values.insert(*dst, result);
                            return Ok(());
                        }
                        None => return Err(format!("array {} is not supported", op.symbol())),
                    }
                }
                // `x += a` with only the right side an array: no buffer to
                // write into, so it rebinds `x` to `x + a`, as CPython does.
                let plain = if op.is_inplace() { op.symbol().trim_end_matches('=') } else { op.symbol() };
                if let Some(result) = emit_array_binary(
                    state,
                    plain,
                    (lhs, tags.tag(lhs_id)),
                    (rhs, tags.tag(rhs_id)),
                )? {
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // An operand the compiler could not type may still be an array at
            // run time -- a value out of `safetensors.numpy.load_file`'s dict,
            // or a list element that came back through a helper. Test the
            // actual tags: an array on either side takes the same runtime
            // entry `np.add` uses, everything else the generic path below,
            // and the two meet in a phi. The result is untyped either way, so
            // no later code assumes which arm ran.
            let untyped = |tag| matches!(tag, ir::tags::Tag::Top | ir::tags::Tag::Bottom);
            // The common case first. An untyped `+`/`-`/`*` is far more often
            // two numbers than an array, a string or a sequence, but the
            // generic path asks about those first, which made a parameter the
            // lattice could not type (a callback's argument, a tuple element)
            // cost dozens of tag tests per operator. Two int/bool operands take
            // the checked small-integer arithmetic, two floats the float
            // operation; anything else goes on to the paths below, and the
            // arms meet in a phi at the end.
            let number_like = |tag| matches!(tag, ir::tags::Tag::Top | ir::tags::Tag::Bottom
                | ir::tags::Tag::Int | ir::tags::Tag::Bool | ir::tags::Tag::Float
                | ir::tags::Tag::Number | ir::tags::Tag::Integer);
            let fast_symbol = match op.symbol().trim_end_matches('=') {
                symbol @ ("+" | "-" | "*" | "/" | "//" | "%") => Some(symbol),
                _ => None,
            };
            let mut number_arm: Option<(RuntimeValue<'ctx>, inkwell::basic_block::BasicBlock<'ctx>,
                inkwell::basic_block::BasicBlock<'ctx>)> = None;
            if let Some(symbol) = fast_symbol.filter(|_| {
                (untyped(tags.tag(lhs_id)) || untyped(tags.tag(rhs_id)))
                    && number_like(tags.tag(lhs_id)) && number_like(tags.tag(rhs_id))
            }) {
                let result = emit_untyped_number_arm(state, symbol, lhs, rhs)?;
                number_arm = Some(result);
            }
            let mut array_arm: Option<(RuntimeValue<'ctx>, inkwell::basic_block::BasicBlock<'ctx>,
                inkwell::basic_block::BasicBlock<'ctx>)> = None;
            // In place, only a right-hand array takes this arm: `t += v` with
            // `t` a number and `v` a NumPy scalar out of an array loop rebinds
            // `t` to `t + v`, as CPython does. A left-hand array is updated in
            // its own buffer, which the generic path's `emit_array_inplace`
            // does, so that case must not reach a fresh-result binary here.
            let array_symbol = op.symbol().trim_end_matches('=');
            let array_symbol = if op.is_inplace() { array_symbol } else { op.symbol() };
            if state.uses_arrays() && has_array_operator(array_symbol)
                && (!op.is_inplace() || tags.tag(lhs_id) != ir::tags::Tag::Array)
                && (untyped(tags.tag(lhs_id)) || untyped(tags.tag(rhs_id)))
                && !matches!(tags.tag(lhs_id), ir::tags::Tag::Complex | ir::tags::Tag::Set)
                && !matches!(tags.tag(rhs_id), ir::tags::Tag::Complex | ir::tags::Tag::Set)
            {
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                    .ok_or("binary operator outside a function")?;
                let array_bb = state.context.append_basic_block(function, "untyped_bin_array");
                let scalar_bb = state.context.append_basic_block(function, "untyped_bin_other");
                let merge_bb = state.context.append_basic_block(function, "untyped_bin_merge");
                let array_tag = tag_const(state, TAG_ARRAY);
                let left = state.builder.build_int_compare(inkwell::IntPredicate::EQ, lhs.tag(),
                    array_tag, "untyped_bin_lhs_array").map_err(builder_error)?;
                let right = state.builder.build_int_compare(inkwell::IntPredicate::EQ, rhs.tag(),
                    array_tag, "untyped_bin_rhs_array").map_err(builder_error)?;
                let either = if op.is_inplace() {
                    let left_not = state.builder.build_not(left, "untyped_bin_lhs_not_array")
                        .map_err(builder_error)?;
                    state.builder.build_and(right, left_not, "untyped_bin_rebind_array")
                } else {
                    state.builder.build_or(left, right, "untyped_bin_array")
                }.map_err(builder_error)?;
                state.builder.build_conditional_branch(either, array_bb, scalar_bb)
                    .map_err(builder_error)?;
                state.builder.position_at_end(array_bb);
                let result = emit_runtime_array_binary(state, array_symbol, lhs, rhs)?;
                let array_end = state.builder.get_insert_block().ok_or("no block after array operator")?;
                state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
                state.builder.position_at_end(scalar_bb);
                // `@` has no scalar form at all, so the other arm is an error
                // in Python too; there is no generic path to join.
                // Unless an instance may answer it: `Tensor.__matmul__`
                // takes the instance arm of the generic path below.
                let instance_matmul = state.uses_objects()
                    && (!state.member_implementations("__matmul__", false).is_empty()
                        || !state.member_implementations("__rmatmul__", false).is_empty());
                if op.symbol() == "@" && !instance_matmul {
                    emit_trap(state, "pyib: '@' needs array operands")?;
                    state.builder.position_at_end(merge_bb);
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
                array_arm = Some((result, array_end, merge_bb));
            }
            // Complex arithmetic, one operator at a time over the complex
            // table. Either operand being complex decides it -- the other is a
            // number and is coerced, which is CPython's rule for `z * 2`. Ops
            // with no complex meaning refuse here, where the operator can be
            // named.
            if tags.tag(lhs_id) == ir::tags::Tag::Complex
                || tags.tag(rhs_id) == ir::tags::Tag::Complex
            {
                let result = emit_complex_binary(state, op.symbol(), lhs, rhs)?;
                region.track(state, *dst, result)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // Flag algebra, before the value-unwrap below would flatten both
            // sides to plain ints and lose the tag (DESIGN.md#enums Stage 4): `P.R |
            // P.W` folds to a composite pseudo-member whose payload carries
            // the mask, so `is` stays one compare and repr still knows the
            // bits to name.
            if matches!(
                op,
                ir::types::BinOp::BitOr | ir::types::BinOp::BitAnd | ir::types::BinOp::BitXor
            ) {
                if let Some(result) = emit_enum_flag_bitop(state, *op, lhs, rhs)? {
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // `tagged_by` for the lattice's tag, which is what lets the
            // sequence-repetition guard see a list -- but with the constant
            // string id `push_value` would have derived, which it drops. Both
            // matter here and only here: `"n is %d" % 42` is a *binary op*
            // whose left operand must be recognised as a string constant, and
            // without the id it stopped being one and fell through to integer
            // modulo. `.format()` was unaffected because its template is the
            // receiver, which is still pushed by `push_value`.
            //
            // DESIGN.md#enums Stage 3 first: an `IntEnum`/`StrEnum` member unwraps to
            // its value for arithmetic (`P.LOW + 1`, `P.HIGH - P.LOW`,
            // `S.A + "!"`). Unwrapping here -- before the push -- means every
            // existing numeric and string path runs unchanged.
            let mut lhs_op = with_const_string(state, tagged_by(lhs, tags, lhs_id));
            let mut rhs_op = with_const_string(state, tagged_by(rhs, tags, rhs_id));
            // The unwrapped operand must carry its *value* tag, not the
            // lattice's Enum -- otherwise the numeric path would see an enum
            // where it needs an int.
            if let Some((_, unwrapped)) = enum_const_member(state, lhs) {
                lhs_op.known_tag = unwrapped.tag().get_zero_extended_constant();
                lhs_op.runtime = unwrapped;
                lhs_op.known_string_id = None;
            }
            if let Some((_, unwrapped)) = enum_const_member(state, rhs) {
                rhs_op.known_tag = unwrapped.tag().get_zero_extended_constant();
                rhs_op.runtime = unwrapped;
                rhs_op.known_string_id = None;
            }
            push_value_info(state, scratch, lhs_op)?;
            push_value_info(state, scratch, rhs_op)?;
            // The *checked* wrapper, not the bare `emit_binary_op`. It adds two
            // things keyed by the offset -- the 2^53 integer-range trap, and a
            // division's propagation check -- and calling the inner one silently
            // dropped both: `2**53 + 1` came back 9007199254740992 with no trap
            // as soon as module bodies started lowering. Going through the same
            // entry point the emitter uses is what stops that recurring.
            let instruction = placeholder_instruction("BINARY_OP", *offset);
            emit_binary_op_checked(state, scratch, &instruction, op.symbol().to_owned())?;
            let mut result = pop_value(state, scratch)?;
            if let Some((array, array_end, merge_bb)) = array_arm {
                let scalar_end = state.builder.get_insert_block().ok_or("no block after operator")?;
                state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
                state.builder.position_at_end(merge_bb);
                let payload = state.builder.build_phi(state.f64_type, "untyped_bin_value")
                    .map_err(builder_error)?;
                payload.add_incoming(&[(&array.payload(), array_end), (&result.payload(), scalar_end)]);
                let tag = state.builder.build_phi(state.i32_type, "untyped_bin_tag")
                    .map_err(builder_error)?;
                tag.add_incoming(&[(&array.tag(), array_end), (&result.tag(), scalar_end)]);
                result = RuntimeValue::new(payload.as_basic_value().into_float_value(),
                    tag.as_basic_value().into_int_value());
            }
            if let Some((number, number_end, merge_bb)) = number_arm {
                let rest_end = state.builder.get_insert_block().ok_or("no block after operator")?;
                state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
                state.builder.position_at_end(merge_bb);
                let payload = state.builder.build_phi(state.f64_type, "untyped_bin_joined_value")
                    .map_err(builder_error)?;
                payload.add_incoming(&[(&number.payload(), number_end), (&result.payload(), rest_end)]);
                let tag = state.builder.build_phi(state.i32_type, "untyped_bin_joined_tag")
                    .map_err(builder_error)?;
                tag.add_incoming(&[(&number.tag(), number_end), (&result.tag(), rest_end)]);
                result = RuntimeValue::new(payload.as_basic_value().into_float_value(),
                    tag.as_basic_value().into_int_value());
            }
            // A set in-place operation can either borrow a mutable receiver
            // or allocate a fresh frozenset. Track only the latter at sites
            // whose escape proof permits reclamation.
            if op.is_inplace() && tags.tag(*dst) == ir::tags::Tag::Set {
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent()).ok_or("set tracking outside function")?;
                let fresh = state.builder.build_float_compare(inkwell::FloatPredicate::ONE,
                    lhs.payload(), result.payload(), "inplace_set_fresh").map_err(builder_error)?;
                let track = state.context.append_basic_block(function, "track_frozen_result");
                let done = state.context.append_basic_block(function, "after_set_track");
                state.builder.build_conditional_branch(fresh, track, done).map_err(builder_error)?;
                state.builder.position_at_end(track);
                region.track(state, *dst, result)?;
                state.builder.build_unconditional_branch(done).map_err(builder_error)?;
                state.builder.position_at_end(done);
            } else {
                region.track(state, *dst, result)?;
            }
            values.insert(*dst, result);
        }
        ir::Inst::Cmp { dst, op, lhs: lhs_id, rhs: rhs_id } => {
            let lhs = lookup(values, *lhs_id, &func.name)?;
            let rhs = lookup(values, *rhs_id, &func.name)?;
            // `a < b` with an instance on either side is `a.__lt__(b)`, then
            // `b.__gt__(a)`: Python's rich comparison, whose answer is whatever
            // the method returns (an elementwise tensor, say), not a bool. The
            // instance arms park their result on the compare join the array
            // arm below also uses; the rest of this arm is the non-instance
            // path, unchanged. The lattice types such a result `Top`.
            // `==` and `!=` likewise, where some class's `__eq__`/`__ne__`
            // answers something other than a bool (the lattice says so by
            // typing the result `Top`); a class without one keeps identity,
            // so a miss falls through to the plain comparison instead of
            // raising.
            let equality = matches!(op, ir::CmpOp::Eq | ir::CmpOp::Ne);
            if let Some((name, reflected)) = match op {
                ir::CmpOp::Lt => Some(("__lt__", "__gt__")),
                ir::CmpOp::Le => Some(("__le__", "__ge__")),
                ir::CmpOp::Gt => Some(("__gt__", "__lt__")),
                ir::CmpOp::Ge => Some(("__ge__", "__le__")),
                ir::CmpOp::Eq => Some(("__eq__", "__eq__")),
                ir::CmpOp::Ne => Some(("__ne__", "__ne__")),
                _ => None,
            } {
                let l = tagged_by(lhs, tags, *lhs_id);
                let r = tagged_by(rhs, tags, *rhs_id);
                let mut arms = Vec::new();
                if needs_instance_dunder(state, l, name) { arms.push((l, name, r)); }
                if needs_instance_dunder(state, r, reflected) { arms.push((r, reflected, l)); }
                if !arms.is_empty() && tags.tag(*dst) == ir::tags::Tag::Top && state.pending_compare_join.is_none() {
                    let instruction = placeholder_instruction("COMPARE_OP", 0);
                    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                        .ok_or("comparison outside a function")?;
                    let payload = entry_alloca(state, state.f64_type, "cmp_dunder_payload")?;
                    let tag = entry_alloca(state, state.i32_type, "cmp_dunder_tag")?;
                    let join = state.context.append_basic_block(function, "cmp_dunder_join");
                    let missing = ordering_refusal(op.symbol());
                    let mut settled = false;
                    let mut eq_saw_ni: Option<inkwell::values::PointerValue<'ctx>> = None;
                    if equality {
                        let slot = entry_alloca(state, state.context.bool_type(), "cmp_eq_saw_ni")?;
                        state.builder.build_store(slot, state.context.bool_type().const_zero()).map_err(builder_error)?;
                        eq_saw_ni = Some(slot);
                    }
                    let refuse_bb = if !equality {
                        Some(state.context.append_basic_block(function, "cmp_dunder_refuse"))
                    } else {
                        None
                    };
                    for (receiver, method, other) in arms {
                        let hit = state.context.append_basic_block(function, "cmp_dunder_instance");
                        let next = state.context.append_basic_block(function, "cmp_dunder_next");
                        if receiver.known_tag == Some(TAG_OBJECT) {
                            state.builder.build_unconditional_branch(hit).map_err(builder_error)?;
                        } else {
                            let is_object = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
                                receiver.runtime.tag(), tag_const(state, TAG_OBJECT), "cmp_is_instance").map_err(builder_error)?;
                            state.builder.build_conditional_branch(is_object, hit, next).map_err(builder_error)?;
                        }
                        state.builder.position_at_end(hit);
                        // A class without the dunder or returning NotImplemented
                        // continues to the next arm before raising or falling back.
                        let value = emit_instance_dunder_call_or(state, scratch, &instruction, receiver,
                            method, &[other], next)?;
                        if let Some(value) = value {
                            let is_ni = emit_is_not_implemented(state, value)?;
                            let ni_bb = state.context.append_basic_block(function, "cmp_dunder_ni");
                            let store_bb = state.context.append_basic_block(function, "cmp_dunder_store");
                            state.builder.build_conditional_branch(is_ni, ni_bb, store_bb).map_err(builder_error)?;
                            state.builder.position_at_end(ni_bb);
                            if let Some(slot) = eq_saw_ni {
                                state.builder.build_store(slot, state.context.bool_type().const_int(1, false)).map_err(builder_error)?;
                            }
                            state.builder.build_unconditional_branch(next).map_err(builder_error)?;
                            state.builder.position_at_end(store_bb);
                            state.builder.build_store(payload, value.payload()).map_err(builder_error)?;
                            state.builder.build_store(tag, value.tag()).map_err(builder_error)?;
                            state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                        }
                        state.builder.position_at_end(next);
                    }
                    if let Some(refuse_bb) = refuse_bb {
                        let any_obj = if l.known_tag == Some(TAG_OBJECT) || r.known_tag == Some(TAG_OBJECT) {
                            state.context.bool_type().const_int(1, false)
                        } else {
                            emit_any_object(state, l.runtime, r.runtime)?
                        };
                        let plain_bb = state.context.append_basic_block(function, "cmp_dunder_plain");
                        state.builder.build_conditional_branch(any_obj, refuse_bb, plain_bb).map_err(builder_error)?;
                        state.builder.position_at_end(refuse_bb);
                        if state.uses_exceptions {
                            emit_raise_builtin(state, scratch, &instruction, EXC_CODE_TYPE, missing)?;
                        } else {
                            emit_trap(state, &format!("pyib: {missing}"))?;
                        }
                        if !block_has_terminator(state) {
                            state.builder.build_unreachable().map_err(builder_error)?;
                        }
                        state.builder.position_at_end(plain_bb);
                        if l.known_tag == Some(TAG_OBJECT) || r.known_tag == Some(TAG_OBJECT) {
                            settled = true;
                        }
                    } else if let Some(slot) = eq_saw_ni {
                        // Avoid re-entering pyib_deep_equal (which would invoke
                        // __eq__ a second time) when an arm returned NotImplemented.
                        let saw_ni = state.builder.build_load(state.context.bool_type(), slot, "cmp_eq_ni_flag")
                            .map_err(builder_error)?.into_int_value();
                        let id_bb = state.context.append_basic_block(function, "cmp_eq_identity_fallback");
                        let plain_bb = state.context.append_basic_block(function, "cmp_eq_plain");
                        state.builder.build_conditional_branch(saw_ni, id_bb, plain_bb).map_err(builder_error)?;
                        state.builder.position_at_end(id_bb);
                        let same_tag = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
                            l.runtime.tag(), r.runtime.tag(), "cmp_eq_same_tag").map_err(builder_error)?;
                        let same_val = state.builder.build_float_compare(inkwell::FloatPredicate::OEQ,
                            l.runtime.payload(), r.runtime.payload(), "cmp_eq_same_val").map_err(builder_error)?;
                        let eq_id = state.builder.build_and(same_tag, same_val, "cmp_eq_is_same").map_err(builder_error)?;
                        let bit = if matches!(op, ir::CmpOp::Ne) {
                            state.builder.build_not(eq_id, "cmp_ne_is_diff").map_err(builder_error)?
                        } else {
                            eq_id
                        };
                        let as_f64 = state.builder.build_unsigned_int_to_float(bit, state.f64_type, "cmp_eq_id_f64")
                            .map_err(builder_error)?;
                        state.builder.build_store(payload, as_f64).map_err(builder_error)?;
                        state.builder.build_store(tag, tag_const(state, TAG_BOOL)).map_err(builder_error)?;
                        state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                        state.builder.position_at_end(plain_bb);
                    }
                    if settled {
                        // Every path took an instance arm: no plain comparison
                        // to emit, and none that would compile on an instance.
                        state.builder.build_unreachable().map_err(builder_error)?;
                        state.builder.position_at_end(join);
                        let value = state.builder.build_load(state.f64_type, payload, "cmp_dunder_result")
                            .map_err(builder_error)?.into_float_value();
                        let kind = state.builder.build_load(state.i32_type, tag, "cmp_dunder_result_tag")
                            .map_err(builder_error)?.into_int_value();
                        values.insert(*dst, RuntimeValue::new(value, kind));
                        return Ok(());
                    }
                    state.pending_compare_join = Some((join, payload, tag));
                }
            }
            // An ordering or equality against an array is elementwise, and its
            // result is an *array of bools* rather than a bool. Taken before
            // anything is pushed, like the set arm in `Bin` above: the scalar
            // path would compare two payloads -- two table ids -- and answer a
            // single `False`, which is what it did until this existed.
            //
            // `is`/`is not` are deliberately not here. They compare identity,
            // and for an array that is its table id, which is the same answer
            // every other container gives.
            if matches!(
                op,
                ir::CmpOp::Eq
                    | ir::CmpOp::Ne
                    | ir::CmpOp::Lt
                    | ir::CmpOp::Le
                    | ir::CmpOp::Gt
                    | ir::CmpOp::Ge
            ) && (tags.tag(*lhs_id) == ir::tags::Tag::Array
                || tags.tag(*rhs_id) == ir::tags::Tag::Array)
            {
                if let Some(result) = emit_array_binary(
                    state,
                    op.symbol(),
                    (lhs, tags.tag(*lhs_id)),
                    (rhs, tags.tag(*rhs_id)),
                )? {
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // Neither operand is known to be an array, but the program uses
            // NumPy and one of them is untyped. The lattice answers `Top` for
            // such a comparison (see `tags.rs`), so the result may be either a
            // bool or an array of bools: branch on the tags at run time. The
            // array side calls the runtime and parks its answer; the scalar
            // side is the rest of this arm, and the instruction loop joins the
            // two once it returns (`pending_compare_join`).
            //
            // An operand the lattice never reached (`Bottom`) leaves the result
            // typed `Bool`, and an array there would break whatever reads it as
            // one -- so that shape still stops, naming the fix.
            if state.uses_arrays()
                && matches!(op, ir::CmpOp::Eq | ir::CmpOp::Ne | ir::CmpOp::Lt
                    | ir::CmpOp::Le | ir::CmpOp::Gt | ir::CmpOp::Ge)
                && (matches!(tags.tag(*lhs_id), ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                    || matches!(tags.tag(*rhs_id), ir::tags::Tag::Top | ir::tags::Tag::Bottom))
            {
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                    .ok_or("comparison outside a function")?;
                let array_bb = state.context.append_basic_block(function, "untyped_cmp_array");
                let ok_bb = state.context.append_basic_block(function, "untyped_cmp_scalar");
                let array_tag = tag_const(state, TAG_ARRAY);
                let left = state.builder.build_int_compare(inkwell::IntPredicate::EQ, lhs.tag(),
                    array_tag, "untyped_cmp_lhs_array").map_err(builder_error)?;
                let right = state.builder.build_int_compare(inkwell::IntPredicate::EQ, rhs.tag(),
                    array_tag, "untyped_cmp_rhs_array").map_err(builder_error)?;
                let either = state.builder.build_or(left, right, "untyped_cmp_array_any")
                    .map_err(builder_error)?;
                state.builder.build_conditional_branch(either, array_bb, ok_bb).map_err(builder_error)?;
                state.builder.position_at_end(array_bb);
                if tags.tag(*dst) == ir::tags::Tag::Top {
                    let code = match op {
                        ir::CmpOp::Eq => 6,
                        ir::CmpOp::Ne => 7,
                        ir::CmpOp::Lt => 8,
                        ir::CmpOp::Le => 9,
                        ir::CmpOp::Gt => 10,
                        _ => 11,
                    };
                    let status_slot = entry_alloca(state, state.i32_type, "untyped_cmp_status")?;
                    let message_slot = entry_alloca(state, state.f64_type, "untyped_cmp_message")?;
                    let id = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_value_array_compare"),
                            &[
                                lhs.payload().into(),
                                lhs.tag().into(),
                                rhs.payload().into(),
                                rhs.tag().into(),
                                state.i32_type.const_int(code, false).into(),
                                status_slot.into(),
                                message_slot.into(),
                            ],
                            "untyped_cmp_array_value",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_value_array_compare returned void".to_owned())?
                        .into_float_value();
                    let status = state
                        .builder
                        .build_load(state.i32_type, status_slot, "untyped_cmp_status_value")
                        .map_err(builder_error)?
                        .into_int_value();
                    let instruction = placeholder_instruction("COMPARE_OP", 0);
                    emit_negative_status_raise(state, scratch, &instruction, status, message_slot, "TypeError")?;
                    let result = RuntimeValue::new(id, tag_const(state, TAG_ARRAY));
                    region.track(state, *dst, result)?;
                    // An instance arm above may already have opened the join;
                    // this arm parks its answer in the same slots.
                    let (join, payload, tag) = match state.pending_compare_join {
                        Some(pending) => pending,
                        None => (
                            state.context.append_basic_block(function, "untyped_cmp_join"),
                            entry_alloca(state, state.f64_type, "untyped_cmp_payload")?,
                            entry_alloca(state, state.i32_type, "untyped_cmp_tag")?,
                        ),
                    };
                    state.builder.build_store(payload, result.payload()).map_err(builder_error)?;
                    state.builder.build_store(tag, result.tag()).map_err(builder_error)?;
                    state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                    state.pending_compare_join = Some((join, payload, tag));
                } else {
                    emit_trap(state, &format!(
                        "pyib: '{}' on an array whose type is not known at compile time is not supported; \
                         wrap it with np.array(...)", op.symbol()))?;
                }
                state.builder.position_at_end(ok_bb);
            }
            // Complex equality is both parts equal; `z == w` gives a bool like
            // any scalar. Ordering a complex is a TypeError, so only Eq/Ne are
            // accepted -- anything else refuses, naming the operator.
            if tags.tag(*lhs_id) == ir::tags::Tag::Complex
                || tags.tag(*rhs_id) == ir::tags::Tag::Complex
            {
                if !matches!(op, ir::CmpOp::Eq | ir::CmpOp::Ne) {
                    return Err(format!(
                        "'{}' on a complex is not supported",
                        op.symbol()
                    ));
                }
                let (left, right) = coerce_complex_pair(state, (lhs, rhs))?;
                let equal = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_complex_equal"),
                        &[left.payload().into(), right.payload().into()],
                        "complex_eq",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_complex_equal returned void".to_owned())?
                    .into_int_value();
                let bit = match op {
                    ir::CmpOp::Ne => state
                        .builder
                        .build_not(equal, "complex_ne")
                        .map_err(builder_error)?,
                    _ => equal,
                };
                values.insert(
                    *dst,
                    RuntimeValue::new(
                        state
                            .builder
                            .build_unsigned_int_to_float(bit, state.f64_type, "complex_eq_bit")
                            .map_err(builder_error)?,
                        tag_const(state, TAG_BOOL),
                    ),
                );
                return Ok(());
            }
            // `abs(z) <= 2` -- the magnitude compared against a constant,
            // which never needs the square root.
            //
            // `abs` on a complex is `hypot`, and `hypot` is expensive on
            // purpose: it is written to survive operands whose squares would
            // overflow. A *comparison against a non-negative constant* asks
            // only which side of the threshold the magnitude falls on, and
            // squaring is monotone on non-negatives, so `re*re + im*im` against
            // `c*c` answers the same question -- for NaN (both false), for an
            // infinity (both false), and for an operand so small its square
            // underflows to zero (both true, since the threshold is positive).
            // The one shape squaring could get wrong is a magnitude below the
            // threshold whose square overflows, which needs a threshold near
            // the top of the range and is not what a constant here ever is.
            //
            // Measured on `mandelbrot`, where `while abs(z) <= 2` is the loop
            // condition: `hypot` and its stub were 38 of 165 samples.
            if let Some((z, limit, predicate)) =
                squared_compare(func, tags, *op, *lhs_id, *rhs_id)
            {
                let (re, im) =
                    complex_parts_of(state, values, complex_parts, tags, z, &func.name)?;
                let re2 = state
                    .builder
                    .build_float_mul(re, re, "abs_sq_re")
                    .map_err(builder_error)?;
                let im2 = state
                    .builder
                    .build_float_mul(im, im, "abs_sq_im")
                    .map_err(builder_error)?;
                let sum = state
                    .builder
                    .build_float_add(re2, im2, "abs_sq")
                    .map_err(builder_error)?;
                let bit = state
                    .builder
                    .build_float_compare(
                        match predicate {
                            ir::CmpOp::Lt => inkwell::FloatPredicate::OLT,
                            ir::CmpOp::Le => inkwell::FloatPredicate::OLE,
                            ir::CmpOp::Gt => inkwell::FloatPredicate::OGT,
                            _ => inkwell::FloatPredicate::OGE,
                        },
                        sum,
                        state.f64_type.const_float(limit * limit),
                        "abs_sq_cmp",
                    )
                    .map_err(builder_error)?;
                values.insert(
                    *dst,
                    RuntimeValue::new(
                        state
                            .builder
                            .build_unsigned_int_to_float(bit, state.f64_type, "abs_sq_bit")
                            .map_err(builder_error)?,
                        tag_const(state, TAG_BOOL),
                    ),
                );
                return Ok(());
            }
            // Flag equality against a bare number (DESIGN.md#enums Stage 4):
            // an IntFlag member *is* an int, so `Q.A == 1` and `qab == 3`
            // compare the bits numerically -- but a plain `Flag` member
            // equals nothing but itself, so only IntFlag folds here.
            if matches!(op, ir::CmpOp::Eq | ir::CmpOp::Ne) {
                let lf = enum_flag_const(state, lhs);
                let rf = enum_flag_const(state, rhs);
                let is_intflag = |qual: &String| {
                    state
                        .classes
                        .get(qual)
                        .and_then(|info| info.enum_kind.as_ref())
                        .is_some_and(|kind| {
                            matches!(kind, crate::compiler::EnumKind::IntFlag)
                        })
                };
                let other_is_number = |v: RuntimeValue<'_>, id: ir::ValueId| {
                    matches!(
                        v.tag().get_zero_extended_constant(),
                        Some(TAG_INT) | Some(TAG_FLOAT) | Some(TAG_BOOL)
                    ) || tags.tag(id) == ir::tags::Tag::Number
                };
                let folded: Option<bool> = match (&lf, &rf) {
                    (Some((lq, lbits)), None)
                        if is_intflag(lq) && other_is_number(rhs, *rhs_id) =>
                    {
                        Some(
                            *lbits as f64
                                == rhs
                                    .payload()
                                    .get_constant()
                                    .map_or(f64::NAN, |(p, _)| p),
                        )
                    }
                    (None, Some((rq, rbits)))
                        if is_intflag(rq) && other_is_number(lhs, *lhs_id) =>
                    {
                        Some(
                            lhs.payload()
                                .get_constant()
                                .map_or(f64::NAN, |(p, _)| p)
                                == *rbits as f64,
                        )
                    }
                    _ => None,
                };
                if let Some(equal) = folded {
                    let bit = match op {
                        ir::CmpOp::Ne => !equal,
                        _ => equal,
                    };
                    values.insert(
                        *dst,
                        RuntimeValue::new(
                            state.f64_type.const_float(i64::from(bit) as f64),
                            tag_const(state, TAG_BOOL),
                        ),
                    );
                    return Ok(());
                }
            }
            // `m in flags` between two flag constants is a bit test
            // (`P.R in P.R|W`), not identity or value equality.
            if matches!(op, ir::CmpOp::In | ir::CmpOp::NotIn) {
                if let (Some((lq, lbits)), Some((rq, rbits))) =
                    (enum_flag_const(state, lhs), enum_flag_const(state, rhs))
                {
                    if lq == rq {
                        let contained = (lbits & rbits) == lbits;
                        let bit = match op {
                            ir::CmpOp::NotIn => !contained,
                            _ => contained,
                        };
                        values.insert(
                            *dst,
                            RuntimeValue::new(
                                state.f64_type.const_float(i64::from(bit) as f64),
                                tag_const(state, TAG_BOOL),
                            ),
                        );
                        return Ok(());
                    }
                }
            }
            // Tagged, not bare. `emit_contains_op` routes `x in c` on the
            // container's tag, and a container that arrived through a global
            // load carries its tag in a register rather than as a constant --
            // so without the lattice's answer travelling with it, every `in`
            // on a set fell through to the runtime dispatch, which knows
            // sequences and dicts and answered `False`.
            //
            // `x in Color` for a non-flag enum (DESIGN.md#enums Stage 2): Python 3.12
            // answers it two ways -- identity, so an equal-valued member of
            // *another* enum is out, or a value equal to some canonical
            // member's value, which is why `1 in Color` is True. The first is
            // "tag is ENUM and the class bits match"; the second, one compare
            // per member.
            if matches!(op, ir::CmpOp::In | ir::CmpOp::NotIn) {
                if let Some(enum_cls) =
                    enum_receiver_class(state, func, *rhs_id)
                {
                    let info = state
                        .classes
                        .get(&enum_cls)
                        .ok_or_else(|| format!("enum class '{enum_cls}' vanished"))?
                        .clone();
                    let is_enum = state.builder.build_int_compare(
                        inkwell::IntPredicate::EQ,
                        lhs.tag(),
                        tag_const(state, TAG_ENUM),
                        "enum_in_is_enum",
                    ).map_err(builder_error)?;
                    let packed = float_to_i32(state, lhs.payload(), "enum_in_packed")?;
                    let class_bits = state.builder.build_right_shift(
                        packed,
                        state.i32_type.const_int(16, false),
                        false,
                        "enum_in_class_bits",
                    ).map_err(builder_error)?;
                    let same_class = state.builder.build_int_compare(
                        inkwell::IntPredicate::EQ,
                        class_bits,
                        state.i32_type.const_int(info.index, false),
                        "enum_in_same_class",
                    ).map_err(builder_error)?;
                    let mut contained = state.builder.build_and(
                        is_enum,
                        same_class,
                        "enum_in_contained",
                    ).map_err(builder_error)?;
                    // Value matches: numeric members compare as floats, string
                    // members through content equality.
                    for m in &info.enum_members {
                        let matches_value = match &m.value {
                            JsonValue::Number(n) => {
                                let f = n.as_f64().unwrap_or(0.0);
                                state.builder.build_float_compare(
                                    inkwell::FloatPredicate::OEQ,
                                    lhs.payload(),
                                    state.f64_type.const_float(f),
                                    "enum_in_value_num",
                                ).map_err(builder_error)?
                            }
                            JsonValue::String(text) => {
                                let Some(text_id) = state.string_ids.get(text).copied() else {
                                    return Err(format!(
                                        "enum value string '{text}' not interned"
                                    ));
                                };
                                state.builder.build_call(
                                    state.rt.get("pyib_string_eq"),
                                    &[
                                        lhs.payload().into(),
                                        state.f64_type.const_float(text_id as f64).into(),
                                    ],
                                    "enum_in_value_str",
                                )
                                .map_err(builder_error)?
                                .try_as_basic_value()
                                .basic()
                                .ok_or_else(|| "pyib_string_eq returned void".to_owned())?
                                .into_int_value()
                            }
                            JsonValue::Bool(b) => state.builder.build_int_compare(
                                inkwell::IntPredicate::EQ,
                                float_to_i32(state, lhs.payload(), "enum_in_bool")?,
                                state.i32_type.const_int(u64::from(*b), false),
                                "enum_in_value_bool",
                            ).map_err(builder_error)?,
                            _ => continue,
                        };
                        contained = state.builder.build_or(
                            contained,
                            matches_value,
                            "enum_in_any",
                        ).map_err(builder_error)?;
                    }
                    let bit = match op {
                        ir::CmpOp::NotIn => state.builder.build_not(contained, "enum_notin")
                            .map_err(builder_error)?,
                        _ => contained,
                    };
                    let result = RuntimeValue::new(
                        state
                            .builder
                            .build_unsigned_int_to_float(bit, state.f64_type, "enum_in_f64")
                            .map_err(builder_error)?,
                        tag_const(state, TAG_BOOL),
                    );
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // Runtime member values: a payload that reached a global or a list
            // has no compile-time constant to fold (`m in rw`, `rw == 3`), so
            // the registered tables answer instead (DESIGN.md#enums Stage 4).
            //
            // Containment is a bit test between two masks; a non-member lhs
            // reads -1 and stays out. Equality against a bare number folds
            // only for the numeric kinds (IntEnum, IntFlag) -- a plain member
            // equals nothing but itself.
            if matches!(op, ir::CmpOp::In | ir::CmpOp::NotIn)
                && tags.tag(*rhs_id) == ir::tags::Tag::Enum
            {
                let lhs_mask = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_enum_mask_of"),
                        &[lhs.payload().into()],
                        "enum_in_lhs_mask",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_enum_mask_of returned void".to_owned())?
                    .into_float_value();
                let rhs_mask = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_enum_mask_of"),
                        &[rhs.payload().into()],
                        "enum_in_rhs_mask",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_enum_mask_of returned void".to_owned())?
                    .into_float_value();
                let zero = state.f64_type.const_float(0.0);
                let lhs_ok = state
                    .builder
                    .build_float_compare(
                        inkwell::FloatPredicate::OGE,
                        lhs_mask,
                        zero,
                        "enum_in_lhs_ok",
                    )
                    .map_err(builder_error)?;
                let lm = float_to_i32(state, lhs_mask, "enum_in_lm")?;
                let rm = float_to_i32(state, rhs_mask, "enum_in_rm")?;
                let masked = state
                    .builder
                    .build_and(lm, rm, "enum_in_and")
                    .map_err(builder_error)?;
                let subset = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        masked,
                        lm,
                        "enum_in_subset",
                    )
                    .map_err(builder_error)?;
                let contained = state
                    .builder
                    .build_and(lhs_ok, subset, "enum_in_contained_rt")
                    .map_err(builder_error)?;
                let bit = match op {
                    ir::CmpOp::NotIn => {
                        let negated =
                            state.builder.build_not(contained, "enum_notin_rt");
                        negated.map_err(builder_error)?
                    }
                    _ => contained,
                };
                values.insert(
                    *dst,
                    RuntimeValue::new(
                        state
                            .builder
                            .build_unsigned_int_to_float(bit, state.f64_type, "enum_in_f64rt")
                            .map_err(builder_error)?,
                        tag_const(state, TAG_BOOL),
                    ),
                );
                return Ok(());
            }
            if matches!(op, ir::CmpOp::Eq | ir::CmpOp::Ne) {
                let triple = if tags.tag(*lhs_id) == ir::tags::Tag::Enum {
                    Some((lhs, rhs, *rhs_id))
                } else if tags.tag(*rhs_id) == ir::tags::Tag::Enum {
                    Some((rhs, lhs, *lhs_id))
                } else {
                    None
                };
                let other_is_number_known = |v: RuntimeValue<'_>, id: ir::ValueId| {
                    matches!(
                        v.tag().get_zero_extended_constant(),
                        Some(TAG_INT) | Some(TAG_FLOAT) | Some(TAG_BOOL)
                    ) || tags.tag(id) == ir::tags::Tag::Number
                };
                if let Some((member, other, other_id)) = triple {
                    if other_is_number_known(other, other_id) {
                        let kind = state
                            .builder
                            .build_call(
                                state.rt.get("pyib_enum_kind_of"),
                                &[member.payload().into()],
                                "enum_eq_kind",
                            )
                            .map_err(builder_error)?
                            .try_as_basic_value()
                            .basic()
                            .ok_or_else(|| "pyib_enum_kind_of returned void".to_owned())?
                            .into_int_value();
                        let mask = state
                            .builder
                            .build_call(
                                state.rt.get("pyib_enum_mask_of"),
                                &[member.payload().into()],
                                "enum_eq_mask",
                            )
                            .map_err(builder_error)?
                            .try_as_basic_value()
                            .basic()
                            .ok_or_else(|| "pyib_enum_mask_of returned void".to_owned())?
                            .into_float_value();
                        // Numeric kinds only: 1=IntEnum, 4=IntFlag.
                        let int_kind = state
                            .builder
                            .build_int_compare(
                                inkwell::IntPredicate::EQ,
                                kind,
                                state.i32_type.const_int(1, false),
                                "enum_eq_kind_int",
                            )
                            .map_err(builder_error)?;
                        let intflag_kind = state
                            .builder
                            .build_int_compare(
                                inkwell::IntPredicate::EQ,
                                kind,
                                state.i32_type.const_int(4, false),
                                "enum_eq_kind_intflag",
                            )
                            .map_err(builder_error)?;
                        let numeric = state
                            .builder
                            .build_or(int_kind, intflag_kind, "enum_eq_numeric")
                            .map_err(builder_error)?;
                        let value_eq = state
                            .builder
                            .build_float_compare(
                                inkwell::FloatPredicate::OEQ,
                                mask,
                                other.payload(),
                                "enum_eq_value",
                            )
                            .map_err(builder_error)?;
                        let mut equal = state
                            .builder
                            .build_and(numeric, value_eq, "enum_eq_both")
                            .map_err(builder_error)?;
                        if *op == ir::CmpOp::Ne {
                            equal = state.builder.build_not(equal, "enum_eq_ne").map_err(builder_error)?;
                        }
                        values.insert(
                            *dst,
                            RuntimeValue::new(
                                state
                                    .builder
                                    .build_unsigned_int_to_float(
                                        equal,
                                        state.f64_type,
                                        "enum_eq_f64",
                                    )
                                    .map_err(builder_error)?,
                                tag_const(state, TAG_BOOL),
                            ),
                        );
                        return Ok(());
                    }
                }
            }
            // DESIGN.md#enums Stage 3, equality and ordering: an `IntEnum`/`StrEnum`
            // member compares by its *value* against a non-member (`P.LOW ==
            // 1`, `S.A == "a"`, `P.LOW < P.HIGH`). Unwrap only when the other
            // side is not itself an enum member -- two members of a plain
            // `Enum` compare by identity, and unwrapping both would make
            // equal-valued members of different classes equal.
            let lhs_is_member = enum_const_member(state, lhs).is_some();
            let rhs_is_member = enum_const_member(state, rhs).is_some();
            let unwrap_orderings = matches!(
                op,
                ir::CmpOp::Lt | ir::CmpOp::Le | ir::CmpOp::Gt | ir::CmpOp::Ge
            );
            let mut lhs_op = tagged_by(lhs, tags, *lhs_id);
            let mut rhs_op = tagged_by(rhs, tags, *rhs_id);
            if !(lhs_is_member && rhs_is_member) || unwrap_orderings {
                if lhs_is_member {
                    if let Some((_, unwrapped)) = enum_const_member(state, lhs) {
                        lhs_op.known_tag = unwrapped.tag().get_zero_extended_constant();
                        lhs_op.runtime = unwrapped;
                        lhs_op.known_string_id = None;
                    }
                }
                if rhs_is_member {
                    if let Some((_, unwrapped)) = enum_const_member(state, rhs) {
                        rhs_op.known_tag = unwrapped.tag().get_zero_extended_constant();
                        rhs_op.runtime = unwrapped;
                        rhs_op.known_string_id = None;
                    }
                }
            }
            push_value_info(state, scratch, lhs_op)?;
            push_value_info(state, scratch, rhs_op)?;
            // `is` and `in` are not orderings and have their own emitters; the
            // oparg carries the negation, which is how `is not` and `not in`
            // reach the same two.
            match op {
                ir::CmpOp::Is | ir::CmpOp::IsNot | ir::CmpOp::In | ir::CmpOp::NotIn => {
                    let negated = matches!(op, ir::CmpOp::IsNot | ir::CmpOp::NotIn);
                    let mut instruction = placeholder_instruction("IS_OP", 0);
                    instruction.arg = Some(i64::from(negated));
                    if matches!(op, ir::CmpOp::Is | ir::CmpOp::IsNot) {
                        emit_is_op(state, scratch, &instruction)?;
                    } else {
                        emit_contains_op(state, scratch, &instruction)?;
                    }
                }
                // The lattice tags, handed down rather than re-derived: the
                // emitter's value stack goes through memory, so a constant tag
                // pushed here is a `load` by the time the gate reads it.
                _ => emit_compare_op_with(
                    state,
                    scratch,
                    op.symbol(),
                    lattice_is_numeric(tags.tag(*lhs_id))
                        && lattice_is_numeric(tags.tag(*rhs_id)),
                )?,
            }
            emit_propagation_check(state, scratch, &placeholder_instruction("COMPARE_OP", 0))?;
            let result = pop_value(state, scratch)?;
            values.insert(*dst, result);
        }
        ir::Inst::Un { dst, op, val } => {
            // Both parts negated, in registers, before the lookup an unboxed
            // operand would fail. `~` and `not` still refuse below.
            if *op == ir::UnOp::Neg
                && tags.tag(*val) == ir::tags::Tag::Complex
                && (unboxed_complex.contains(dst) || complex_parts.contains_key(val))
            {
                let (re, im) =
                    complex_parts_of(state, values, complex_parts, tags, *val, &func.name)?;
                let parts = (
                    state.builder.build_float_neg(re, "complex_re").map_err(builder_error)?,
                    state.builder.build_float_neg(im, "complex_im").map_err(builder_error)?,
                );
                deliver_complex(state, *dst, parts, unboxed_complex, complex_parts, values, region)?;
                return Ok(());
            }
            let operand = lookup(values, *val, &func.name)?;
            // `-v` and `~v` on an instance are its `__neg__` / `__invert__`.
            if let Some((name, opname)) = match op {
                ir::UnOp::Neg => Some(("__neg__", "UNARY_NEGATIVE")),
                ir::UnOp::Invert => Some(("__invert__", "UNARY_INVERT")),
                ir::UnOp::Not => None,
            } {
                let info = tagged_by(operand, tags, *val);
                let dunder = needs_instance_dunder(state, info, name);
                let arrays = state.uses_arrays() && info.known_tag.is_none();
                if dunder || arrays {
                    let missing = if *op == ir::UnOp::Neg { "bad operand type for unary -" } else { "bad operand type for unary ~" };
                    let negate = *op == ir::UnOp::Neg;
                    let fallback = |state: &mut CompilerState<'ctx>, scratch: &mut UnitState<'ctx>| {
                            let scalar = |state: &mut CompilerState<'ctx>, scratch: &mut UnitState<'ctx>| {
                                emit_unary_number(state, scratch, operand, negate)
                            };
                            if !arrays { return scalar(state, scratch); }
                            // An untyped operand in a program with arrays may be
                            // one: `-self.data` inside `__neg__`.
                            let is_array = emit_tag_in(state, operand.tag(), &[TAG_ARRAY])?;
                            emit_branch_value(state, scratch, is_array, |state, _| {
                                if !negate { return crate::compiler::builtins::numpy::emit_array_invert(state, operand); }
                                let id = state.builder.build_call(state.rt.get("pyib_array_unary"),
                                    &[operand.payload().into(), state.i32_type.const_zero().into()], "array_negative")
                                    .map_err(builder_error)?.try_as_basic_value().basic()
                                    .ok_or("array negative returned void")?.into_float_value();
                                Ok(RuntimeValue::new(id, tag_const(state, TAG_ARRAY)))
                            }, scalar)
                        };
                    let result = if dunder {
                        emit_instance_dunder(state, scratch, &placeholder_instruction(opname, 0),
                            info, name, &[], missing, fallback)?
                    } else {
                        fallback(state, scratch)?
                    };
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            if tags.tag(*val) == ir::tags::Tag::Array {
                if *op == ir::UnOp::Invert {
                    let result = crate::compiler::builtins::numpy::emit_array_invert(state, operand)?;
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
                if *op == ir::UnOp::Neg {
                    let id = state.builder.build_call(state.rt.get("pyib_array_unary"),
                        &[operand.payload().into(), state.i32_type.const_zero().into()], "array_negative")
                        .map_err(builder_error)?.try_as_basic_value().basic()
                        .ok_or_else(|| "array negative returned void".to_owned())?.into_float_value();
                    let result = RuntimeValue::new(id, tag_const(state, TAG_ARRAY));
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // `-z` on a complex negates both parts through the table; `~z` has
            // no meaning and the invert arm below would read the row id as a
            // number, so it refuses before that.
            if tags.tag(*val) == ir::tags::Tag::Complex {
                if *op == ir::UnOp::Invert {
                    return Err("'~' on a complex is not supported".to_owned());
                }
                if *op == ir::UnOp::Not {
                    return Err("'not' on a complex is not supported".to_owned());
                }
                let id = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_complex_neg"),
                        &[operand.payload().into()],
                        "complex_neg",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_complex_neg returned void".to_owned())?
                    .into_float_value();
                region.track(state, *dst, RuntimeValue::new(id, tag_const(state, TAG_COMPLEX)))?;
                values.insert(
                    *dst,
                    RuntimeValue::new(id, tag_const(state, TAG_COMPLEX)),
                );
                return Ok(());
            }
            // `~flag` inverts within the bits the class claims, folding to a
            // composite (DESIGN.md#enums Stage 4): `~P.R` is `<P.W|X: 6>`.
            if *op == ir::UnOp::Invert {
                if let Some((qual, bits)) = enum_flag_const(state, operand) {
                    let claimed = enum_flag_claimed_bits(state, &qual);
                    let mask = claimed & !bits;
                    let class_index = state
                        .classes
                        .get(&qual)
                        .ok_or_else(|| format!("enum class '{qual}' vanished"))?
                        .index;
                    let packed = (class_index << 16) | ENUM_FLAG_COMPOSITE | mask;
                    values.insert(
                        *dst,
                        RuntimeValue::new(
                            state.f64_type.const_float(packed as f64),
                            tag_const(state, TAG_ENUM),
                        ),
                    );
                    return Ok(());
                }
                let result = emit_unary_number(state, scratch, operand, false)?;
                values.insert(*dst, result);
                return Ok(());
            }
            let result = match op {
                // Invert never reaches here: the arm above returns for every
                // operand shape it can see.
                ir::UnOp::Invert => unreachable!("invert handled above"),
                // `-x` keeps its operand's type, so `-1` stays an int.
                ir::UnOp::Neg => emit_unary_number(state, scratch, operand, true)?,
                ir::UnOp::Not => {
                    // Through the emitter's truthiness, so `not x` and `if x:`
                    // cannot disagree about what is falsy.
                    push_value(state, scratch, operand)?;
                    let info = pop_value_info(state, scratch)?;
                    let truthy = emit_truthy(state, scratch, info)?;
                    let falsy = state
                        .builder
                        .build_not(truthy, "ir_not")
                        .map_err(builder_error)?;
                    RuntimeValue::new(
                        state
                        .builder
                        .build_unsigned_int_to_float(falsy, state.f64_type, "ir_not_f64")
                        .map_err(builder_error)?,
                        tag_const(state, TAG_BOOL),
                    )
                }
            };
            values.insert(*dst, result);
        }
        // Pushed onto the scratch stack and handed to the emitter's own
        // builders, so the allocation and growth policy stay in one place.
        ir::Inst::Subscript { dst, container, index } => {
            if !matches!(tags.tag(*container), ir::tags::Tag::Dict | ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom) {
                refuse_bigint(state, lookup(values, *index, &func.name)?, "indexing")?;
            }
            // An index loop's unpacking subscript: the container is the loop
            // *counter*, not a container at all, and the constant position
            // selects what it stands for. `enumerate(xs)` unpacks to
            // `(index, xs[index])` -- position 0 is the counter itself, tagged
            // `Int`, and position 1 reads the source at it. `zip(xs, ys)`
            // unpacks to `(xs[index], ys[index])` -- every position reads its
            // own source. Anything else on an index-loop element is a shape the
            // pre-scan excluded, so it cannot reach here.
            if let Some((counter, sources)) = index_loops.get(container).cloned() {
                let name = &func.name;
                let ordinal = lookup(values, *index, name)?
                    .payload()
                    .get_constant()
                    .map(|(raw, _)| raw as i64)
                    .ok_or_else(|| format!("{name}: index loop subscript is not constant"))?;
                let read = |state: &mut CompilerState<'ctx>,
                            scratch: &mut UnitState<'ctx>,
                            which: usize|
                 -> Result<RuntimeValue<'ctx>, String> {
                    let source = sources
                        .get(which)
                        .copied()
                        .ok_or_else(|| format!("{name}: index loop source missing"))?;
                    let position = float_to_i32(state, counter, "index_loop_ordinal")?;
                    emit_list_load_index(state, scratch, source, position)
                };
                let item = match (sources.len(), ordinal) {
                    // `for index, element in enumerate(xs)`: the counter is the
                    // index the source named.
                    (1, 0) => RuntimeValue::new(counter, tag_const(state, TAG_INT)),
                    (1, 1) => read(state, scratch, 0)?,
                    // `for x, y in zip(xs, ys)`: each position reads its own.
                    (2, 0) => read(state, scratch, 0)?,
                    (2, 1) => read(state, scratch, 1)?,
                    _ => return Err(format!("{name}: index loop subscript out of shape")),
                };
                values.insert(*dst, item);
                return Ok(());
            }
            let container_value = lookup(values, *container, &func.name)?;
            let index_value = lookup(values, *index, &func.name)?;
            // `Color["RED"]`: lookup by name on an enum class (DESIGN.md#enums Stage
            // 2). A compile-time string constant folds to the packed id; a
            // runtime string would need a probe chain over every name, which
            // this refuses by shape rather than emitting.
            let container_tag = tags.tag(*container);
            if matches!(
                container_tag,
                ir::tags::Tag::Class | ir::tags::Tag::Top | ir::tags::Tag::Bottom
            ) {
                if let Some(enum_cls) = enum_receiver_class(state, func, *container) {
                    let is_const_string = index_value.tag().get_zero_extended_constant()
                        == Some(TAG_STRING);
                    let text = is_const_string
                        .then(|| index_value.payload().get_constant())
                        .flatten()
                        .and_then(|(raw, _)| {
                            let id = raw as usize;
                            (raw >= 0.0
                                && raw.fract() == 0.0
                                && id < state.string_values.len())
                            .then(|| state.string_values[id].clone())
                        });
                    let Some(text) = text else {
                        return Err(
                            "enum subscript needs a constant member name".to_owned()
                        );
                    };
                    let info = state
                        .classes
                        .get(&enum_cls)
                        .ok_or_else(|| format!("enum class '{enum_cls}' vanished"))?;
                    let idx = info
                        .enum_all_names
                        .iter()
                        .find(|(name, _)| *name == text)
                        .map(|(_, idx)| *idx)
                        .ok_or_else(|| format!("'{}' has no member '{text}'", enum_cls.rsplit(':').next().unwrap_or(&enum_cls)))?;
                    let packed = (info.index << 16) | idx as u64;
                    values.insert(
                        *dst,
                        RuntimeValue::new(
                            state.f64_type.const_float(packed as f64),
                            tag_const(state, TAG_ENUM),
                        ),
                    );
                    return Ok(());
                }
            }
            if container_tag == ir::tags::Tag::Dict && (state.new_optimizations || dict_updates.values().any(|read| read == dst)) {
                let (result, entry) = emit_dict_load_key_index(
                    state,
                    scratch,
                    container_value,
                    index_value,
                    Some(&placeholder_instruction("BINARY_SUBSCR", 0)),
                )?;
                // A collections miss leaves `entry` at the miss sentinel even
                // though the read produced a value, so a store must not reuse it.
                if !state.uses_collections && !state.uses_thread_spawn {
                    dict_indices.insert(*dst, entry);
                }
                let result = match known_tag_of(tags.tag(*dst)) {
                    Some(tag) => RuntimeValue::new(result.payload(), tag_const(state, tag)),
                    None => result,
                };
                values.insert(*dst, result);
                return Ok(());
            }
            let has_index_dunder = !state.member_implementations("__index__", false).is_empty();
            let index_info = if has_index_dunder
                && matches!(
                    container_tag,
                    ir::tags::Tag::List
                        | ir::tags::Tag::Tuple
                        | ir::tags::Tag::Bytes
                        | ir::tags::Tag::Bytearray
                        | ir::tags::Tag::Str
                        | ir::tags::Tag::Array
                )
                && matches!(
                    tags.tag(*index),
                    ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom
                )
            {
                let coerced = emit_value_index(
                    state,
                    scratch,
                    &placeholder_instruction("BINARY_SUBSCR", 0),
                    index_value,
                    false,
                )?;
                StackValueInfo {
                    runtime: coerced,
                    known_string_id: None,
                    known_tag: None,
                    known_argparser_id: None,
                    known_global_name: None,
                }
            } else {
                tagged_by(index_value, tags, *index)
            };
            push_value_info(state, scratch, tagged_by(container_value, tags, *container))?;
            push_value_info(state, scratch, index_info)?;
            emit_binary_subscr(state, scratch, &placeholder_instruction("BINARY_SUBSCR", 0))?;
            let result = pop_value(state, scratch)?;
            values.insert(*dst, result);
        }
        ir::Inst::SetSubscript { container, index, value } => {
            if !matches!(tags.tag(*container), ir::tags::Tag::Dict | ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom) {
                refuse_bigint(state, lookup(values, *index, &func.name)?, "index assignment")?;
            }
            let value_v = lookup(values, *value, &func.name)?;
            let container_value = lookup(values, *container, &func.name)?;
            let index_value = lookup(values, *index, &func.name)?;
            if let Some(entry) = dict_updates
                .get(&inst_index)
                .and_then(|read| dict_indices.get(read))
            {
                return emit_dict_store_index(state, scratch, container_value, *entry, value_v);
            }
            let index_info = if !state.member_implementations("__index__", false).is_empty()
                && matches!(tags.tag(*container), ir::tags::Tag::List | ir::tags::Tag::Array)
                && matches!(
                    tags.tag(*index),
                    ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom
                )
            {
                let coerced = emit_value_index(
                    state,
                    scratch,
                    &placeholder_instruction("STORE_SUBSCR", 0),
                    index_value,
                    false,
                )?;
                StackValueInfo {
                    runtime: coerced,
                    known_string_id: None,
                    known_tag: None,
                    known_argparser_id: None,
                    known_global_name: None,
                }
            } else {
                tagged_by(index_value, tags, *index)
            };
            // Value, container, index -- the order `emit_store_subscr` pops.
            push_value(state, scratch, value_v)?;
            push_value_info(state, scratch, tagged_by(container_value, tags, *container))?;
            push_value_info(state, scratch, index_info)?;
            emit_store_subscr(state, scratch, &placeholder_instruction("STORE_SUBSCR", 0))?;
        }
        ir::Inst::SetSlice { container, start, end, value, start_none, end_none } => {
            let container_value = lookup(values, *container, &func.name)?;
            let value_v = lookup(values, *value, &func.name)?;
            let receiver = tagged_by(container_value, tags, *container);
            let start_value = lookup(values, *start, &func.name)?;
            let end_value = lookup(values, *end, &func.name)?;
            refuse_bigint(state, start_value, "slice assignment bounds")?;
            refuse_bigint(state, end_value, "slice assignment bounds")?;
            if crate::compiler::emit::ops::needs_instance_dunder(state, receiver, "__setitem__") {
                let key = crate::compiler::emit::lists::emit_slice_object(state, [
                    (start_value, *start_none),
                    (end_value, *end_none),
                    (none_value(state), true),
                ])?;
                let instruction = placeholder_instruction("STORE_SLICE", 0);
                let _ = crate::compiler::emit::ops::emit_instance_dunder_or_base(
                    state,
                    scratch,
                    &instruction,
                    receiver,
                    "__setitem__",
                    &[tagged(key), tagged_by(value_v, tags, *value)],
                    |state, _scratch| {
                        let flag = |omitted: &bool| {
                            state
                                .context
                                .bool_type()
                                .const_int(u64::from(*omitted), false)
                        };
                        state
                            .builder
                            .build_call(
                                state.rt.get("pyib_list_set_slice"),
                                &[
                                    container_value.payload().into(),
                                    start_value.payload().into(),
                                    flag(start_none).into(),
                                    end_value.payload().into(),
                                    flag(end_none).into(),
                                    value_v.payload().into(),
                                ],
                                "list_set_slice",
                            )
                            .map_err(builder_error)?;
                        Ok(none_value(state))
                    },
                )?;
            } else {
                // The runtime helper walks the list tables, so both operands are
                // checked by lattice tag before any of it runs. An allow-list per
                // operand, because the refusal must be loud rather than a list
                // table indexed by a string id -- the same misroute a settled
                // receiver prevents on the read path.
                match tags.tag(*container) {
                    ir::tags::Tag::List | ir::tags::Tag::Top | ir::tags::Tag::Bottom => {}
                    other => {
                        return Err(format!(
                            "slice assignment into a {other:?} is not supported"
                        ));
                    }
                }
                match tags.tag(*value) {
                    ir::tags::Tag::List
                    | ir::tags::Tag::Tuple
                    | ir::tags::Tag::Top
                    | ir::tags::Tag::Bottom => {}
                    other => {
                        return Err(format!(
                            "slice assignment needs a list or a tuple, not a {other:?}"
                        ));
                    }
                }
                let flag = |omitted: &bool| {
                    state
                        .context
                        .bool_type()
                        .const_int(u64::from(*omitted), false)
                };
                state
                    .builder
                    .build_call(
                        state.rt.get("pyib_list_set_slice"),
                        &[
                            container_value.payload().into(),
                            start_value.payload().into(),
                            flag(start_none).into(),
                            end_value.payload().into(),
                            flag(end_none).into(),
                            value_v.payload().into(),
                        ],
                        "list_set_slice",
                    )
                    .map_err(builder_error)?;
            }
        }
        ir::Inst::BuildConstKeyMap { dst, keys, values: items } => {
            for item in items {
                let value = lookup(values, *item, &func.name)?;
                push_value(state, scratch, value)?;
            }
            let keys_value = lookup(values, *keys, &func.name)?;
            push_value(state, scratch, keys_value)?;
            let mut instruction = placeholder_instruction("BUILD_CONST_KEY_MAP", 0);
            instruction.arg = Some(items.len() as i64);
            emit_build_const_key_map(state, scratch, &instruction)?;
            let result = pop_value(state, scratch)?;
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        ir::Inst::BuildSeq { dst, items, tuple } => {
            for item in items {
                let value = lookup(values, *item, &func.name)?;
                push_value(state, scratch, value)?;
            }
            let mut instruction = placeholder_instruction("BUILD_LIST", 0);
            instruction.arg = Some(items.len() as i64);
            let tag = if *tuple { TAG_TUPLE } else { TAG_LIST };
            emit_build_sequence(state, scratch, &instruction, tag)?;
            let result = pop_value(state, scratch)?;
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        ir::Inst::BuildMap { dst, pairs } => {
            for (key, value) in pairs {
                let key = lookup(values, *key, &func.name)?;
                let value = lookup(values, *value, &func.name)?;
                push_value(state, scratch, key)?;
                push_value(state, scratch, value)?;
            }
            let mut instruction = placeholder_instruction("BUILD_MAP", 0);
            instruction.arg = Some(pairs.len() as i64);
            emit_build_map(state, scratch, &instruction)?;
            let result = pop_value(state, scratch)?;
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        ir::Inst::BuildSet { dst, items } => {
            // Through a list, which is what `pyib_set_from_list` takes: the
            // members are already values here, and building the sequence the
            // emitter knows how to build keeps the deduplication and the
            // ordering in the one place that owns them.
            for item in items {
                let value = lookup(values, *item, &func.name)?;
                push_value(state, scratch, value)?;
            }
            let mut instruction = placeholder_instruction("BUILD_LIST", 0);
            instruction.arg = Some(items.len() as i64);
            emit_build_sequence(state, scratch, &instruction, TAG_LIST)?;
            let list = pop_value(state, scratch)?;
            let result = emit_set_from_list(state, list)?;
            // The list is dead the moment the set has copied its members, and
            // it is an allocation with no `ValueId` -- built inside this
            // instruction rather than by one of its own -- so the escape
            // analysis never saw it and no region will ever free it. That made
            // `{i, i + 1, i + 2}` in a loop inside a function leak the list
            // forever: 124 B/iter, the largest of the shapes probed for
            // DESIGN.md#memory's *Untracked intermediates*. Released here rather than
            // tracked because the proof is local and complete --
            // `pyib_set_from_list` copies each member and keeps nothing.
            state
                .builder
                .build_call(
                    state.rt.get("pyib_release_value"),
                    &[
                        list.payload().into(),
                        state.i32_type.const_int(TAG_LIST, false).into(),
                    ],
                    "",
                )
                .map_err(builder_error)?;
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        ir::Inst::SetAdd { set, value } => {
            let set = lookup(values, *set, &func.name)?;
            let element = lookup(values, *value, &func.name)?;
            let element = tagged_by(element, tags, *value);
            state
                .builder
                .build_call(
                    state.rt.get("pyib_set_add"),
                    &[
                        set.payload().into(),
                        element.runtime.payload().into(),
                        element.runtime.tag().into(),
                    ],
                    "ir_set_add",
                )
                .map_err(builder_error)?;
        }
        ir::Inst::SetUpdate { set, source } => {
            let set_value = lookup(values, *set, &func.name)?;
            let source_value = lookup(values, *source, &func.name)?;
            // Which of the two the source is decides which runtime function
            // this is, and a set literal takes the *sequence* one: CPython
            // folds `{1, 2, 3}` to a frozenset constant plus a `SET_UPDATE`,
            // and the bridge hands that constant over as a tuple.
            let from_sequence = matches!(
                known_tag_of(tags.tag(*source)),
                Some(TAG_LIST) | Some(TAG_TUPLE)
            );
            let name = match from_sequence {
                true => "pyib_set_update_from_list",
                false => "pyib_set_update",
            };
            state
                .builder
                .build_call(
                    state.rt.get(name),
                    &[set_value.payload().into(), source_value.payload().into()],
                    "ir_set_update",
                )
                .map_err(builder_error)?;
        }
        ir::Inst::ListExtend { list, source } => {
            let list = lookup(values, *list, &func.name)?;
            let source = lookup(values, *source, &func.name)?;
            emit_list_extend_method(state, scratch, list, source)?;
        }
        ir::Inst::ListAppend { list, value } => {
            let list = lookup(values, *list, &func.name)?;
            let element = lookup(values, *value, &func.name)?;
            emit_list_append_value(state, scratch, list, element)?;
        }
        ir::Inst::MakeRange { dst, start, end, step } => {
            for id in [start, end, step] {
                refuse_bigint(state, lookup(values, *id, &func.name)?, "range bounds")?;
            }
            let start = lookup(values, *start, &func.name)?.payload();
            let end = lookup(values, *end, &func.name)?.payload();
            let step = lookup(values, *step, &func.name)?.payload();
            ranges.insert(*dst, (start, end, step));
            // The value is a row in the range table, carrying all three bounds;
            // the row id is the payload, the way every other non-immediate
            // value indexes a table. `GetIter` keeps the compile-time side
            // channel for a range that stays in its block and reads the table
            // for one that crossed an edge -- see DESIGN.md, *A range's
            // payload*.
            let row = emit_range_new(state, start, end, step)?;
            let value = RuntimeValue::new(row, tag_const(state, TAG_RANGE));
            // The range table recycles its rows now, so a range built and
            // dropped inside a frame is the region's to hand back -- 24 bytes a
            // row that used to be kept for the life of the program, which a
            // comprehension over `range(3)` paid once per iteration.
            region.track(state, *dst, value)?;
            values.insert(*dst, value);
        }
        ir::Inst::GetIter { dst, iterable } => {
            let mut value = lookup(values, *iterable, &func.name)?;
            // An instance whose class defines `__iter__`: iterate what it
            // returns.
            if matches!(tags.tag(*iterable), ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                && value.tag().get_zero_extended_constant().is_none_or(|tag| tag == TAG_OBJECT)
            {
                if let Some(list) = emit_dunder_iter_list(state, scratch, value)? {
                    value = list;
                }
            }
            // A set has nothing to count between: its members sit in slots with
            // holes between them, and the hole pattern is the table's business.
            // So the walk is over a list of them, materialised once here -- the
            // same route the printer takes, which is what stops the two from
            // ever disagreeing about which members a set has.
            if tags.tag(*iterable) == ir::tags::Tag::Set {
                value = emit_set_to_list(state, value)?;
            }
            // A read-open file iterates its LINES: the snapshot `open()` slurped
            // is a string id, and this materialises it into a fresh list of
            // line strings, newline kept on the line it ends. The counted loop
            // below then works on it unchanged. Built once per `GET_ITER`,
            // which is once per loop the way bytecode is shaped.
            if tags.tag(*iterable) == ir::tags::Tag::File {
                let lines = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_str_file_lines"),
                        &[value.payload().into()],
                        "file_lines",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_str_file_lines returned void".to_owned())?
                    .into_float_value();
                value = RuntimeValue::new(lines, tag_const(state, TAG_LIST));
            }
            // A generator is already its own iterator: there is no length to
            // count to and no position to keep, only "step it again", which is
            // what `StepGen` does with the value this passes through. The
            // counted setup below would read its id as a list id.
            if tags.tag(*iterable) == ir::tags::Tag::Generator {
                values.insert(*dst, value);
                return Ok(());
            }
            // An enum class iterates its canonical members (DESIGN.md#enums Stage 2):
            // materialise them once as a list of packed `TAG_ENUM` values and
            // the counted loop below runs unchanged. Aliases are not in it,
            // which is the same answer `len(Color)` gives.
            if let Some(enum_cls) = enum_receiver_class(state, func, *iterable) {
                value = emit_enum_members_list(state, &enum_cls)?;
            }
            // An enum *value* — a composite like `P.R | P.W` most often —
            // iterates one single per set bit (DESIGN.md#enums Stage 4). The class is
            // only known at runtime, so the registry answers.
            if tags.tag(*iterable) == ir::tags::Tag::Enum {
                let list = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_enum_members_of"),
                        &[value.payload().into()],
                        "enum_members_of",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_enum_members_of returned void".to_owned())?
                    .into_float_value();
                value = RuntimeValue::new(list, tag_const(state, TAG_LIST));
            }
            // A generator is already its own iterator. When the lattice could
            // not settle this iterable (e.g. a parameter passed to `iter(x)` or
            // `for x in iterable:` inside `itertools.islice`), draining it into
            // a list would loop forever on infinite generators. Instead, tag
            // the iterator slots with the impossible `step == 0.0` sentinel and
            // keep the raw generator handle so `ForIter` steps it lazily.
            let frame_slots = degen
                .and_then(|degen| degen.iter_locals.get(dst))
                .map(|locals| locals.map(|local| slots[local.0 as usize].value));
            let (current_ptr, end_ptr, step_ptr) = match frame_slots {
                Some([current, end, step]) => (current, end, step),
                None => (
                    entry_alloca(state, state.f64_type, "ir_iter_current")?,
                    entry_alloca(state, state.f64_type, "ir_iter_end")?,
                    entry_alloca(state, state.f64_type, "ir_iter_step")?,
                ),
            };
            if !state.generators.is_empty()
                && known_tag_of(tags.tag(*iterable)).is_none()
                && ranges.get(iterable).is_none()
                && enumerate_sources.get(iterable).is_none()
            {
                let function = state
                    .builder
                    .get_insert_block()
                    .and_then(|block| block.get_parent())
                    .ok_or_else(|| "missing function for dynamic GetIter".to_owned())?;
                let gen_bb = state.context.append_basic_block(function, "ir_iter_gen");
                let ord_bb = state.context.append_basic_block(function, "ir_iter_ord");
                let after_bb = state.context.append_basic_block(function, "ir_iter_after");
                let is_generator = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        value.tag(),
                        tag_const(state, TAG_GENERATOR),
                        "ir_iter_is_generator",
                    )
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_conditional_branch(is_generator, gen_bb, ord_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(gen_bb);
                let zero = state.f64_type.const_float(0.0);
                state.builder.build_store(current_ptr, zero).map_err(builder_error)?;
                state.builder.build_store(end_ptr, zero).map_err(builder_error)?;
                state.builder.build_store(step_ptr, zero).map_err(builder_error)?;
                state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

                state.builder.position_at_end(ord_bb);
                let (walked, (start, end, step)) = emit_protocol_iter_begin(state, scratch, value)?;
                state.builder.build_store(current_ptr, start).map_err(builder_error)?;
                state.builder.build_store(end_ptr, end).map_err(builder_error)?;
                state.builder.build_store(step_ptr, step).map_err(builder_error)?;
                let ord_end = state
                    .builder
                    .get_insert_block()
                    .ok_or_else(|| "missing ordinary GetIter block".to_owned())?;
                state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

                state.builder.position_at_end(after_bb);
                let phi_p = state.builder.build_phi(state.f64_type, "ir_iter_val").map_err(builder_error)?;
                phi_p.add_incoming(&[(&value.payload(), gen_bb), (&walked.payload(), ord_end)]);
                let phi_t = state.builder.build_phi(state.i32_type, "ir_iter_tag").map_err(builder_error)?;
                phi_t.add_incoming(&[(&value.tag(), gen_bb), (&walked.tag(), ord_end)]);
                value = RuntimeValue::new(
                    phi_p.as_basic_value().into_float_value(),
                    phi_t.as_basic_value().into_int_value(),
                );
                iters.insert(
                    *dst,
                    IteratorSlots {
                        current_ptr,
                        end_ptr,
                        step_ptr,
                    },
                );
                values.insert(*dst, value);
                return Ok(());
            }
            // The counted loop below walks six kinds natively: a list, tuple
            // or bytes by index, a str by character, a dict by key, a range
            // between its bounds. A kind settled as one of them keeps it, with
            // the tag made a constant so the per-element read specialises. A
            // kind settled as anything else -- an ndarray walks its leading
            // axis, a set or generator its elements, None or a number is not
            // iterable -- becomes the protocol's list or its TypeError. And an
            // iterable whose kind is only known at run time goes through
            // `pyib_value_iter_begin` below, which does both in one call and
            // hands back the bounds: the loop never guesses a kind, so an
            // array or a function can no longer be read as a list row.
            const COUNTED: [u64; 7] = [TAG_LIST, TAG_TUPLE, TAG_STRING, TAG_DICT, TAG_RANGE, TAG_BYTES, TAG_BYTEARRAY];
            let settled = value
                .tag()
                .get_zero_extended_constant()
                .or_else(|| known_tag_of(tags.tag(*iterable)));
            let counted = settled.is_some_and(|tag| COUNTED.contains(&tag))
                || tags.tag(*iterable) == ir::tags::Tag::Range
                || ranges.contains_key(iterable)
                || enumerate_sources.contains_key(iterable);
            if let (true, Some(tag)) = (counted, settled) {
                value = RuntimeValue::new(value.payload(), tag_const(state, tag));
            } else if !counted && settled.is_some() {
                let list = emit_protocol_call(state, scratch, "pyib_value_iter_list", value)?;
                value = RuntimeValue::new(list, tag_const(state, TAG_LIST));
            }
            // A range counts between its own bounds; anything else counts from
            // zero to a length worked out by the same dispatch `emit_get_iter`
            // uses -- sequence by length, dict by key count, string by
            // character count.
            let (start, end, step) = match ranges.get(iterable).copied() {
                Some(bounds) => bounds,
                // A range that crossed an edge to get here: `ranges` only saw
                // the `MakeRange` that built it in this same function, and this
                // value is a different name for that range -- a local from
                // another block, a module global, a parameter, a phi. Its row
                // is in the range table, so the payload is a row id and the
                // bounds are a read away.
                None if tags.tag(*iterable) == ir::tags::Tag::Range => {
                    emit_range_bounds(state, value)?
                }
                None if value.tag().get_zero_extended_constant() == Some(TAG_RANGE) => {
                    emit_range_bounds(state, value)?
                }
                // Settled (and so a constant tag by now): counted from zero
                // to its length.
                None if value.tag().get_zero_extended_constant().is_some() => {
                    let end = emit_runtime_iter_end(state, scratch, value)?;
                    (state.f64_type.const_float(0.0), end, state.f64_type.const_float(1.0))
                }
                None => {
                    let (walked, bounds) = emit_protocol_iter_begin(state, scratch, value)?;
                    value = walked;
                    bounds
                }
            };
            // An index-loop `zip(xs, ys)` iterates to the *shorter* source,
            // which is what `pyib_zip2` would have built. The first source
            // sized the end above; the second clamps it.
            let end = match enumerate_sources.get(iterable).map(Vec::len) {
                Some(2) => {
                    let second = enumerate_sources.get(iterable).and_then(|sources| sources.get(1).copied());
                    let other = emit_runtime_iter_end(state, scratch, second.expect("two sources stored"))?;
                    let shorter = state
                        .builder
                        .build_float_compare(FloatPredicate::OLT, other, end, "zip_shorter")
                        .map_err(builder_error)?;
                    state
                        .builder
                        .build_select(shorter, other, end, "zip_iter_end")
                        .map_err(builder_error)?
                        .into_float_value()
                }
                _ => end,
            };
            state.builder.build_store(current_ptr, start).map_err(builder_error)?;
            state.builder.build_store(end_ptr, end).map_err(builder_error)?;
            state.builder.build_store(step_ptr, step).map_err(builder_error)?;
            iters.insert(
                *dst,
                IteratorSlots {
                    current_ptr,
                    end_ptr,
                    step_ptr,
                },
            );
            // The iterator *value* is the iterable itself, which is what the
            // emitter leaves on the stack and what `emit_iter_item` indexes.
            values.insert(*dst, value);
        }
        // `generator` is the lattice's business rather than this one's: the
        // emitters below already build a generator when the callee is one, and
        // the tag comes back on the value.
        ir::Inst::CallMethod { dst, obj, name, args, kwnames, .. }
            if is_context_call(name, args.len(), kwnames.len()) && tags.tag(*obj) != ir::tags::Tag::Object =>
        {
            let receiver = tagged_by(lookup(values, *obj, &func.name)?, tags, *obj);
            let bound = args.iter()
                .map(|arg| lookup(values, *arg, &func.name).map(|value| tagged_by(value, tags, *arg)))
                .collect::<Result<Vec<_>, _>>()?;
            let result = emit_context_protocol(state, scratch, name, receiver, &bound)?;
            values.insert(*dst, result);
        }
        ir::Inst::CallMethod { dst, obj, name, args, kwnames, .. }
            if name == "__await__" && args.is_empty() && kwnames.is_empty() =>
        {
            let receiver = tagged_by(lookup(values, *obj, &func.name)?, tags, *obj);
            let result = emit_await_protocol(state, scratch, receiver)?;
            values.insert(*dst, result);
        }
        ir::Inst::CallMethod { dst, obj, name, args, kwnames, .. }
            if is_attribute_store_call(name, args.len(), kwnames.len()) =>
        {
            let receiver = lookup(values, *obj, &func.name)?;
            let key = lookup(values, args[0], &func.name)?;
            let value = lookup(values, args[1], &func.name)?;
            let literal = const_str_of(func, args[0]);
            emit_attribute_store_protocol(state, scratch, tags.tag(*obj), receiver, literal.as_deref(), key, value,
                name == "__setattr__")?;
            values.insert(*dst, none_value(state));
        }
        ir::Inst::CallMethod { dst, obj, name, args, .. }
            if name == "__new__" && tags.tag(*obj) == ir::tags::Tag::BuiltinType && !args.is_empty() =>
        {
            let cls = lookup(values, args[0], &func.name)?;
            let result = if args.len() == 4 {
                cls
            } else {
                emit_allocate_for_class_value(state, cls)?
            };
            values.insert(*dst, result);
        }
        ir::Inst::CallMethod { dst, obj, name, args, .. }
            if name == "register"
                && tags.tag(*obj) == ir::tags::Tag::Class
                && args.len() == 1
                && !state.classes.keys().any(|c| state.resolve_member(c, "register", false).is_some()) =>
        {
            let abc = lookup(values, *obj, &func.name)?;
            let sub = lookup(values, args[0], &func.name)?;
            let out = state
                .builder
                .build_call(
                    state.rt.get("pyib_abc_register"),
                    &[
                        abc.payload().into(),
                        abc.tag().into(),
                        sub.payload().into(),
                        sub.tag().into(),
                    ],
                    "abc_register",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_abc_register returned void".to_owned())?
                .into_float_value();
            values.insert(*dst, RuntimeValue::new(out, sub.tag()));
        }
        ir::Inst::CallMethod { dst, obj, name, args, kwnames, .. } => {
            let mut receiver = lookup(values, *obj, &func.name)?;
            // `self.data.sum(axis=1)` in a class that defines its own `sum`:
            // the untyped receiver may be the ndarray it wraps. An array takes
            // the array method on a side arm that joins after this
            // instruction; everything else continues to the instance dispatch
            // below, which raises a TypeError where no class's method can take
            // these arguments instead of refusing the compile.
            if untyped_array_collision(state, tags.tag(*obj), name) && state.pending_compare_join.is_none() {
                let instruction = placeholder_instruction("CALL", 0);
                let bound = args.iter()
                    .map(|arg| lookup(values, *arg, &func.name).map(|value| tagged_by(value, tags, *arg)))
                    .collect::<Result<Vec<_>, _>>()?;
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                    .ok_or("method call outside a function")?;
                let payload = entry_alloca(state, state.f64_type, "collision_payload")?;
                let tag = entry_alloca(state, state.i32_type, "collision_tag")?;
                let array_bb = state.context.append_basic_block(function, "collision_array");
                let rest_bb = state.context.append_basic_block(function, "collision_instance");
                let join = state.context.append_basic_block(function, "collision_join");
                let is_array = emit_tag_in(state, receiver.tag(), &[TAG_ARRAY])?;
                state.builder.build_conditional_branch(is_array, array_bb, rest_bb).map_err(builder_error)?;
                state.builder.position_at_end(array_bb);
                push_value(state, scratch, RuntimeValue::new(receiver.payload(), tag_const(state, TAG_ARRAY)))?;
                // An array method that cannot take this call's arguments --
                // `self.var(dim, keepdim, unbiased)` on the wrapper -- is
                // refused by its emitter before it builds anything; on this
                // side arm that is CPython's TypeError at run time, not a
                // refused program.
                if emit_array_method(state, scratch, &instruction, name, bound, kwnames).is_err() {
                    if !block_has_terminator(state) {
                        if state.uses_exceptions {
                            emit_raise_builtin(state, scratch, &instruction, EXC_CODE_TYPE,
                                "method cannot bind these arguments")?;
                        } else {
                            emit_trap(state, "pyib: method cannot bind these arguments")?;
                        }
                    }
                } else if !block_has_terminator(state) {
                    let result = pop_value(state, scratch)?;
                    state.builder.build_store(payload, result.payload()).map_err(builder_error)?;
                    state.builder.build_store(tag, result.tag()).map_err(builder_error)?;
                    state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                }
                state.pending_compare_join = Some((join, payload, tag));
                state.builder.position_at_end(rest_bb);
                if !crate::compiler::emit::objects::any_class_binds(state, name, args.len(), kwnames) {
                    if state.uses_exceptions {
                        emit_raise_builtin(state, scratch, &instruction, EXC_CODE_TYPE,
                            "method cannot bind these arguments")?;
                    } else {
                        emit_trap(state, "pyib: method cannot bind these arguments")?;
                    }
                    values.insert(*dst, none_value(state));
                    return Ok(());
                }
            }
            // `dict.fromkeys(iterable, value=None)` on the `dict` class itself.
            if name == "fromkeys" && kwnames.is_empty() && (1..=2).contains(&args.len())
                && class_ref_name(func, *obj).as_deref() == Some("$builtins:dict")
            {
                let source = lookup(values, args[0], &func.name)?;
                let items = emit_protocol_call(state, scratch, "pyib_value_iter_list", source)?;
                let value = match args.get(1) {
                    Some(arg) => lookup(values, *arg, &func.name)?,
                    None => none_value(state),
                };
                let out = state.builder.build_call(state.rt.get("pyib_dict_fromkeys"), &[
                    items.into(), value.payload().into(), value.tag().into(),
                ], "dict_fromkeys").map_err(builder_error)?.try_as_basic_value().basic()
                    .ok_or("pyib_dict_fromkeys returned void")?.into_float_value();
                let result = RuntimeValue::new(out, tag_const(state, TAG_DICT));
                region.track(state, *dst, result)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // `ValueError.__init__(self, errmsg)` or `CustomExc.__init__(self, ...)`.
            if tags.tag(*obj) == ir::tags::Tag::ExcClass && name == "__init__" && !args.is_empty() {
                let bound: Vec<StackValueInfo<'ctx>> = args
                    .iter()
                    .map(|arg| {
                        lookup(values, *arg, &func.name).map(|value| tagged_by(value, tags, *arg))
                    })
                    .collect::<Result<Vec<_>, _>>()?;
                let instruction = placeholder_instruction("CALL", bound.len());
                let result = emit_exception_init_call(
                    state,
                    scratch,
                    &instruction,
                    receiver,
                    &bound,
                    keywords(kwnames),
                )?;
                values.insert(*dst, result);
                return Ok(());
            }
            // `del c[k]` (lowered as `c.__delitem__(k)`): the runtime protocol
            // for every builtin container and builtin-based instance, unless
            // a class here defines `__delitem__` and the receiver may be one
            // of its instances -- then an instance dispatches to it.
            if name == "__delitem__" && args.len() == 1 {
                let key = lookup(values, args[0], &func.name)?;
                let user = state.uses_objects() && state.is_method_name(name)
                    && matches!(tags.tag(*obj), ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom);
                let protocol = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
                    emit_attribute_call(state, unit, "pyib_value_delitem", &[
                        receiver.payload().into(), receiver.tag().into(), key.payload().into(), key.tag().into(),
                    ])?;
                    Ok(none_value(state))
                };
                let result = if user {
                    let instruction = placeholder_instruction("CALL", 0);
                    let key_info = tagged_by(key, tags, args[0]);
                    let is_object = emit_tag_in(state, receiver.tag(), &[TAG_OBJECT])?;
                    emit_branch_value(state, scratch, is_object, |state, unit| {
                        push_value(state, unit, receiver)?;
                        emit_method_call(state, unit, &instruction, name, &[key_info], None, None)?;
                        pop_value(state, unit)
                    }, protocol)?
                } else {
                    protocol(state, scratch)?
                };
                values.insert(*dst, result);
                return Ok(());
            }
            // A list or dict method on a value whose type is not known, in a
            // program with list or dict subclasses: an instance with such a
            // base stands in for its base, which the tag dispatch below then
            // takes like any list or dict.
            if matches!(tags.tag(*obj), ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                && !state.is_method_name(name)
                && builtin_base_method_kinds(state, name).is_some()
                && !untyped_dict_base_method(state, tags.tag(*obj), name)
            {
                let out_tag = entry_alloca(state, state.i32_type, "unwrapped_base_tag")?;
                let payload = state.builder.build_call(state.rt.get("pyib_builtin_base_or_self"), &[
                    receiver.payload().into(), receiver.tag().into(), out_tag.into(),
                ], "unwrapped_base").map_err(builder_error)?.try_as_basic_value().basic()
                    .ok_or("pyib_builtin_base_or_self returned void")?.into_float_value();
                let tag = state.builder.build_load(state.i32_type, out_tag, "unwrapped_base_tag_value")
                    .map_err(builder_error)?.into_int_value();
                receiver = RuntimeValue::new(payload, tag);
            }
            // Tagged, like the stdlib call arm below: an emitter that has to
            // tell one argument *shape* from another has nothing else to read.
            // It is what routes `writer.writerow(mapping)` to the DictWriter
            // path instead of handing a dict's id to the list one.
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| {
                    lookup(values, *arg, &func.name).map(|value| tagged_by(value, tags, *arg))
                })
                .collect::<Result<Vec<_>, _>>()?;
            if let Some(property) = name.strip_prefix("$pyib$set$") {
                let instruction = placeholder_instruction("STORE_ATTR", 0);
                emit_property_modify(state, scratch, &instruction, property, receiver, Some(bound[0]))?;
                values.insert(*dst, none_value(state));
                return Ok(());
            }
            if let Some(property) = name.strip_prefix("$pyib$del$") {
                let instruction = placeholder_instruction("DELETE_ATTR", 0);
                emit_property_modify(state, scratch, &instruction, property, receiver, None)?;
                values.insert(*dst, none_value(state));
                return Ok(());
            }
            // A dict method on a value that may be a dict subclass instance:
            // an instance takes its base dict, anything else stays itself,
            // and the ordinary dict method runs on the result.
            if untyped_dict_base_method(state, tags.tag(*obj), name) {
                let instruction = placeholder_instruction("CALL", 0);
                let is_object = emit_tag_in(state, receiver.tag(), &[TAG_OBJECT])?;
                let target = emit_branch_value(state, scratch, is_object, |state, unit| {
                    let text = state.builder.build_global_string_ptr(name, "dict_method_name").map_err(builder_error)?;
                    let name_value = state.builder.build_call(state.rt.get("pyib_str_new"), &[
                        text.as_pointer_value().into(), state.i32_type.const_int(name.len() as u64, false).into(),
                    ], "dict_method_name_value").map_err(builder_error)?.try_as_basic_value().basic()
                        .ok_or("pyib_str_new returned void")?.into_float_value();
                    let base = emit_attribute_call(state, unit, "pyib_dict_base_for", &[
                        receiver.payload().into(), receiver.tag().into(), name_value.into(),
                    ])?;
                    Ok(RuntimeValue::new(base, tag_const(state, TAG_DICT)))
                }, |_, _| Ok(receiver))?;
                push_value(state, scratch, target)?;
                emit_dict_method(state, scratch, &instruction, name, bound)?;
                let result = pop_value(state, scratch)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // A dict or list method on a dict or list subclass instance whose
            // class does not define it: the method of the instance's base.
            if dict_base_method(state, tags.tag(*obj), name) || list_base_method(state, tags.tag(*obj), name) {
                let instruction = placeholder_instruction("CALL", 0);
                let kinds = builtin_base_method_kinds(state, name).unwrap_or((false, true));
                let result = emit_builtin_base_method(state, scratch, &instruction, receiver, name, bound, kinds)?;
                region.track(state, *dst, result)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // A single reaching constructor proves the receiver's exact class.
            if state.new_optimizations && tags.tag(*obj) == ir::tags::Tag::Object {
                let definition = origins.of(*obj).unwrap_or(*obj);
                let class = func.blocks.iter().flat_map(|b| &b.insts).find_map(|i| {
                    if let ir::Inst::Construct { dst, class, .. } = i {
                        (*dst == definition).then_some(class)
                    } else { None }
                });
                if let Some(class) = class {
                    let class = resolve_ir_name(state, &scratch.module, class);
                    if state.member_binding(name)? == MemberBinding::Instance {
                        if let Some(callee) = state.resolve_member(&class, name, false) {
                            let mut call_args = vec![tagged(receiver)]; call_args.extend_from_slice(&bound);
                            let instruction = placeholder_instruction("CALL", 0);
                            let result = emit_method_implementation(state, scratch, &instruction, &callee, &call_args, keywords(kwnames))?;
                            emit_propagation_check(state, scratch, &instruction)?;
                            region.track(state, *dst, result)?;
                            values.insert(*dst, result);
                            return Ok(());
                        }
                    }
                }
            }
            if untyped_array_method(state, tags.tag(*obj), name) {
                let instruction = placeholder_instruction("CALL", 0);
                let other = method_kind(state, tags.tag(*obj), name);
                emit_untyped_array_method(state, scratch, &instruction, name, receiver, bound,
                    kwnames, other)?;
                let result = pop_value(state, scratch)?;
                region.track(state, *dst, result)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // An untyped receiver, and a name that is a builtin method but
            // also an instance attribute somewhere: an instance takes the
            // runtime method path (which calls a callable stored there), any
            // other value its builtin method.
            if matches!(tags.tag(*obj), ir::tags::Tag::Top | ir::tags::Tag::Bottom) && kwnames.is_empty() {
                if let Some(kind) = attribute_shadowed_builtin_kind(state, name) {
                    let instruction = placeholder_instruction("CALL", 0);
                    let is_object = emit_tag_in(state, receiver.tag(), &[TAG_OBJECT])?;
                    let builtin_args = bound.clone();
                    let result = emit_branch_value(state, scratch, is_object,
                        |state, unit| emit_runtime_method_call(state, unit, &instruction, name, receiver, &bound,
                            None, None, None),
                        |state, unit| {
                            push_value(state, unit, receiver)?;
                            emit_builtin_method(state, unit, &instruction, name, kind, builtin_args, &[])?;
                            pop_value(state, unit)
                        })?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // All four emitters pop the receiver off the stack and push their
            // result, so the shape is the same whichever one this is.
            push_value(state, scratch, receiver)?;
            let instruction = placeholder_instruction("CALL", 0);
            match method_kind(state, tags.tag(*obj), name) {
                Some(BuiltinMethod::Str) => {
                    emit_string_method(state, scratch, &instruction, name, bound, kwnames)?
                }
                // `count`/`index` on a receiver whose type only the runtime
                // knows: one emitter, branching on the tag.
                Some(BuiltinMethod::Shared) => {
                    emit_shared_method(state, scratch, &instruction, name, bound)?
                }
                // The template is the receiver and has to be a constant, which
                // `can_emit` already checked; the emitter pops it and reads all
                // the arguments.
                Some(BuiltinMethod::Format) => {
                    let template = pop_value_info(state, scratch)?;
                    let formatted = emit_string_format(state, &instruction, template, &bound)?;
                    push_value(state, scratch, formatted)?
                }
                Some(BuiltinMethod::List) => {
                    emit_list_method(state, scratch, &instruction, name, bound)?
                }
                Some(BuiltinMethod::Dict) => {
                    emit_dict_method(state, scratch, &instruction, name, bound)?
                }
                Some(BuiltinMethod::Set) => {
                    emit_set_method(state, scratch, &instruction, name, bound)?
                }
                Some(BuiltinMethod::NumpyDtype) => {
                    emit_numpy_dtype_method(state, scratch, &instruction, name, bound)?
                }
                Some(BuiltinMethod::Array) => {
                    emit_array_method(state, scratch, &instruction, name, bound, kwnames)?
                }
                // The receiver comes off the scratch stack the way every other
                // builtin method's does, and the helper takes it explicitly.
                // The file was read in full at `open`, so `read` is a retag
                // and `close` has nothing to do -- the same two answers the
                // emitter's `CallTarget::FileMethod` arm gives.
                // `add_argument(...)` takes its arguments by keyword, and the
                // registry reads the names off the instruction, so the receiver
                // has to arrive as the full `StackValueInfo` -- the parser id
                // rides on it, not on the tag.
                Some(BuiltinMethod::Argparser) => {
                    let mut receiver_info = pop_value_info(state, scratch)?;
                    // The id rides on the receiver info, and it comes from the
                    // definition this use resolves to rather than from the
                    // payload -- which by now may be a load out of a global.
                    // `can_emit` has already established there is one.
                    receiver_info.known_argparser_id = origins
                        .of(*obj)
                        .and_then(|origin| argparsers.get(&origin).copied());
                    // `add_argument`'s names are registered at compile time, so
                    // each has to be an interned constant rather than a value.
                    // The lattice says which arguments are strings and the
                    // payload says which id, which is the same pair
                    // `emit_store_local` reads on the emitter's path.
                    let named: Vec<StackValueInfo<'ctx>> = args
                        .iter()
                        .zip(bound.iter())
                        .map(|(arg, info)| StackValueInfo {
                            known_string_id: match tags.tag(*arg) {
                                ir::tags::Tag::Str => {
                                    const_string_id(state, info.runtime.payload())
                                }
                                _ => None,
                            },
                            ..*info
                        })
                        .collect();
                    let value = emit_argparser_method(
                        state,
                        scratch,
                        &instruction,
                        name,
                        receiver_info,
                        &named,
                        &[],
                    )?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::File) => {
                    let receiver = pop_value(state, scratch)?;
                    if !bound.is_empty() {
                        return Err(format!("file.{name}() takes no arguments"));
                    }
                    let value = match name.as_str() {
                        "close" => none_value(state),
                        _ => RuntimeValue::new(
                            receiver.payload(),
                            tag_const(state, TAG_STRING),
                        ),
                    };
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::WFile) => {
                    let receiver = pop_value(state, scratch)?;
                    let value = emit_wfile_method(
                        state,
                        scratch,
                        &instruction,
                        name,
                        receiver,
                        &bound,
                    )?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Pattern) => {
                    let receiver = pop_value(state, scratch)?;
                    let value =
                        emit_pattern_method(state, scratch, &instruction, name, receiver, &bound)?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Match) => {
                    let receiver = pop_value(state, scratch)?;
                    let value =
                        emit_match_method(state, scratch, &instruction, name, receiver, &bound)?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::CsvWriter) => {
                    let receiver = pop_value(state, scratch)?;
                    // The delimiter the writer was built with, defaulting to the
                    // excel comma when none was given. Looked up through the
                    // definition `*obj` resolves to, the same route the argparser
                    // id takes.
                    let delimiter = origins
                        .of(*obj)
                        .and_then(|origin| csv_delimiters.get(&origin).copied())
                        .unwrap_or(b',' as u64);
                    let value =
                        emit_csv_writer_method(state, &instruction, name, receiver, &bound, delimiter)?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Bytes) => {
                    let receiver = pop_value(state, scratch)?;
                    emit_receiver_tags_guard(state, scratch, &instruction, receiver, &[TAG_BYTES, TAG_BYTEARRAY, TAG_MEMORYVIEW])?;
                    let value = emit_bytes_method(
                        state,
                        scratch,
                        &instruction,
                        name,
                        receiver,
                        &bound,
                        keywords(kwnames).unwrap_or(&[]),
                    )?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Path) => {
                    let receiver = pop_value(state, scratch)?;
                    emit_receiver_tag_guard(state, scratch, &instruction, receiver, TAG_PATH)?;
                    let value = emit_path_method(
                        state,
                        scratch,
                        &instruction,
                        name,
                        receiver,
                        &bound,
                        keywords(kwnames).unwrap_or(&[]),
                    )?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Widget) => {
                    let receiver = pop_value(state, scratch)?;
                    let value = emit_widget_method(state, name, receiver, &bound, keywords(kwnames).unwrap_or(&[]))?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Var) => {
                    let receiver = pop_value(state, scratch)?;
                    let value = emit_var_method(state, name, receiver, &bound, keywords(kwnames).unwrap_or(&[]))?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Image) => {
                    let receiver = pop_value(state, scratch)?;
                    let value = emit_image_method(state, name, receiver, &bound)?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Generator) => {
                    let receiver = pop_value(state, scratch)?;
                    emit_receiver_tag_guard(state, scratch, &instruction, receiver, TAG_GENERATOR)?;
                    let value = emit_generator_method(
                        state,
                        scratch,
                        &instruction,
                        name,
                        receiver,
                        &bound,
                    )?;
                    push_value(state, scratch, value)?
                }
                None => {
                    // `C.m()`: the receiver is a class the call named, and the
                    // name is right here in the IR -- the lowerer turned the
                    // class callee into a `ClassRef` value for exactly this.
                    let named_class = (tags.tag(*obj) == ir::tags::Tag::Class)
                        .then(|| class_ref_name(func, *obj))
                        .flatten()
                        .map(|name| resolve_ir_name(state, &scratch.module, &name));
                    // A name a builtin claims too, on a receiver the lattice
                    // could not settle: the runtime tag decides, because
                    // nothing here can. `can_emit` has already refused the
                    // names no single builtin claims.
                    let ambiguous = named_class.is_none()
                        && known_tag_of(tags.tag(*obj)).is_none()
                        && ir::builtins::any_type_has_member(name);
                    match ambiguous
                        .then(|| dispatchable_builtin(state, name, bound.len()))
                        .flatten()
                    {
                        Some(kind) => emit_object_or_builtin_method(
                            state,
                            scratch,
                            &instruction,
                            name,
                            kind,
                            receiver,
                            &bound,
                            keywords(kwnames),
                        )?,
                        None => emit_method_call(
                            state,
                            scratch,
                            &instruction,
                            name,
                            &bound,
                            keywords(kwnames),
                            named_class.as_deref(),
                        )?,
                    }
                }
            }
            let result = pop_value(state, scratch)?;
            emit_propagation_check(state, scratch, &instruction)?;
            // A builtin method that builds a fresh value (`s.upper()`, `xs.split()`)
            // is this frame's allocation; the rest hand back a value, which
            // `track` ignores because their `dst` is not a temporary.
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        ir::Inst::Construct { dst, class, args, kwnames } => {
            let qualname = resolve_ir_name(state, &scratch.module, class);
            // `Color(1)` on an enum class is lookup by value, not construction
            // (DESIGN.md#enums Stage 2). One positional argument; anything else is a
            // refusal naming the shape.
            if state.is_enum(&qualname) {
                if !kwnames.is_empty() || args.len() != 1 {
                    return Err(format!(
                        "'{}' is an enum: lookup takes exactly one positional value",
                        class
                    ));
                }
                let arg = lookup(values, args[0], &func.name)?;
                let result = emit_enum_call_by_value(state, &qualname, arg)?;
                values.insert(*dst, result);
                return Ok(());
            }
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| lookup(values, *arg, &func.name).map(tagged))
                .collect::<Result<Vec<_>, _>>()?;
            let instruction = placeholder_instruction("CALL", 0);
            // Pushes the instance rather than returning it, so it comes back off
            // the scratch stack.
            emit_instantiate(
                state,
                scratch,
                &instruction,
                &qualname,
                &bound,
                keywords(kwnames),
            )?;
            let result = pop_value(state, scratch)?;
            // `__init__` can raise, and a callee that did has to redirect here
            // exactly as it would from the emitter.
            emit_propagation_check(state, scratch, &instruction)?;
            // After the propagation check, so an instance whose `__init__`
            // raised is not tracked: that frame leaves by the handler edge
            // rather than through `Return`, and its region is never exited.
            region.track_instance(state, scratch, *dst, result)?;
            values.insert(*dst, result);
        }
        ir::Inst::ClassRef { dst, name } => {
            // A class travelling as a value is its id under `TAG_CLASS` -- the
            // same pair the emitter pushes for `Held = Dog` and `return Cat`,
            // and what a `CallValue`'s runtime switch dispatches on.
            let qualname = resolve_ir_name(state, &scratch.module, name);
            let index = match ir::builtin_types::BuiltinType::from_ref(name) {
                Some(ty) => ty.index(),
                None => state.classes.get(&qualname)
                    .ok_or_else(|| format!("'{name}' is not a class this program defines"))?.index,
            };
            values.insert(
                *dst,
                RuntimeValue::new(
                    state.f64_type.const_float(index as f64),
                    tag_const(state, TAG_CLASS),
                ),
            );
        }
        ir::Inst::InitSubclass { class, args, kwnames } => {
            let qualname = resolve_ir_name(state, &scratch.module, class);
            let Some(info) = state.classes.get(&qualname).cloned() else {
                return Err(format!("'{class}' is not a class this program defines"));
            };
            let class_index = info.index;
            let instruction = placeholder_instruction("CALL", 0);
            if let Some(meta_name) = info.metaclass.clone() {
                if let Some(meta_info) = state.classes.get(&meta_name).cloned() {
                    let short = qualname.rsplit(&[':', '.'][..]).next().unwrap_or(&qualname);
                    let raw_name = state
                        .builder
                        .build_global_string_ptr(short, "meta_cls_name")
                        .map_err(builder_error)?
                        .as_pointer_value();
                    let name_id = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_str_new"),
                            &[raw_name.into(), state.i32_type.const_int(short.len() as u64, false).into()],
                            "meta_cls_name_str",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_str_new returned void".to_owned())?
                        .into_float_value();
                    let name_val = StackValueInfo {
                        runtime: RuntimeValue::new(name_id, tag_const(state, TAG_STRING)),
                        known_tag: Some(TAG_STRING),
                        known_string_id: None,
                        known_argparser_id: None,
                        known_global_name: None,
                    };
                    let bases_list = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_list_new_reserved"),
                            &[state.i32_type.const_int(info.bases.len() as u64, false).into()],
                            "meta_bases",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_list_new_reserved returned void".to_owned())?
                        .into_float_value();
                    for base in &info.bases {
                        if let Some(bi) = state.classes.get(base) {
                            state
                                .builder
                                .build_call(
                                    state.rt.get("pyib_list_append"),
                                    &[
                                        bases_list.into(),
                                        state.f64_type.const_float(bi.index as f64).into(),
                                        tag_const(state, TAG_CLASS).into(),
                                    ],
                                    "",
                                )
                                .map_err(builder_error)?;
                        }
                    }
                    let bases_val = StackValueInfo {
                        runtime: RuntimeValue::new(bases_list, tag_const(state, TAG_TUPLE)),
                        known_tag: Some(TAG_TUPLE),
                        known_string_id: None,
                        known_argparser_id: None,
                        known_global_name: None,
                    };
                    let cls_val = StackValueInfo {
                        runtime: RuntimeValue::new(
                            state.f64_type.const_float(class_index as f64),
                            tag_const(state, TAG_CLASS),
                        ),
                        known_tag: Some(TAG_CLASS),
                        known_string_id: None,
                        known_argparser_id: None,
                        known_global_name: None,
                    };
                    let meta_cls_val = StackValueInfo {
                        runtime: RuntimeValue::new(
                            state.f64_type.const_float(meta_info.index as f64),
                            tag_const(state, TAG_CLASS),
                        ),
                        known_tag: Some(TAG_CLASS),
                        known_string_id: None,
                        known_argparser_id: None,
                        known_global_name: None,
                    };
                    let ns_val = if let Some(prepare_target) = state.resolve_member(&meta_name, "__prepare__", false) {
                        let out = emit_method_implementation(
                            state,
                            scratch,
                            &instruction,
                            &prepare_target,
                            &[meta_cls_val, name_val, bases_val],
                            None,
                        )?;
                        emit_propagation_check(state, scratch, &instruction)?;
                        out
                    } else {
                        let dict = state
                            .builder
                            .build_call(state.rt.get("pyib_dict_new"), &[], "meta_ns")
                            .map_err(builder_error)?
                            .try_as_basic_value()
                            .basic()
                            .ok_or_else(|| "pyib_dict_new returned void".to_owned())?
                            .into_float_value();
                        RuntimeValue::new(dict, tag_const(state, TAG_DICT))
                    };
                    // Populate namespace with literal class constants (excluding internal markers).
                    for (k, v) in &info.class_consts {
                        if k.starts_with('$') || k == "__qualname__" {
                            continue;
                        }
                        let raw_k = state
                            .builder
                            .build_global_string_ptr(k, "meta_ns_k")
                            .map_err(builder_error)?
                            .as_pointer_value();
                        let kid = state
                            .builder
                            .build_call(
                                state.rt.get("pyib_str_new"),
                                &[raw_k.into(), state.i32_type.const_int(k.len() as u64, false).into()],
                                "meta_ns_k_str",
                            )
                            .map_err(builder_error)?
                            .try_as_basic_value()
                            .basic()
                            .ok_or_else(|| "pyib_str_new returned void".to_owned())?
                            .into_float_value();
                        let entry = if let Some(b) = v.as_bool() {
                            Some((state.f64_type.const_float(if b { 1.0 } else { 0.0 }), TAG_BOOL))
                        } else if let Some(i) = v.as_i64() {
                            Some((state.f64_type.const_float(i as f64), TAG_INT))
                        } else if let Some(f) = v.as_f64() {
                            Some((state.f64_type.const_float(f), TAG_FLOAT))
                        } else if let Some(s) = v.as_str() {
                            let raw_s = state
                                .builder
                                .build_global_string_ptr(s, "meta_ns_v")
                                .map_err(builder_error)?
                                .as_pointer_value();
                            let sid = state
                                .builder
                                .build_call(
                                    state.rt.get("pyib_str_new"),
                                    &[raw_s.into(), state.i32_type.const_int(s.len() as u64, false).into()],
                                    "meta_ns_v_str",
                                )
                                .map_err(builder_error)?
                                .try_as_basic_value()
                                .basic()
                                .ok_or_else(|| "pyib_str_new returned void".to_owned())?
                                .into_float_value();
                            Some((sid, TAG_STRING))
                        } else {
                            None
                        };
                        if let Some((ev, et)) = entry {
                            state
                                .builder
                                .build_call(
                                    state.rt.get("pyib_dict_store"),
                                    &[
                                        ns_val.payload().into(),
                                        kid.into(),
                                        tag_const(state, TAG_STRING).into(),
                                        ev.into(),
                                        tag_const(state, et).into(),
                                    ],
                                    "",
                                )
                                .map_err(builder_error)?;
                        }
                    }
                    if let Some(new_target) = state.resolve_member(&meta_name, "__new__", false) {
                        let ns_info = StackValueInfo {
                            runtime: ns_val,
                            known_tag: Some(TAG_DICT),
                            known_string_id: None,
                            known_argparser_id: None,
                            known_global_name: None,
                        };
                        emit_method_implementation(
                            state,
                            scratch,
                            &instruction,
                            &new_target,
                            &[cls_val, name_val, bases_val, ns_info],
                            None,
                        )?;
                        emit_propagation_check(state, scratch, &instruction)?;
                    }
                    state
                        .builder
                        .build_call(
                            state.rt.get("pyib_class_dict_merge"),
                            &[
                                state.i32_type.const_int(class_index, false).into(),
                                ns_val.payload().into(),
                            ],
                            "",
                        )
                        .map_err(builder_error)?;
                }
            }
            emit_descriptor_set_name(state, scratch, &qualname, class_index)?;
            if let Some(target) = state.init_subclass_target(&qualname) {
                let cls = StackValueInfo {
                    runtime: RuntimeValue::new(
                        state.f64_type.const_float(class_index as f64),
                        tag_const(state, TAG_CLASS),
                    ),
                    known_tag: Some(TAG_CLASS),
                    known_string_id: None,
                    known_argparser_id: None,
                    known_global_name: None,
                };
                let mut bound = Vec::with_capacity(args.len() + 1);
                bound.push(cls);
                for arg in args {
                    bound.push(tagged_by(lookup(values, *arg, &func.name)?, tags, *arg));
                }
                emit_method_implementation(
                    state,
                    scratch,
                    &instruction,
                    &target,
                    &bound,
                    keywords(kwnames),
                )?;
                emit_propagation_check(state, scratch, &instruction)?;
            } else if !kwnames.is_empty() {
                let simple = qualname.rsplit(':').next().unwrap_or(&qualname);
                let msg = format!("{simple}.__init_subclass__() takes no keyword arguments");
                if state.uses_exceptions {
                    let code = state.exc_classes.builtin_code("TypeError").ok_or("missing TypeError")?;
                    emit_raise_builtin(state, scratch, &instruction, code, &msg)?;
                } else {
                    emit_trap(state, &format!("pyib: {msg}"))?;
                }
            }
        }
        // A function travelling as a value -- `f = work`, `return work` -- is its
        // compile-time index under `TAG_FUNCTION`, the same shape `ClassRef` uses.
        ir::Inst::FunctionRef { dst, func: qualname } => {
            let index = *state
                .function_indices
                .get(qualname)
                .ok_or_else(|| format!("'{qualname}' has no function index"))?;
            values.insert(
                *dst,
                RuntimeValue::new(
                    state.f64_type.const_float(index as f64),
                    tag_const(state, TAG_FUNCTION),
                ),
            );
        }
        ir::Inst::CallStatic { dst, func: callee, args, kwnames } => {
            let qualname = resolve_ir_name(state, &scratch.module, callee);
            if !state.functions.contains_key(&qualname) {
                return Err(format!("IR call target '{callee}' is not a compiled unit"));
            }
            // The native-integer variant, when there is one and this call site
            // can prove its arguments are integers. Everything inside the
            // variant then stays in `i64` -- including its recursive calls,
            // which is where the win is: converting per operation would cost
            // more than the double arithmetic it replaced.
            if let Some(result) = emit_int_variant_call(
                state,
                scratch,
                &qualname,
                args,
                kwnames,
                values,
                tags,
                &func.name,
            )? {
                values.insert(*dst, result);
                return Ok(());
            }
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| lookup(values, *arg, &func.name).map(tagged))
                .collect::<Result<Vec<_>, _>>()?;
            let instruction = placeholder_instruction("CALL", 0);
            let result = emit_direct_call(
                state,
                scratch,
                &instruction,
                &qualname,
                &bound,
                keywords(kwnames),
            )?;
            // A callee that raised has to redirect here exactly as it would
            // from the emitter, or an exception would be swallowed.
            emit_propagation_check(state, scratch, &instruction)?;
            values.insert(*dst, result);
        }
        // `super().name(...)`: the base's implementation, called directly with
        // this method's own receiver.
        //
        // Resolved here rather than at lowering because the MRO lives with the
        // class table. The walk starts at the *bases* rather than at the class,
        // which is the whole difference between this and an ordinary method
        // call -- starting at the class would find this very method and recurse
        // until the stack ran out.
        // `C.name(obj, ...)`: the implementation `C` has or inherits, called
        // directly with `obj` as its `self` -- the walk starts at `C` itself,
        // where `super()`'s starts at the bases.
        ir::Inst::CallSuper { dst, obj, name, args, kwnames, class: Some(class) } => {
            let qualname = resolve_ir_name(state, &scratch.module, class);
            if name == "register" && args.is_empty() && kwnames.is_empty() {
                if let Some(info) = state.classes.get(&qualname) {
                    let sub = lookup(values, *obj, &func.name)?;
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_abc_register"),
                            &[
                                state.f64_type.const_float(info.index as f64).into(),
                                tag_const(state, TAG_CLASS).into(),
                                sub.payload().into(),
                                sub.tag().into(),
                            ],
                            "abc_register_static",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_abc_register returned void".to_owned())?
                        .into_float_value();
                    values.insert(*dst, RuntimeValue::new(out, sub.tag()));
                    return Ok(());
                }
            }
            let target = state
                .resolve_member(&qualname, name, false)
                .ok_or_else(|| format!("'{class}.{name}(...)': '{class}' has no method '{name}'"))?;
            let mut bound: Vec<StackValueInfo<'ctx>> = vec![tagged(lookup(values, *obj, &func.name)?)];
            for arg in args {
                bound.push(tagged(lookup(values, *arg, &func.name)?));
            }
            let instruction = placeholder_instruction("CALL", 0);
            let result = emit_method_implementation(state, scratch, &instruction, &target, &bound, keywords(kwnames))?;
            emit_propagation_check(state, scratch, &instruction)?;
            values.insert(*dst, result);
        }
        ir::Inst::CallSuper { dst, obj, name, args, kwnames, .. }
            if raw_super_setattr(state, func, name, args.len(), kwnames.len()) =>
        {
            let receiver = lookup(values, *obj, &func.name)?;
            let key = lookup(values, args[0], &func.name)?;
            let value = lookup(values, args[1], &func.name)?;
            let literal = const_str_of(func, args[0]);
            emit_attribute_store_protocol(state, scratch, tags.tag(*obj), receiver, literal.as_deref(), key, value, false)?;
            values.insert(*dst, none_value(state));
        }
        ir::Inst::CallSuper { dst, obj, name, args, kwnames, class: None } => {
            let Some(class) = func.name.rsplit_once('.').map(|(class, _)| class.to_owned()) else {
                return Err(format!("{}: super() outside a method", func.name));
            };
            let Some(info) = state.classes.get(&class) else {
                return Err(format!("super() in '{class}', which is not a class here"));
            };
            let targets = state.super_targets(&class, name);
            if info.bases.is_empty() && targets.is_empty() && name != "__init_subclass__" && name != "__new__" {
                return Err(format!("super() in '{class}', which has no base class"));
            }
            if state.runtime_method_names.contains(name) {
                let receiver = lookup(values, *obj, &func.name)?;
                let bound: Vec<_> = args.iter().map(|arg| lookup(values, *arg, &func.name).map(tagged))
                    .collect::<Result<_, _>>()?;
                let result = emit_runtime_method_call(state, scratch, &placeholder_instruction("CALL", 0), name,
                    receiver, &bound, keywords(kwnames), None, Some(&class))?;
                emit_propagation_check(state, scratch, &placeholder_instruction("CALL", 0))?;
                values.insert(*dst, result);
                return Ok(());
            }
            let resolved = if targets.is_empty() {
                None
            } else {
                Some(targets[0].1.clone())
            };
            if resolved.is_none() && name == "__new__" {
                let Some(cls_arg) = args.first() else {
                    return Err(format!("super().__new__() in '{class}' requires a class argument"));
                };
                let cls = lookup(values, *cls_arg, &func.name)?;
                let is_metaclass = args.len() == 4
                    || info.bases.iter().any(|b| b == "type" || b.ends_with(":type"));
                let result = if is_metaclass {
                    cls
                } else {
                    emit_allocate_for_class_value(state, cls)?
                };
                values.insert(*dst, result);
                return Ok(());
            }
            if resolved.is_none() && name == "__init_subclass__" {
                if !kwnames.is_empty() {
                    let simple = class.rsplit(':').next().unwrap_or(&class);
                    let msg = format!("{simple}.__init_subclass__() takes no keyword arguments");
                    let instruction = placeholder_instruction("CALL", 0);
                    if state.uses_exceptions {
                        let code = state.exc_classes.builtin_code("TypeError").ok_or("missing TypeError")?;
                        emit_raise_builtin(state, scratch, &instruction, code, &msg)?;
                    } else {
                        emit_trap(state, &format!("pyib: {msg}"))?;
                    }
                }
                values.insert(*dst, none_value(state));
                return Ok(());
            }
            // `super().name(...)` reaching `list` or `dict` itself.
            if resolved.is_none() && name != "__init__" {
                if let Some(kind) = builtin_base_super(info, name) {
                    let receiver = lookup(values, *obj, &func.name)?;
                    let bound: Vec<_> = args.iter().map(|arg| lookup(values, *arg, &func.name).map(tagged))
                        .collect::<Result<_, _>>()?;
                    if !kwnames.is_empty() {
                        return Err(format!("super().{name}() in '{class}' with keywords is not supported"));
                    }
                    let expect = |count: usize| -> Result<(), String> {
                        if bound.len() == count { Ok(()) } else {
                            Err(format!("super().{name}() in '{class}' expects {count} argument(s)"))
                        }
                    };
                    let instruction = placeholder_instruction("CALL", 0);
                    let result = match name.as_str() {
                        "__getitem__" => {
                            expect(1)?;
                            emit_protocol_getitem(state, scratch, receiver, bound[0].runtime)?
                        }
                        "__setitem__" => {
                            expect(2)?;
                            emit_protocol_setitem(state, scratch, receiver, bound[0].runtime, bound[1].runtime)?;
                            none_value(state)
                        }
                        "__contains__" => {
                            expect(1)?;
                            let found = emit_protocol_contains(state, scratch, receiver, bound[0].runtime)?;
                            let bit = state.builder.build_unsigned_int_to_float(found, state.f64_type, "super_contains")
                                .map_err(builder_error)?;
                            RuntimeValue::new(bit, tag_const(state, TAG_BOOL))
                        }
                        "__len__" => {
                            expect(0)?;
                            let length = emit_protocol_call(state, scratch, "pyib_value_len", receiver)?;
                            RuntimeValue::new(length, tag_const(state, TAG_INT))
                        }
                        _ => {
                            let (helper, tag) = if kind == ir::tags::Tag::List {
                                ("pyib_list_base_for", TAG_LIST)
                            } else {
                                ("pyib_dict_base_for", TAG_DICT)
                            };
                            let text = state.builder.build_global_string_ptr(name, "super_method_name").map_err(builder_error)?;
                            let name_value = state.builder.build_call(state.rt.get("pyib_str_new"), &[
                                text.as_pointer_value().into(), state.i32_type.const_int(name.len() as u64, false).into(),
                            ], "super_method_name_value").map_err(builder_error)?.try_as_basic_value().basic()
                                .ok_or("pyib_str_new returned void")?.into_float_value();
                            let base = emit_attribute_call(state, scratch, helper, &[
                                receiver.payload().into(), receiver.tag().into(), name_value.into(),
                            ])?;
                            let base = RuntimeValue::new(base, tag_const(state, tag));
                            if matches!(name.as_str(), "__repr__" | "__str__") {
                                expect(0)?;
                                let text = state.builder.build_call(state.rt.get("pyib_repr_of"), &[
                                    base.payload().into(), base.tag().into(),
                                ], "super_repr").map_err(builder_error)?.try_as_basic_value().basic()
                                    .ok_or("pyib_repr_of returned void")?.into_float_value();
                                RuntimeValue::new(text, tag_const(state, TAG_STRING))
                            } else {
                                push_value_info(state, scratch, StackValueInfo {
                                    runtime: base,
                                    known_tag: Some(tag),
                                    known_string_id: None,
                                    known_argparser_id: None,
                                    known_global_name: None,
                                })?;
                                if kind == ir::tags::Tag::List {
                                    emit_list_method(state, scratch, &instruction, name, bound)?;
                                } else {
                                    emit_dict_method(state, scratch, &instruction, name, bound)?;
                                }
                                pop_value(state, scratch)?
                            }
                        }
                    };
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // `super().__init__(iterable)` reaching `list` itself.
            if resolved.is_none() && info.list_base && name == "__init__" {
                let receiver = lookup(values, *obj, &func.name)?;
                if args.len() > 1 || !kwnames.is_empty() {
                    return Err(format!("list.__init__ in '{class}' takes at most one positional argument"));
                }
                let source = match args.first() {
                    Some(arg) => lookup(values, *arg, &func.name)?,
                    None => none_value(state),
                };
                emit_attribute_call(state, scratch, "pyib_list_base_update", &[
                    receiver.payload().into(), source.payload().into(), source.tag().into(),
                ])?;
                values.insert(*dst, none_value(state));
                return Ok(());
            }
            // `super().__init__(source, **kw)` reaching `dict` itself: the
            // instance's base dict takes `source` and the keywords.
            if resolved.is_none() && info.dict_base && name == "__init__" {
                let receiver = lookup(values, *obj, &func.name)?;
                let bound: Vec<RuntimeValue<'ctx>> = args.iter().map(|arg| lookup(values, *arg, &func.name))
                    .collect::<Result<_, _>>()?;
                let positional = bound.len() - kwnames.len();
                if positional > 1 || kwnames.iter().any(|k| k == "*" || k == "**") {
                    return Err(format!("dict.__init__ in '{class}' with these arguments is not supported"));
                }
                let none = none_value(state);
                let source = if positional == 1 { bound[0] } else { none };
                let keywords = if kwnames.is_empty() {
                    none
                } else {
                    let dict = state.builder.build_call(state.rt.get("pyib_dict_new"), &[], "init_keywords")
                        .map_err(builder_error)?.try_as_basic_value().basic()
                        .ok_or("pyib_dict_new returned void")?.into_float_value();
                    for (keyword, value) in kwnames.iter().zip(&bound[positional..]) {
                        let key = runtime_string_value(state, string_id(state, keyword)?)?;
                        state.builder.build_call(state.rt.get("pyib_dict_store"), &[
                            dict.into(), key.payload().into(), key.tag().into(), value.payload().into(), value.tag().into(),
                        ], "").map_err(builder_error)?;
                    }
                    RuntimeValue::new(dict, tag_const(state, TAG_DICT))
                };
                emit_attribute_call(state, scratch, "pyib_dict_base_update", &[
                    receiver.payload().into(), source.payload().into(), source.tag().into(),
                    keywords.payload().into(), keywords.tag().into(),
                ])?;
                values.insert(*dst, none_value(state));
                return Ok(());
            }
            if targets.is_empty() {
                return Err(format!(
                    "super().{name}() in '{class}': no base of it defines '{name}'"
                ));
            }
            for (_, qualname) in &targets {
                if !state.functions.contains_key(qualname) {
                    return Err(format!("super().{name}() resolves to '{qualname}', which is not compiled"));
                }
            }
            // The receiver first, exactly as an ordinary method call binds it:
            // the next class in the receiver's C3 MRO takes the same `self`.
            // (`__new__` is an implicit `@staticmethod`, so its caller already
            // passes `cls` explicitly as `args[0]`.)
            let receiver = lookup(values, *obj, &func.name)?;
            let mut bound: Vec<StackValueInfo<'ctx>> = if name == "__new__" {
                Vec::with_capacity(args.len())
            } else {
                vec![tagged(receiver)]
            };
            for arg in args {
                bound.push(tagged(lookup(values, *arg, &func.name)?));
            }
            let instruction = placeholder_instruction("CALL", 0);
            let mut unique: Vec<String> = Vec::new();
            for (_, qualname) in &targets {
                if !unique.contains(qualname) {
                    unique.push(qualname.clone());
                }
            }
            if unique.len() == 1 {
                let result = emit_method_implementation(
                    state,
                    scratch,
                    &instruction,
                    &unique[0],
                    &bound,
                    keywords(kwnames),
                )?;
                emit_propagation_check(state, scratch, &instruction)?;
                values.insert(*dst, result);
            } else {
                // Cooperative multiple inheritance / mixins: dispatch on the
                // runtime receiver's class id to the next class in its C3 MRO.
                let function = state
                    .builder
                    .get_insert_block()
                    .and_then(|b| b.get_parent())
                    .ok_or("super() outside a function")?;
                let payload_slot = entry_alloca(state, state.f64_type, "super_payload")?;
                let tag_slot = entry_alloca(state, state.i32_type, "super_tag")?;
                let done_bb = state.context.append_basic_block(function, "super_done");
                let miss_bb = state.context.append_basic_block(function, "super_miss");
                let class_id = emit_object_or_class_id(state, scratch, receiver)?;
                let target_blocks: Vec<_> = unique
                    .iter()
                    .map(|_| state.context.append_basic_block(function, "super_target"))
                    .collect();
                let cases: Vec<_> = targets
                    .iter()
                    .map(|(cid, qualname)| {
                        let slot = unique.iter().position(|u| u == qualname).unwrap();
                        (state.i32_type.const_int(*cid, false), target_blocks[slot])
                    })
                    .collect();
                state
                    .builder
                    .build_switch(class_id, miss_bb, &cases)
                    .map_err(builder_error)?;
                for (qualname, block) in unique.iter().zip(target_blocks) {
                    state.builder.position_at_end(block);
                    let result = emit_method_implementation(
                        state,
                        scratch,
                        &instruction,
                        qualname,
                        &bound,
                        keywords(kwnames),
                    )?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    state.builder.build_store(payload_slot, result.payload()).map_err(builder_error)?;
                    state.builder.build_store(tag_slot, result.tag()).map_err(builder_error)?;
                    state.builder.build_unconditional_branch(done_bb).map_err(builder_error)?;
                }
                state.builder.position_at_end(miss_bb);
                let msg = format!("'super' object has no attribute '{name}'");
                if state.uses_exceptions {
                    let code = state.exc_classes.builtin_code("AttributeError").ok_or("missing AttributeError")?;
                    emit_raise_builtin(state, scratch, &instruction, code, &msg)?;
                } else {
                    emit_trap(state, &format!("pyib: {msg}"))?;
                }
                if !block_has_terminator(state) {
                    state.builder.build_unreachable().map_err(builder_error)?;
                }
                state.builder.position_at_end(done_bb);
                let payload = state
                    .builder
                    .build_load(state.f64_type, payload_slot, "super_result")
                    .map_err(builder_error)?
                    .into_float_value();
                let tag = state
                    .builder
                    .build_load(state.i32_type, tag_slot, "super_result_tag")
                    .map_err(builder_error)?
                    .into_int_value();
                values.insert(*dst, RuntimeValue::new(payload, tag));
            }
        }
        ir::Inst::CallValue { dst, callee, args, kwnames } => {
            let callee_info = tagged_by(lookup(values, *callee, &func.name)?, tags, *callee);
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| lookup(values, *arg, &func.name).map(|v| tagged_by(v, tags, *arg)))
                .collect::<Result<Vec<_>, _>>()?;
            let instruction = placeholder_instruction("CALL", 0);
            // A call through a value dispatches exactly as the emitter's
            // `emit_value_call` does: a `TAG_CLASS` payload constructs an
            // instance of whichever class it names (a runtime switch over this
            // program's classes, with a trap for whatever is not one), and a
            // `TAG_EXC_CLASS` payload builds an exception. `can_emit` has
            // already refused anything the lattice proved was neither.
            match tags.tag(*callee) {
                ir::tags::Tag::NumpyDtype => {
                    let result = emit_numpy_scalar_call(state, &instruction, callee_info.runtime, &bound, kwnames)?;
                    values.insert(*dst, result);
                }
                ir::tags::Tag::ExcClass => {
                    let code = exception_code_value(
                        state,
                        callee_info.runtime.payload(),
                        "exc_class_code",
                    )?;
                    let instance = emit_construct_exception_kw(state, scratch, code, &bound, keywords(kwnames))?;
                    values.insert(*dst, instance);
                }
                ir::tags::Tag::BuiltinType => {
                    emit_instantiate_dynamic(state, scratch, &instruction, callee_info, &bound, keywords(kwnames))?;
                    let result = pop_value(state, scratch)?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    values.insert(*dst, result);
                }
                ir::tags::Tag::Class => {
                    emit_instantiate_dynamic(
                        state,
                        scratch,
                        &instruction,
                        callee_info,
                        &bound,
                        keywords(kwnames),
                    )?;
                    let result = pop_value(state, scratch)?;
                    // `__init__` can raise, and a callee that did has to redirect
                    // here exactly as it would from the emitter.
                    emit_propagation_check(state, scratch, &instruction)?;
                    // After the propagation check, so an instance whose
                    // `__init__` raised is not tracked.
                    region.track_instance(state, scratch, *dst, result)?;
                    values.insert(*dst, result);
                }
                // A function held as a value: run whichever function the payload
                // names, by a runtime switch. The result is a call result like
                // any other, so the propagation check follows.
                ir::tags::Tag::Function => {
                    let result = emit_function_call_with_targets(
                        state, scratch, &instruction, callee_info, &bound,
                        keywords(kwnames), tags.callees_of(*callee),
                    )?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    values.insert(*dst, result);
                }
                // A closure is that same dispatch with two things around it:
                // the cells go into the global the callee reads, and the index
                // the switch needs is the closure's first element rather than
                // its payload. So the payload is replaced by the index and the
                // *same* emitter runs -- the alternative being a second switch
                // over the same functions, which is the copy that drifts.
                ir::tags::Tag::Closure => {
                    state
                        .builder
                        .build_store(emit_exec_field_ptr(state, ExecField::CurrentClosure)?, callee_info.runtime.payload())
                        .map_err(builder_error)?;
                    let index = emit_list_load_index(
                        state,
                        scratch,
                        callee_info.runtime,
                        state.i32_type.const_zero(),
                    )?;
                    let as_function = StackValueInfo {
                        runtime: RuntimeValue::new(index.payload(), tag_const(state, TAG_FUNCTION)),
                        known_tag: Some(TAG_FUNCTION),
                        ..callee_info
                    };
                    let result = emit_dynamic_function_call(
                        state,
                        scratch,
                        &instruction,
                        as_function,
                        &bound,
                        keywords(kwnames),
                    )?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    values.insert(*dst, result);
                }
                // No tag at all, from either end of the lattice: `Top`
                // because two paths disagreed, `Bottom` because nothing ever
                // widened it -- which is what a value read out of a cell looks
                // like, and so what every decorator looks like. Both dispatch
                // on the tag the value carries at runtime.
                //
                // Deliberately not tracked as a region temporary the way the
                // `Class` arm's instance is: `allocates` in the escape analysis
                // answers `None` for a call through an unknown callee, so this
                // `dst` is never among the temporaries, and claiming otherwise
                // would hand a region a value some other frame owns.
                // An instance whose class defines `__call__`: `spl(t)` is
                // `spl.__call__(t)`, dispatched over the object's class the way
                // every other method call on an unnamed class is.
                ir::tags::Tag::Object => {
                    push_value(state, scratch, callee_info.runtime)?;
                    emit_method_call(
                        state,
                        scratch,
                        &instruction,
                        "__call__",
                        &bound,
                        keywords(kwnames),
                        None,
                    )?;
                    let result = pop_value(state, scratch)?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    values.insert(*dst, result);
                }
                ir::tags::Tag::Top | ir::tags::Tag::Bottom => {
                    let result = emit_call_unknown(
                        state,
                        scratch,
                        &instruction,
                        callee_info,
                        &bound,
                        keywords(kwnames),
                    )?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    values.insert(*dst, result);
                }
                other => return Err(format!("calling a value inferred as {other:?}")),
            }
        }
        // Building one runs none of the body, so there is no propagation check
        // after it: nothing can have raised yet.
        ir::Inst::MakeGenerator { dst, func: callee, args, kwnames } => {
            let qualname = resolve_ir_name(state, &scratch.module, callee);
            let supplied: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| lookup(values, *arg, &func.name).map(|v| tagged_by(v, tags, *arg)))
                .collect::<Result<Vec<_>, _>>()?;
            // Through `bind_call_arguments`, exactly as an ordinary call is:
            // the frame's parameter slots are where `LOAD_FAST` will look, so a
            // parameter left to its default has to be filled in here or the
            // body reads whatever `malloc` returned.
            let instruction = placeholder_instruction("CALL", 0);
            let bound = bind_call_arguments(
                state,
                scratch,
                &instruction,
                &qualname,
                &supplied,
                keywords(kwnames),
            )?;
            let generator = emit_make_generator(state, scratch, &qualname, &bound)?;
            values.insert(*dst, generator);
        }
        ir::Inst::CallBuiltin {
            dst,
            builtin,
            args,
            key: sorted_key,
            reverse: sorted_reverse,
            sep: print_sep,
            end: print_end,
        } => {
            // `abs(z)` on parts the emitter is carrying, answered before the
            // arguments are bound: binding reads `values`, and an unboxed
            // complex is two registers rather than an entry there. Still
            // `hypot`, which is what CPython's `_Py_c_abs` calls.
            if matches!(builtin, ir::Builtin::Abs) && args.len() == 1 {
                if let Some((re, im)) = complex_parts.get(&args[0]).copied() {
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_complex_abs_parts"),
                            &[re.into(), im.into()],
                            "complex_abs_parts",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_complex_abs_parts returned void".to_owned())?
                        .into_float_value();
                    values.insert(*dst, RuntimeValue::new(out, tag_const(state, TAG_FLOAT)));
                    return Ok(());
                }
            }
            // Tagged, like the method and stdlib arms: `len(x)` has to tell an
            // instance from a sequence, because an instance means `__len__`.
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| {
                    lookup(values, *arg, &func.name).map(|value| tagged_by(value, tags, *arg))
                })
                .collect::<Result<Vec<_>, _>>()?;
            if matches!(builtin, ir::Builtin::Round | ir::Builtin::Chr | ir::Builtin::Complex) {
                for value in &bound { refuse_bigint(state, value.runtime, "numeric builtin conversion")?; }
            }
            // A set argument to anything that walks a sequence becomes a list
            // of its members here, once, so every one of those emitters keeps
            // reading the list tables it already reads. The alternative is a
            // set arm in each of `sorted`, `any`, `all`, `sum`, `min`, `max`,
            // `enumerate`, `zip`, `map`, `list`, `tuple` and `reversed`.
            //
            // A generator argument is drained the same way, for the same
            // reason: its id read as a list id was the crash, and draining is
            // what `sum(x * x for x in xs)` -- the shape genexps exist for --
            // always needed.
            //
            // An argument whose tag never settled is dispatched at runtime:
            // `pyib_iterable_to_list` materialises whatever the value turns
            // out to be -- a list passed through a parameter, most often --
            // into the fresh list these emitters read. A generator reaching it
            // traps: draining one needs emitted code.
            // A multi-argument `max(a, b, ...)` compares scalars; it walks nothing,
            // so its arguments are exempt from every conversion below --
            // dispatching them to the materialiser trapped on plain ints.
            let walks = walks_a_sequence(builtin)
                && !(matches!(builtin, ir::Builtin::Min | ir::Builtin::Max)
                    && bound.len() >= 2);
            // A value that already is a list is walked where it lies. Every
            // builtin below only *reads* what it walks -- `sorted` and
            // `list`/`tuple`/`reversed` copy on their own, the rest never write
            // to the source at all -- so materialising a list into a fresh list
            // duplicates it for nothing. That copy is the whole cost of
            // `for i, x in enumerate(xs)` on an unsettled `xs`: one duplicate of
            // the list per call, and `spectral_norm` makes the call 20,800
            // times.
            //
            // `map` and a keyed `sorted` are the exceptions and keep the copy:
            // both run *user code* per element while the walk is live, and a
            // callback that appends to the source would move the block being
            // walked. Everything else finishes its walk inside one runtime call,
            // or inside a loop that re-reads the source's columns every
            // iteration.
            // The protocol's materialisers: a TypeError for what is not
            // iterable rather than a stop, and a copy where user code runs
            // during the walk.
            let materialiser = match builtin {
                ir::Builtin::Map => "pyib_value_iter_copy",
                ir::Builtin::Sorted | ir::Builtin::Min | ir::Builtin::Max
                    if sorted_key.is_some() => "pyib_value_iter_copy",
                _ => "pyib_value_iter_list",
            };
            // Which arguments are walked: `map`'s after the function, every
            // one of `zip`'s, and otherwise only the first -- `sum`'s start
            // and `enumerate`'s are numbers, not iterables.
            let walked_position = |position: usize| match builtin {
                ir::Builtin::Map => position >= 1,
                ir::Builtin::Zip => true,
                _ => position == 0,
            };
            let bound = match walks {
                false => bound,
                true => {
                    let mut result = Vec::with_capacity(bound.len());
                    let mut zip_limit: Option<IntValue<'ctx>> = None;
                    for (position, (arg_id, arg)) in args.iter().zip(bound.into_iter()).enumerate() {
                        if !walked_position(position) {
                            result.push(arg);
                            continue;
                        }
                        let limit = if matches!(builtin, ir::Builtin::Zip) { zip_limit } else { None };
                        let unsettled = matches!(
                            tags.tag(*arg_id),
                            ir::tags::Tag::Top | ir::tags::Tag::Bottom
                        );
                        let converted = match (arg.known_tag, unsettled) {
                            (Some(TAG_SET), _) => {
                                let list = emit_set_to_list(state, arg.runtime)?;
                                StackValueInfo {
                                    runtime: list,
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                }
                            }
                            (Some(TAG_STRING), _) => {
                                let list = state
                                    .builder
                                    .build_call(
                                        state.rt.get("pyib_iterable_to_list"),
                                        &[
                                            arg.runtime.payload().into(),
                                            arg.runtime.tag().into(),
                                        ],
                                        "string_to_list",
                                    )
                                    .map_err(builder_error)?
                                    .try_as_basic_value()
                                    .basic()
                                    .ok_or_else(|| {
                                        "pyib_iterable_to_list returned void".to_owned()
                                    })?
                                    .into_float_value();
                                StackValueInfo {
                                    runtime: RuntimeValue::new(
                                        list,
                                        tag_const(state, TAG_LIST),
                                    ),
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                }
                            }
                            (Some(TAG_GENERATOR), _) => {
                                let list = emit_drain_generator_limit(state, scratch, arg.runtime, limit)?;
                                StackValueInfo {
                                    runtime: list,
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                }
                            }
                            (Some(TAG_NONE | TAG_INT | TAG_FLOAT | TAG_BOOL | TAG_OBJECT | TAG_BIGINT | TAG_ARRAY | TAG_BYTES | TAG_BYTEARRAY | TAG_MEMORYVIEW), _) => {
                                let list = emit_protocol_call(state, scratch, "pyib_value_iter_list", arg.runtime)?;
                                StackValueInfo {
                                    runtime: RuntimeValue::new(list, tag_const(state, TAG_LIST)),
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                }
                            }
                            (Some(TAG_RANGE | TAG_DICT), _) | (_, true) => {
                                let list = emit_dynamic_iterable(state, scratch, arg.runtime, materialiser, None, limit)?;
                                StackValueInfo {
                                    runtime: RuntimeValue::new(
                                        list,
                                        tag_const(state, TAG_LIST),
                                    ),
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                }
                            }
                            (Some(TAG_CLASS), _)
                                if enum_receiver_class(state, func, *arg_id).is_some() =>
                            {
                                let cls = enum_receiver_class(state, func, *arg_id)
                                    .ok_or_else(|| "enum class vanished".to_owned())?;
                                let list = emit_enum_members_list(state, &cls)?;
                                StackValueInfo {
                                    runtime: list,
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                }
                            }
                            (Some(TAG_ENUM), _) => {
                                let list = state
                                    .builder
                                    .build_call(
                                        state.rt.get("pyib_enum_members_of"),
                                        &[arg.runtime.payload().into()],
                                        "enum_members_of_walk",
                                    )
                                    .map_err(builder_error)?
                                    .try_as_basic_value()
                                    .basic()
                                    .ok_or_else(|| {
                                        "pyib_enum_members_of returned void".to_owned()
                                    })?
                                    .into_float_value();
                                StackValueInfo {
                                    runtime: RuntimeValue::new(
                                        list,
                                        tag_const(state, TAG_LIST),
                                    ),
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                }
                            }
                            (Some(TAG_LIST | TAG_TUPLE), false) => arg,
                            (_, false) => {
                                let list = emit_protocol_call(state, scratch, materialiser, arg.runtime)?;
                                StackValueInfo {
                                    runtime: RuntimeValue::new(list, tag_const(state, TAG_LIST)),
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                }
                            }
                        };
                        if matches!(builtin, ir::Builtin::Zip) {
                            let cur_len = emit_list_length(state, scratch, converted.runtime)?;
                            zip_limit = Some(match zip_limit {
                                None => cur_len,
                                Some(prev) => {
                                    let lt = state.builder.build_int_compare(
                                        inkwell::IntPredicate::SLT, cur_len, prev, "zip_len_lt",
                                    ).map_err(builder_error)?;
                                    state.builder.build_select(lt, cur_len, prev, "zip_len_min")
                                        .map_err(builder_error)?.into_int_value()
                                }
                            });
                        }
                        result.push(converted);
                    }
                    result
                }
            };
            // Each of these reaches the same helper the emitter's `CallTarget`
            // arm does, so the two paths cannot disagree about a corner. Arity
            // was settled by `can_emit`.
            let result = match builtin {
                ir::Builtin::Print => {
                    // `sep=None` and `end=None` are how Python spells "the
                    // default", so a value the lattice settled as `None` is the
                    // same as the keyword not being there at all. One the
                    // lattice could not settle is printed as it comes, which is
                    // right for every string and is what `print(x, sep=delim)`
                    // means.
                    let keyword = |value: &Option<ir::ValueId>| -> Result<_, String> {
                        match value {
                            Some(value) if tags.tag(*value) != ir::tags::Tag::None => {
                                Ok(Some(lookup(values, *value, &func.name)?))
                            }
                            _ => Ok(None),
                        }
                    };
                    let sep = keyword(print_sep)?;
                    let end = keyword(print_end)?;
                    emit_print_call(state, &bound, sep, end)?;
                    // `print` evaluates to None.
                    none_value(state)
                }
                // `len(Color)` is the canonical member count (DESIGN.md#enums Stage 2):
                // aliases never count, which is the property that separates
                // this from one table holding every name.
                ir::Builtin::Len
                    if args.first().is_some_and(|arg| {
                        enum_receiver_class(state, func, *arg).is_some()
                    }) =>
                {
                    let arg = args[0];
                    let cls = enum_receiver_class(state, func, arg)
                        .ok_or_else(|| "enum len class vanished".to_owned())?;
                    let count = state
                        .classes
                        .get(&cls)
                        .ok_or_else(|| format!("enum class '{cls}' vanished"))?
                        .enum_members
                        .len();
                    RuntimeValue::new(
                        state.f64_type.const_float(count as f64),
                        tag_const(state, TAG_INT),
                    )
                }
                // `len(rw)` on a member or composite: one per set bit. The
                // runtime expands it to a list of singles first.
                ir::Builtin::Len if bound[0].known_tag == Some(TAG_ENUM) => {
                    let list = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_enum_members_of"),
                            &[bound[0].runtime.payload().into()],
                            "enum_members_of_len",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_enum_members_of returned void".to_owned())?
                        .into_float_value();
                    let as_list = StackValueInfo {
                        runtime: RuntimeValue::new(list, tag_const(state, TAG_LIST)),
                        known_tag: Some(TAG_LIST),
                        ..bound[0].clone()
                    };
                    let len = emit_len_value(state, scratch, as_list)?;
                    RuntimeValue::new(len, tag_const(state, TAG_INT))
                }
                // `len(x)` on an instance is `x.__len__()`. Decided here rather
                // than through a registered callback the way `__str__` and
                // `__eq__` are, because nothing recurses into it: the runtime
                // never has to take the length of an element it is walking.
                ir::Builtin::Len
                    if bound[0].known_tag == Some(TAG_OBJECT)
                        && !state.member_implementations("__len__", false).is_empty() =>
                {
                    let instruction = placeholder_instruction("CALL", 0);
                    emit_dunder_len(state, scratch, &instruction, bound[0].runtime)?
                }
                // A kind with a fast path stays on it; anything else -- an
                // untyped value, None, a number, an instance without
                // `__len__` -- asks the protocol, which raises TypeError for
                // what has no length. An untyped value in a program with a
                // `__len__` goes to the dunder when it is an instance.
                ir::Builtin::Len
                    if !matches!(
                        bound[0].known_tag,
                        // An array goes through the protocol too: a NumPy
                        // scalar or a 0-d array has no length.
                        Some(TAG_STRING | TAG_RANGE | TAG_DICT | TAG_SET | TAG_LIST
                            | TAG_TUPLE | TAG_BYTES | TAG_BYTEARRAY)
                    ) =>
                {
                    let instruction = placeholder_instruction("CALL", 0);
                    let value = bound[0].runtime;
                    if bound[0].known_tag.is_none()
                        && !state.member_implementations("__len__", false).is_empty()
                    {
                        let function = state
                            .builder
                            .get_insert_block()
                            .and_then(|block| block.get_parent())
                            .ok_or("no function for len")?;
                        let object_bb = state.context.append_basic_block(function, "len_object");
                        let other_bb = state.context.append_basic_block(function, "len_protocol");
                        let merge_bb = state.context.append_basic_block(function, "len_done");
                        let is_object = state
                            .builder
                            .build_int_compare(inkwell::IntPredicate::EQ, value.tag(), tag_const(state, TAG_OBJECT), "len_is_object")
                            .map_err(builder_error)?;
                        state.builder.build_conditional_branch(is_object, object_bb, other_bb).map_err(builder_error)?;
                        state.builder.position_at_end(object_bb);
                        let from_dunder = emit_dunder_len(state, scratch, &instruction, value)?.payload();
                        let object_end = state.builder.get_insert_block().ok_or("no block after __len__")?;
                        state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
                        state.builder.position_at_end(other_bb);
                        let from_protocol = emit_protocol_call(state, scratch, "pyib_value_len", value)?;
                        let other_end = state.builder.get_insert_block().ok_or("no block after len")?;
                        state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
                        state.builder.position_at_end(merge_bb);
                        let phi = state.builder.build_phi(state.f64_type, "len_value").map_err(builder_error)?;
                        phi.add_incoming(&[(&from_dunder, object_end), (&from_protocol, other_end)]);
                        RuntimeValue::new(phi.as_basic_value().into_float_value(), tag_const(state, TAG_INT))
                    } else {
                        let len = emit_protocol_call(state, scratch, "pyib_value_len", value)?;
                        RuntimeValue::new(len, tag_const(state, TAG_INT))
                    }
                }
                ir::Builtin::Len => {
                    let len = emit_len_value(state, scratch, bound[0])?;
                    RuntimeValue::new(len, tag_const(state, TAG_INT))
                }
                // `str(member)` where the member's payload reached runtime
                // (`str(rw)` on a composite held in a global): the registered
                // tables answer, kind-aware (DESIGN.md#enums Stages 3-4).
                ir::Builtin::Str if bound[0].known_tag == Some(TAG_ENUM) => {
                    let id = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_str_of"),
                            &[
                                bound[0].runtime.payload().into(),
                                bound[0].runtime.tag().into(),
                            ],
                            "enum_str_rt",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_str_of returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(id, tag_const(state, TAG_STRING))
                }
                // `str(Color.RED)` is `Color.RED` (DESIGN.md#enums Stage 1): fold the
                // packed id to its text, the same way `print` does.
                ir::Builtin::Str
                    if folded_enum_text(state, bound[0].runtime, false).is_some() =>
                {
                    let text = folded_enum_text(state, bound[0].runtime, false)
                        .ok_or_else(|| "enum str fold vanished".to_owned())?;
                    let ptr = state
                        .builder
                        .build_global_string_ptr(&text, "enum_str")
                        .map_err(builder_error)?
                        .as_pointer_value();
                    let id = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_str_new"),
                            &[
                                ptr.into(),
                                state.i32_type.const_int(text.len() as u64, false).into(),
                            ],
                            "enum_str_id",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_str_new returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(id, tag_const(state, TAG_STRING))
                }
                // `str(x)` on an instance is `x.__str__()`, through the same
                // dispatch function the printer holds -- so `str(a)` and
                // `print(a)` cannot disagree about how an instance renders.
                ir::Builtin::Str if bound[0].known_tag == Some(TAG_OBJECT) => {
                    match emit_dunder_str(state, bound[0].runtime)? {
                        Some(text) => text,
                        None => emit_to_string(state, bound[0])?,
                    }
                }
                ir::Builtin::Str if bound.len() >= 2 => {
                    let instruction = placeholder_instruction("CALL", bound.len());
                    emit_bytes_method(
                        state,
                        scratch,
                        &instruction,
                        "decode",
                        bound[0].runtime,
                        &bound[1..],
                        &[],
                    )?
                }
                ir::Builtin::Str => emit_to_string(state, bound[0])?,
                ir::Builtin::Sum => {
                    let items = RuntimeValue::new(bound[0].runtime.payload(), tag_const(state, TAG_LIST));
                    emit_protocol_call(state, scratch, "pyib_value_sum_check", items)?;
                    emit_list_sum(state, scratch, bound[0].runtime)?
                }
                ir::Builtin::Min | ir::Builtin::Max if sorted_key.is_some() => {
                    // `min(xs, key=f[, default=d])`: the keys are one `map` call,
                    // as a keyed `sorted` builds them, and the runtime picks the
                    // first element whose key is strictly best.
                    let want_max = matches!(builtin, ir::Builtin::Max);
                    let instruction = placeholder_instruction("CALL", 0);
                    let k = sorted_key.expect("guarded");
                    let callee = tagged_by(lookup(values, k, &func.name)?, tags, k);
                    let items = if bound.len() >= 2 {
                        let elements: Vec<_> = bound.iter().map(|v| v.runtime).collect();
                        emit_build_sequence_value(state, scratch, &elements, TAG_LIST)?
                    } else {
                        bound[0].runtime
                    };
                    let compute_keyed = |state: &mut CompilerState<'ctx>, scratch: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
                        let keys = emit_map_call(state, scratch, &instruction, callee, items)?;
                        let tag_slot = entry_alloca(state, state.i32_type, "min_max_by_tag")?;
                        let value = state
                            .builder
                            .build_call(
                                state.rt.get("pyib_list_min_max_by"),
                                &[
                                    items.payload().into(),
                                    keys.payload().into(),
                                    state.context.bool_type().const_int(want_max as u64, false).into(),
                                    tag_slot.into(),
                                ],
                                "min_max_by",
                            )
                            .map_err(builder_error)?
                            .try_as_basic_value()
                            .basic()
                            .ok_or_else(|| "pyib_list_min_max_by returned void".to_owned())?
                            .into_float_value();
                        let tag = state
                            .builder
                            .build_load(state.i32_type, tag_slot, "min_max_by_tag_load")
                            .map_err(builder_error)?
                            .into_int_value();
                        let empty = state
                            .builder
                            .build_int_compare(inkwell::IntPredicate::SLT, tag, state.i32_type.const_zero(), "min_max_by_empty")
                            .map_err(builder_error)?;
                        let status = state
                            .builder
                            .build_int_z_extend(empty, state.i32_type, "min_max_by_status")
                            .map_err(builder_error)?;
                        let message = if want_max { "max() iterable argument is empty" } else { "min() iterable argument is empty" };
                        emit_runtime_status_check(state, scratch, &instruction, status, 1, EXC_CODE_VALUE, message)?;
                        Ok(RuntimeValue::new(value, tag))
                    };
                    if let Some(default_id) = *print_end {
                        let default_val = lookup(values, default_id, &func.name)?;
                        let len = emit_list_length(state, scratch, items)?;
                        let is_empty = state
                            .builder
                            .build_int_compare(inkwell::IntPredicate::EQ, len, state.i32_type.const_zero(), "min_max_is_empty")
                            .map_err(builder_error)?;
                        emit_branch_value(state, scratch, is_empty, |_, _| Ok(default_val), compute_keyed)?
                    } else {
                        compute_keyed(state, scratch)?
                    }
                }
                ir::Builtin::Min | ir::Builtin::Max => {
                    let want_max = matches!(builtin, ir::Builtin::Max);
                    if args.len() >= 2 {
                        let mut best = bound[0].runtime;
                        for next in &bound[1..] {
                            best = emit_pair_min_max(state, scratch, best, next.runtime, want_max)?;
                        }
                        best
                    } else if let Some(default_id) = *print_end {
                        let default_val = lookup(values, default_id, &func.name)?;
                        let items = RuntimeValue::new(bound[0].runtime.payload(), tag_const(state, TAG_LIST));
                        let len = emit_list_length(state, scratch, items)?;
                        let is_empty = state
                            .builder
                            .build_int_compare(inkwell::IntPredicate::EQ, len, state.i32_type.const_zero(), "min_max_is_empty")
                            .map_err(builder_error)?;
                        emit_branch_value(
                            state,
                            scratch,
                            is_empty,
                            |_, _| Ok(default_val),
                            |state, scratch| {
                                let check = if want_max { "pyib_value_max_check" } else { "pyib_value_min_check" };
                                emit_protocol_call(state, scratch, check, items)?;
                                emit_list_min_max(state, scratch, bound[0].runtime, want_max)
                            },
                        )?
                    } else {
                        let items = RuntimeValue::new(bound[0].runtime.payload(), tag_const(state, TAG_LIST));
                        let check = if want_max { "pyib_value_max_check" } else { "pyib_value_min_check" };
                        emit_protocol_call(state, scratch, check, items)?;
                        emit_list_min_max(state, scratch, bound[0].runtime, want_max)?
                    }
                }
                ir::Builtin::Bool => {
                    let bit = emit_truthy(state, scratch, bound[0])?;
                    RuntimeValue::new(
                        state
                        .builder
                        .build_unsigned_int_to_float(bit, state.f64_type, "ir_bool_f64")
                        .map_err(builder_error)?,
                        tag_const(state, TAG_BOOL),
                    )
                }
                // `open(path)` reads the whole file; `open(path, "w")` opens a
                // live write handle. The path is a string or a `Path`, both of
                // which carry a string id -- the payload both emitters read. The
                // mode is the same classification `Path.open` uses, shared so the
                // two spellings cannot disagree about which mode means what.
                ir::Builtin::Open => {
                    let instruction = placeholder_instruction("CALL", 0);
                    let (mode, binary) =
                        open_mode_arg(state, &instruction, bound.get(1), "open()")?;
                    match mode {
                        crate::ir::builtins::OpenMode::Read => {
                            emit_path_open(state, &instruction, bound[0].runtime, binary)?
                        }
                        crate::ir::builtins::OpenMode::Write => {
                            emit_path_open_write(state, bound[0].runtime, false)?
                        }
                        crate::ir::builtins::OpenMode::Append => {
                            emit_path_open_write(state, bound[0].runtime, true)?
                        }
                    }
                }
                // The one builtin that does not come back. The emitter follows
                // its `exit` call with an `unreachable`; this does not, because
                // an instruction cannot terminate a block in the IR and the
                // difference is invisible -- the process is gone either way,
                // and LLVM deletes what follows once `@exit` is known noreturn.
                //
                // A `None` is pushed so the value map has something for `dst`.
                // Nothing reads it.
                ir::Builtin::Exit => {
                    let code = match bound.first() {
                        Some(status) => {
                            refuse_bigint(state, status.runtime, "exit()/quit() status")?;
                            state
                                .builder
                                .build_float_to_signed_int(
                                    status.runtime.payload(),
                                    state.i32_type,
                                    "exit_code",
                                )
                                .map_err(builder_error)?
                        },
                        None => state.i32_type.const_zero(),
                    };
                    state
                        .builder
                        .build_call(state.exit_fn, &[code.into()], "exit_call")
                        .map_err(builder_error)?;
                    none_value(state)
                }
                // Tuple construction preserves exact-tuple identity and
                // canonicalizes empty results from literals and iterables.
                ir::Builtin::Tuple => {
                    emit_builtin_type_call(state, scratch, &placeholder_instruction("CALL", 0),
                        ir::builtin_types::BuiltinType::Tuple, &bound, None)?
                        .ok_or("tuple conversion did not produce a value")?
                }
                // List and reversed copy; only their direction differs.
                ir::Builtin::List | ir::Builtin::Reversed => {
                    let (reverse, tag) = match builtin {
                        ir::Builtin::Reversed => (true, TAG_LIST),
                        _ => (false, TAG_LIST),
                    };
                    emit_list_copy(state, scratch, bound[0].runtime, reverse, tag)?;
                    pop_value(state, scratch)?
                }
                ir::Builtin::Int => {
                    let instruction = placeholder_instruction("CALL", 0);
                    let arg0 = bound[0];
                    let (has_base, base_val, base_tag) = if bound.len() == 2 {
                        (1u64, bound[1].runtime.payload(), bound[1].runtime.tag())
                    } else {
                        (0u64, state.f64_type.const_float(10.0), tag_const(state, TAG_INT))
                    };
                    let known = arg0.known_tag.or_else(|| arg0.runtime.tag().get_zero_extended_constant());
                    if has_base == 0 && matches!(known, Some(TAG_INT | TAG_BOOL)) {
                        RuntimeValue::new(arg0.runtime.payload(), tag_const(state, TAG_INT))
                    } else if has_base == 0 && known == Some(TAG_BIGINT) {
                        arg0.runtime
                    } else {
                        let out_tag = entry_alloca(state, state.i32_type, "int_conv_tag")?;
                        let out_status = entry_alloca(state, state.i32_type, "int_conv_status")?;
                        let out_message = entry_alloca(state, state.f64_type, "int_conv_message")?;
                        let val = state.builder.build_call(
                            state.rt.get("pyib_int_convert"),
                            &[
                                arg0.runtime.payload().into(),
                                arg0.runtime.tag().into(),
                                state.i32_type.const_int(has_base, false).into(),
                                base_val.into(),
                                base_tag.into(),
                                out_tag.into(),
                                out_status.into(),
                                out_message.into(),
                            ],
                            "int_convert",
                        ).map_err(builder_error)?.try_as_basic_value().basic()
                            .ok_or("pyib_int_convert returned void")?.into_float_value();
                        let status = state.builder.build_load(state.i32_type, out_status, "int_conv_status_load")
                            .map_err(builder_error)?.into_int_value();
                        let tag = state.builder.build_load(state.i32_type, out_tag, "int_conv_tag_load")
                            .map_err(builder_error)?.into_int_value();
                        emit_negative_status_raise(state, scratch, &instruction, status, out_message, "ValueError")?;
                        RuntimeValue::new(val, tag)
                    }
                }
                ir::Builtin::Float => {
                    let instruction = placeholder_instruction("CALL", 0);
                    let out = emit_numeric_conversion(state, scratch, &instruction, bound[0], false)?;
                    RuntimeValue::new(out, tag_const(state, TAG_FLOAT))
                }
                // `complex(re, im)`: a fresh row. The one-argument form was
                // refused at lowering, so exactly two arguments arrive.
                ir::Builtin::Complex => {
                    if bound.len() != 2 {
                        return Err("complex() takes exactly two arguments".to_owned());
                    }
                    let re = bound[0].runtime.payload();
                    let im = bound[1].runtime.payload();
                    let id = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_complex_new"),
                            &[re.into(), im.into()],
                            "complex_new",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_complex_new returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(id, tag_const(state, TAG_COMPLEX))
                }
                ir::Builtin::Abs => {
                    // `abs(v)` on an instance is its `__abs__`.
                    let plain = |state: &mut CompilerState<'ctx>, _scratch: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
                        let operand = crate::compiler::emit::ops::emit_capi_scalar_operand(state, bound[0])?;
                        // `abs(z)` is the magnitude -- a plain number, hypot of the
                        // two parts.
                        let scalar = match known_tag_of(tags.tag(args[0])) {
                            Some(TAG_COMPLEX) => {
                                let id = state
                                    .builder
                                    .build_call(
                                        state.rt.get("pyib_complex_abs"),
                                        &[bound[0].runtime.payload().into()],
                                        "complex_abs",
                                    )
                                    .map_err(builder_error)?
                                    .try_as_basic_value()
                                    .basic()
                                    .ok_or_else(|| "pyib_complex_abs returned void".to_owned())?
                                    .into_float_value();
                                RuntimeValue::new(id, tag_const(state, TAG_FLOAT))
                            }
                            Some(TAG_INT | TAG_BOOL) | Some(TAG_FLOAT) => {
                                let kind = if known_tag_of(tags.tag(args[0])) == Some(TAG_FLOAT) {
                                    tag_const(state, TAG_FLOAT)
                                } else {
                                    tag_const(state, TAG_INT)
                                };
                                let value = operand.runtime.payload();
                                let neg = state
                                    .builder
                                    .build_float_neg(value, "ir_abs_neg")
                                    .map_err(builder_error)?;
                                let is_negative = state
                                    .builder
                                    .build_float_compare(
                                        FloatPredicate::OLT,
                                        value,
                                        state.f64_type.const_float(0.0),
                                        "ir_abs_is_negative",
                                    )
                                    .map_err(builder_error)?;
                                RuntimeValue::new(
                                    state
                                        .builder
                                        .build_select(is_negative, neg, value, "ir_abs")
                                        .map_err(builder_error)?
                                        .into_float_value(),
                                    kind,
                                )
                            }
                            _ => {
                                let out_tag = entry_alloca(state, state.i32_type, "abs_tag")?;
                                let val = state.builder.build_call(
                                    state.rt.get("pyib_abs_tagged"),
                                    &[operand.runtime.payload().into(), operand.runtime.tag().into(), out_tag.into()],
                                    "abs_tagged",
                                ).map_err(builder_error)?.try_as_basic_value().basic()
                                    .ok_or("pyib_abs_tagged returned void")?.into_float_value();
                                let tag = state.builder.build_load(state.i32_type, out_tag, "abs_tag_load")
                                    .map_err(builder_error)?.into_int_value();
                                RuntimeValue::new(val, tag)
                            }
                        };
                        // An array argument is elementwise `np.absolute`. Without
                        // this the scalar select above read the array's table id
                        // as a number and handed the array back unchanged.
                        let arg_tag = tags.tag(args[0]);
                        Ok(if state.uses_arrays() && matches!(arg_tag, ir::tags::Tag::Array
                            | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                        {
                            emit_array_abs(state, bound[0].runtime, scalar, arg_tag == ir::tags::Tag::Array)?
                        } else {
                            scalar
                        })
                    };
                    if needs_instance_dunder(state, bound[0], "__abs__") {
                        emit_instance_dunder(state, scratch, &placeholder_instruction("CALL", 0), bound[0],
                            "__abs__", &[], "bad operand type for abs()", plain)?
                    } else {
                        plain(state, scratch)?
                    }
                }
                // `sorted(xs)`: a fresh sorted copy. `pyib_sorted` in
                // runtime/builtins.c is a copy plus the same in-place stable
                // sort `xs.sort()` reaches, so the two cannot disagree.
                //
                // With `key=`, the keys are built first -- one emitted loop,
                // each element dispatched through the value-call switch, which
                // is exactly `map`'s shape and shares its helper. With
                // `reverse=`, truthiness is decided at runtime like any `if`.
                // Either way the runtime sorts by comparing the *keys*, then
                // reverses the whole result, which is CPython's own order:
                // stable ascending, reversed after.
                ir::Builtin::Sorted => {
                    let instruction = placeholder_instruction("CALL", 0);
                    if sorted_key.is_none() {
                        let items = RuntimeValue::new(bound[0].runtime.payload(), tag_const(state, TAG_LIST));
                        emit_protocol_call(state, scratch, "pyib_value_order_check", items)?;
                    }
                    match (sorted_key, sorted_reverse) {
                        (None, None) => {
                            let out = state
                                .builder
                                .build_call(
                                    state.rt.get("pyib_sorted"),
                                    &[bound[0].runtime.payload().into()],
                                    "sorted",
                                )
                                .map_err(builder_error)?
                                .try_as_basic_value()
                                .basic()
                                .ok_or_else(|| "pyib_sorted returned void".to_owned())?
                                .into_float_value();
                            RuntimeValue::new(out, tag_const(state, TAG_LIST))
                        }
                        (key, reverse) => {
                            let items = bound[0].runtime;
                            let keys = match key {
                                Some(k) => {
                                    let callee =
                                        tagged_by(lookup(values, *k, &func.name)?, tags, *k);
                                    let keys = emit_map_call(state, scratch, &instruction, callee, items)?;
                                    let key_list = RuntimeValue::new(keys.payload(), tag_const(state, TAG_LIST));
                                    emit_protocol_call(state, scratch, "pyib_value_order_check", key_list)?;
                                    keys
                                }
                                None => items,
                            };
                            let reversed = match reverse {
                                Some(v) => {
                                    let runtime = lookup(values, *v, &func.name)?;
                                    push_value(state, scratch, runtime)?;
                                    let info = pop_value_info(state, scratch)?;
                                    let bit = emit_truthy(state, scratch, info)?;
                                    state
                                        .builder
                                        .build_int_z_extend(bit, state.i32_type, "sorted_reverse")
                                        .map_err(builder_error)?
                                }
                                None => state.i32_type.const_zero(),
                            };
                            let out = state
                                .builder
                                .build_call(
                                    state.rt.get("pyib_sorted_by"),
                                    &[
                                        items.payload().into(),
                                        keys.payload().into(),
                                        reversed.into(),
                                    ],
                                    "sorted_by",
                                )
                                .map_err(builder_error)?
                                .try_as_basic_value()
                                .basic()
                                .ok_or_else(|| "pyib_sorted_by returned void".to_owned())?
                                .into_float_value();
                            RuntimeValue::new(out, tag_const(state, TAG_LIST))
                        }
                    }
                }
                // `any(xs)` / `all(xs)`: one runtime walk with a truthiness
                // test per element, whose tags are runtime loads.
                ir::Builtin::Any | ir::Builtin::All => {
                    let want_all = matches!(builtin, ir::Builtin::All);
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_any_all"),
                            &[
                                bound[0].runtime.payload().into(),
                                state.context.bool_type().const_int(want_all as u64, false).into(),
                            ],
                            "any_all",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_any_all returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(out, tag_const(state, TAG_BOOL))
                }
                // `round(x[, ndigits])`. Half-to-even, in the runtime -- never
                // `llvm.round`, which rounds halves away from zero. The result
                // tag is the one thing the caller knows statically: no ndigits
                // is an int, with ndigits it follows the argument.
                ir::Builtin::Round => {
                    let has_ndigits = bound.len() > 1;
                    let instruction = placeholder_instruction("CALL", 0);
                    let mut bound = bound;
                    if known_tag_of(tags.tag(args[0])).is_none() {
                        let operand = emit_protocol_tagged(state, scratch, "pyib_value_round_operand", &[
                            bound[0].runtime.payload().into(), bound[0].runtime.tag().into(),
                        ])?;
                        bound[0] = tagged(operand);
                    }
                    let is_infinite = |state: &CompilerState<'ctx>, value: FloatValue<'ctx>| {
                        let positive = state.builder.build_float_compare(FloatPredicate::OGT,
                            value, state.f64_type.const_float(f64::MAX), "round_pos_inf")
                            .map_err(builder_error)?;
                        let negative = state.builder.build_float_compare(FloatPredicate::OLT,
                            value, state.f64_type.const_float(-f64::MAX), "round_neg_inf")
                            .map_err(builder_error)?;
                        state.builder.build_or(positive, negative, "round_infinite").map_err(builder_error)
                    };
                    let value = bound[0].runtime.payload();
                    let input_infinite = is_infinite(state, value)?;
                    if !has_ndigits {
                        let nan = state.builder.build_float_compare(FloatPredicate::UNO,
                            value, value, "round_nan").map_err(builder_error)?;
                        emit_condition_error_check(state, scratch, &instruction, nan, EXC_CODE_VALUE,
                            "cannot convert float NaN to integer")?;
                        emit_condition_error_check(state, scratch, &instruction, input_infinite, EXC_CODE_OVERFLOW,
                            "cannot convert float infinity to integer")?;
                    }
                    let ndigits = if has_ndigits {
                        bound[1].runtime.payload()
                    } else {
                        state.f64_type.const_float(0.0)
                    };
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_round_value"),
                            &[
                                bound[0].runtime.payload().into(),
                                ndigits.into(),
                                state.i32_type.const_int(u64::from(has_ndigits), false).into(),
                            ],
                            "round_value",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_round_value returned void".to_owned())?
                        .into_float_value();
                    if has_ndigits {
                        let output_infinite = is_infinite(state, out)?;
                        let input_finite = state.builder.build_not(input_infinite, "round_input_finite")
                            .map_err(builder_error)?;
                        let overflow = state.builder.build_and(input_finite, output_infinite, "round_overflow")
                            .map_err(builder_error)?;
                        emit_condition_error_check(state, scratch, &instruction, overflow, EXC_CODE_OVERFLOW,
                            "rounded value too large to represent")?;
                    }
                    let tag = if has_ndigits {
                        let boolean = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
                            bound[0].runtime.tag(), tag_const(state, TAG_BOOL), "round_bool")
                            .map_err(builder_error)?;
                        state.builder.build_select(boolean, tag_const(state, TAG_INT),
                            bound[0].runtime.tag(), "round_result_tag").map_err(builder_error)?.into_int_value()
                    } else {
                        tag_const(state, TAG_INT)
                    };
                    let result = RuntimeValue::new(out, tag);
                    // Preserve sparse wide integer identities. Converting a
                    // float to an integer, or rounding an integer at a negative
                    // decimal place, must stay in the arithmetic payload domain.
                    let checked = if has_ndigits {
                        state.builder.build_float_compare(FloatPredicate::OLT,
                            ndigits, state.f64_type.const_zero(), "round_changes_integer")
                            .map_err(builder_error)?
                    } else {
                        state.builder.build_int_compare(inkwell::IntPredicate::EQ,
                            bound[0].runtime.tag(), tag_const(state, TAG_FLOAT), "round_float_to_int")
                            .map_err(builder_error)?
                    };
                    let check_tag = state.builder.build_select(checked, tag,
                        tag_const(state, TAG_FLOAT), "round_check_tag").map_err(builder_error)?.into_int_value();
                    emit_checked_integer_result(state, RuntimeValue::new(out, check_tag), &instruction)?;
                    result
                }
                // `pow(a, b)`. The result tag comes back through an
                // out-parameter, like `sum`'s: int only when both arguments are
                // ints *and* the exponent is non-negative, which is a fact
                // about the exponent's value, not its tag.
                ir::Builtin::Pow => {
                    if bound.len() == 3 {
                        emit_protocol_tagged(state, scratch, "pyib_bigint_powmod", &[
                            bound[0].runtime.payload().into(),
                            bound[0].runtime.tag().into(),
                            bound[1].runtime.payload().into(),
                            bound[1].runtime.tag().into(),
                            bound[2].runtime.payload().into(),
                            bound[2].runtime.tag().into(),
                        ])?
                    } else {
                        let tag_slot = entry_alloca(state, state.i32_type, "pow_tag")?;
                        let out = state
                            .builder
                            .build_call(
                                state.rt.get("pyib_pow_value"),
                                &[
                                    bound[0].runtime.payload().into(),
                                    bound[0].runtime.tag().into(),
                                    bound[1].runtime.payload().into(),
                                    bound[1].runtime.tag().into(),
                                    tag_slot.into(),
                                ],
                                "pow_value",
                            )
                            .map_err(builder_error)?
                            .try_as_basic_value()
                            .basic()
                            .ok_or_else(|| "pyib_pow_value returned void".to_owned())?
                            .into_float_value();
                        let tag = state
                            .builder
                            .build_load(state.i32_type, tag_slot, "pow_tag_load")
                            .map_err(builder_error)?
                            .into_int_value();
                        RuntimeValue::new(out, tag)
                    }
                }
                // `divmod(a, b)`: a fresh `(quotient, remainder)` tuple, with
                // the same floor-division semantics `//` and `%` have.
                ir::Builtin::DivMod => {
                    let instruction = placeholder_instruction("CALL", 0);
                    emit_divmod_builtin(state, scratch, &instruction,
                        bound[0].runtime, bound[1].runtime)?
                }
                // `enumerate(xs)` and `zip(xs, ys)`: fresh lists of fresh
                // tuples, both built by one runtime walk.
                //
                // Consumed directly by a `for` whose body unpacks, neither list
                // is built at all: the pre-scan (`enumerate_index_loops`) proved
                // the result is read only by the loop, so the loop iterates the
                // source -- which `walks_a_sequence` above has already
                // materialised to a list for every shape the builtin accepts --
                // and the element is the loop counter. What the dst names below
                // is that source, which is what `GetIter` then iterates.
                ir::Builtin::Enumerate | ir::Builtin::Zip
                    if call_loops.contains_key(dst) =>
                {
                    enumerate_sources.insert(
                        *dst,
                        bound.iter().map(|arg| arg.runtime).collect(),
                    );
                    bound[0].runtime
                }
                ir::Builtin::Enumerate => {
                    let out = state
                        .builder
                        .build_call(state.rt.get("pyib_enumerate"), &[bound[0].runtime.payload().into()], "enumerate")
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_enumerate returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(out, tag_const(state, TAG_LIST))
                }
                ir::Builtin::Zip => {
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_zip2"),
                            &[
                                bound[0].runtime.payload().into(),
                                bound[1].runtime.payload().into(),
                            ],
                            "zip2",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_zip2 returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(out, tag_const(state, TAG_LIST))
                }
                // `map(fn, xs)`: call `fn` once per element, collecting the
                // results into a fresh list. The loop is emitted here because
                // the callee is a runtime function value -- see emit_map_call.
                ir::Builtin::Map => {
                    let instruction = placeholder_instruction("CALL", 0);
                    emit_map_call(state, scratch, &instruction, bound[0], bound[1].runtime)?
                }
                // `dict()`: an empty dict, through the same allocator every
                // dict literal uses.
                // `set()` and `set(xs)`. The no-argument form is the one way
                // an empty set appears -- `{}` is a dict, as it is in Python.
                ir::Builtin::Set => match bound.first() {
                    None => emit_set_new(state)?,
                    Some(sequence) => emit_set_from_list(state, sequence.runtime)?,
                },
                // The same table, built frozen. Anything iterable arrives as a
                // list already, via `walks_a_sequence` -- including another
                // set or a genexp.
                ir::Builtin::Frozenset => match bound.first() {
                    None => emit_frozenset_new(state)?,
                    Some(sequence) => emit_frozenset_from_list(state, sequence.runtime)?,
                },
                // `bytes(...)` / `bytearray(...)`: from nothing, a count, or an iterable of ints.
                ir::Builtin::Bytes | ir::Builtin::Bytearray => {
                    let out_tag = if matches!(builtin, ir::Builtin::Bytearray) { TAG_BYTEARRAY } else { TAG_BYTES };
                    let instruction = placeholder_instruction("CALL", 0);
                    let (payload, tag) = match bound.first() {
                        None => (state.f64_type.const_zero(), tag_const(state, TAG_NONE)),
                        Some(arg) => match arg.known_tag {
                            Some(TAG_GENERATOR) => {
                                let list = emit_drain_generator(state, scratch, arg.runtime)?;
                                (list.payload(), list.tag())
                            }
                            _ => (arg.runtime.payload(), arg.runtime.tag()),
                        },
                    };
                    let status_slot = entry_alloca(state, state.i32_type, "bytes_status")?;
                    let message_slot = entry_alloca(state, state.f64_type, "bytes_message")?;
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_bytes_from"),
                            &[payload.into(), tag.into(), status_slot.into(), message_slot.into()],
                            "bytes_from",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_bytes_from returned void".to_owned())?
                        .into_float_value();
                    let status = state
                        .builder
                        .build_load(state.i32_type, status_slot, "bytes_status_value")
                        .map_err(builder_error)?
                        .into_int_value();
                    emit_negative_status_raise(state, scratch, &instruction, status, message_slot, "ValueError")?;
                    RuntimeValue::new(out, tag_const(state, out_tag))
                }
                ir::Builtin::Memoryview => {
                    let instruction = placeholder_instruction("CALL", 0);
                    let arg = bound[0].runtime;
                    let status_slot = entry_alloca(state, state.i32_type, "mv_new_status")?;
                    let message_slot = entry_alloca(state, state.f64_type, "mv_new_msg")?;
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_mv_new"),
                            &[
                                arg.payload().into(),
                                arg.tag().into(),
                                status_slot.into(),
                                message_slot.into(),
                            ],
                            "mv_new",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_mv_new returned void".to_owned())?
                        .into_float_value();
                    let status = state
                        .builder
                        .build_load(state.i32_type, status_slot, "mv_new_status_val")
                        .map_err(builder_error)?
                        .into_int_value();
                    emit_negative_status_raise(state, scratch, &instruction, status, message_slot, "TypeError")?;
                    RuntimeValue::new(out, tag_const(state, TAG_MEMORYVIEW))
                }
                ir::Builtin::Globals => {
                    let dict = state
                        .builder
                        .build_call(state.rt.get("pyib_dict_new"), &[], "globals_dict")
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_dict_new returned void".to_owned())?
                        .into_float_value();
                    let make_str = |state: &CompilerState<'ctx>, text: &str| -> Result<FloatValue<'ctx>, String> {
                        let raw = state
                            .builder
                            .build_global_string_ptr(text, "glob_key")
                            .map_err(builder_error)?
                            .as_pointer_value();
                        state
                            .builder
                            .build_call(
                                state.rt.get("pyib_str_new"),
                                &[raw.into(), state.i32_type.const_int(text.len() as u64, false).into()],
                                "glob_key_str",
                            )
                            .map_err(builder_error)?
                            .try_as_basic_value()
                            .basic()
                            .ok_or_else(|| "pyib_str_new returned void".to_owned())
                            .map(inkwell::values::BasicValueEnum::into_float_value)
                    };
                    let unit_module = func.name.split_once(':').map(|(m, _)| m).unwrap_or("__main__");
                    let mut entries: Vec<(String, PointerValue<'ctx>, PointerValue<'ctx>)> = Vec::new();
                    let prefix = format!("{unit_module}:");
                    let mut has_name = false;
                    for (full, (val_ptr, tag_ptr)) in &state.module_globals {
                        let bare = if let Some(rest) = full.strip_prefix(&prefix) {
                            rest
                        } else if !full.contains(':') && unit_module == "__main__" {
                            full.as_str()
                        } else {
                            continue;
                        };
                        if bare.starts_with('$') || bare.starts_with("_pyib_") {
                            continue;
                        }
                        if bare == "__name__" {
                            has_name = true;
                        }
                        entries.push((bare.to_owned(), *val_ptr, *tag_ptr));
                    }
                    entries.sort_by(|a, b| a.0.cmp(&b.0));
                    if !has_name {
                        let k = make_str(state, "__name__")?;
                        let v = make_str(state, unit_module)?;
                        emit_dict_store_if_set(state, dict, k, v, tag_const(state, TAG_STRING))?;
                    }
                    for (bare, val_ptr, tag_ptr) in entries {
                        let k = make_str(state, &bare)?;
                        let val = state
                            .builder
                            .build_load(state.f64_type, val_ptr, "glob_val")
                            .map_err(builder_error)?
                            .into_float_value();
                        let tag = state
                            .builder
                            .build_load(state.i32_type, tag_ptr, "glob_tag")
                            .map_err(builder_error)?
                            .into_int_value();
                        emit_dict_store_if_set(state, dict, k, val, tag)?;
                    }
                    RuntimeValue::new(dict, tag_const(state, TAG_DICT))
                }
                // `dict(x)`: a copy, or pairs. A generator is drained here,
                // since draining runs emitted code; the runtime does the rest.
                ir::Builtin::Dict if !bound.is_empty() => {
                    let instruction = placeholder_instruction("CALL", 0);
                    let source = match bound[0].known_tag {
                        Some(TAG_GENERATOR) => emit_drain_generator(state, scratch, bound[0].runtime)?,
                        _ => bound[0].runtime,
                    };
                    let status_slot = entry_alloca(state, state.i32_type, "dict_from_status")?;
                    let message_slot = entry_alloca(state, state.f64_type, "dict_from_message")?;
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_dict_from"),
                            &[source.payload().into(), source.tag().into(), status_slot.into(), message_slot.into()],
                            "dict_from",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_dict_from returned void".to_owned())?
                        .into_float_value();
                    let status = state
                        .builder
                        .build_load(state.i32_type, status_slot, "dict_from_status_value")
                        .map_err(builder_error)?
                        .into_int_value();
                    emit_negative_status_raise(state, scratch, &instruction, status, message_slot, "ValueError")?;
                    RuntimeValue::new(out, tag_const(state, TAG_DICT))
                }
                ir::Builtin::Dict => {
                    let out = state
                        .builder
                        .build_call(state.rt.get("pyib_dict_new"), &[], "dict_new")
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_dict_new returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(out, tag_const(state, TAG_DICT))
                }
                // `repr(x)`: the printer's rendering as a fresh string. The
                // runtime renderer is the one `pyib_print_value` shares, so
                // `repr` and `print` cannot disagree about a corner.
                ir::Builtin::Repr => {
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_repr_of"),
                            &[bound[0].runtime.payload().into(), bound[0].runtime.tag().into()],
                            "repr_of",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_repr_of returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(out, tag_const(state, TAG_STRING))
                }
                // `isinstance(x, cls)`: the class argument is a value whose
                // payload is the compile-time class index, so the runtime walks
                // the generated class-bases table with it.
                ir::Builtin::IsInstance => {
                    let mut meta_cases: Vec<(u64, String)> = state
                        .classes
                        .values()
                        .filter_map(|ci| {
                            let meta = ci.metaclass.as_deref()?;
                            let target = state.resolve_member(meta, "__instancecheck__", false)?;
                            Some((ci.index, target))
                        })
                        .collect();
                    meta_cases.sort_by_key(|(idx, _)| *idx);
                    if meta_cases.is_empty() || bound.len() != 2 {
                        let out = state
                            .builder
                            .build_call(
                                state.rt.get("pyib_isinstance"),
                                &[
                                    bound[0].runtime.payload().into(),
                                    bound[0].runtime.tag().into(),
                                    bound[1].runtime.payload().into(),
                                    bound[1].runtime.tag().into(),
                                ],
                                "class_is",
                            )
                            .map_err(builder_error)?
                            .try_as_basic_value()
                            .basic()
                            .ok_or_else(|| "pyib_isinstance returned void".to_owned())?
                            .into_float_value();
                        let invalid = state.builder.build_float_compare(FloatPredicate::OLT, out,
                            state.f64_type.const_zero(), "isinstance_invalid_class").map_err(builder_error)?;
                        let instruction = placeholder_instruction("CALL", 0);
                        emit_condition_error_check(state, scratch, &instruction, invalid, EXC_CODE_TYPE,
                            "isinstance() arg 2 must be a type, a tuple of types, or a union")?;
                        RuntimeValue::new(out, tag_const(state, TAG_BOOL))
                    } else {
                        let instruction = placeholder_instruction("CALL", 0);
                        let function = state
                            .builder
                            .get_insert_block()
                            .and_then(|b| b.get_parent())
                            .ok_or("missing function for __instancecheck__")?;
                        let fallback_bb = state.context.append_basic_block(function, "isinstance_default");
                        let join_bb = state.context.append_basic_block(function, "isinstance_join");
                        let mut case_bbs = Vec::with_capacity(meta_cases.len());
                        let mut switch_cases = Vec::with_capacity(meta_cases.len());
                        for (idx, target) in &meta_cases {
                            let bb = state.context.append_basic_block(function, "instancecheck_case");
                            case_bbs.push((bb, target.clone()));
                            switch_cases.push((*idx, bb));
                        }
                        crate::compiler::emit::protocol::emit_if_class_switch(
                            state,
                            bound[1].runtime,
                            fallback_bb,
                            &switch_cases,
                        )?;
                        let mut incoming = Vec::with_capacity(case_bbs.len() + 1);
                        for (bb, target) in case_bbs {
                            state.builder.position_at_end(bb);
                            let res = emit_method_implementation(
                                state,
                                scratch,
                                &instruction,
                                &target,
                                &[bound[1].clone(), bound[0].clone()],
                                None,
                            )?;
                            emit_propagation_check(state, scratch, &instruction)?;
                            let bit = emit_truthy(
                                state,
                                scratch,
                                StackValueInfo {
                                    runtime: res,
                                    known_tag: None,
                                    known_string_id: None,
                                    known_argparser_id: None,
                                    known_global_name: None,
                                },
                            )?;
                            let as_f64 = state
                                .builder
                                .build_unsigned_int_to_float(bit, state.f64_type, "instancecheck_bool")
                                .map_err(builder_error)?;
                            let end_bb = state.builder.get_insert_block().ok_or("missing block")?;
                            if end_bb.get_terminator().is_none() {
                                state.builder.build_unconditional_branch(join_bb).map_err(builder_error)?;
                                incoming.push((as_f64, end_bb));
                            }
                        }
                        state.builder.position_at_end(fallback_bb);
                        let out = state
                            .builder
                            .build_call(
                                state.rt.get("pyib_isinstance"),
                                &[
                                    bound[0].runtime.payload().into(),
                                    bound[0].runtime.tag().into(),
                                    bound[1].runtime.payload().into(),
                                    bound[1].runtime.tag().into(),
                                ],
                                "class_is",
                            )
                            .map_err(builder_error)?
                            .try_as_basic_value()
                            .basic()
                            .ok_or_else(|| "pyib_isinstance returned void".to_owned())?
                            .into_float_value();
                        let invalid = state.builder.build_float_compare(FloatPredicate::OLT, out,
                            state.f64_type.const_zero(), "isinstance_invalid_class").map_err(builder_error)?;
                        emit_condition_error_check(state, scratch, &instruction, invalid, EXC_CODE_TYPE,
                            "isinstance() arg 2 must be a type, a tuple of types, or a union")?;
                        let fb_end = state.builder.get_insert_block().ok_or("missing block")?;
                        if fb_end.get_terminator().is_none() {
                            state.builder.build_unconditional_branch(join_bb).map_err(builder_error)?;
                            incoming.push((out, fb_end));
                        }
                        state.builder.position_at_end(join_bb);
                        let phi = state.builder.build_phi(state.f64_type, "isinstance_phi").map_err(builder_error)?;
                        for (val, bb) in &incoming {
                            phi.add_incoming(&[(val, *bb)]);
                        }
                        RuntimeValue::new(phi.as_basic_value().into_float_value(), tag_const(state, TAG_BOOL))
                    }
                }
                // `ord(s)` / `chr(i)` / `hex(i)`: character code, one-character
                // string, and the `0x` rendering -- each one runtime function.
                ir::Builtin::Ord | ir::Builtin::Chr => {
                    let error_slot = entry_alloca(state, state.i32_type, "character_error")?;
                    let is_chr = matches!(builtin, ir::Builtin::Chr);
                    let out = state.builder.build_call(
                        state.rt.get("pyib_char_checked"),
                        &[bound[0].runtime.payload().into(), bound[0].runtime.tag().into(),
                          state.i32_type.const_int(is_chr as u64, false).into(), error_slot.into()],
                        "character_checked",
                    ).map_err(builder_error)?.try_as_basic_value().basic()
                        .ok_or_else(|| "pyib_char_checked returned void".to_owned())?.into_float_value();
                    let error = state.builder.build_load(state.i32_type, error_slot, "character_status")
                        .map_err(builder_error)?.into_int_value();
                    let instruction = placeholder_instruction("CALL", 0);
                    emit_runtime_status_check(state, scratch, &instruction, error, 1, EXC_CODE_TYPE,
                        if is_chr { "chr() argument must be an integer" } else { "ord() expected a character" })?;
                    emit_runtime_status_check(state, scratch, &instruction, error, 2, EXC_CODE_VALUE,
                        "chr() arg not in range(0x110000)")?;
                    RuntimeValue::new(out, tag_const(state, if is_chr { TAG_STRING } else { TAG_INT }))
                }
                ir::Builtin::Hex => {
                    let val = if !state.member_implementations("__index__", false).is_empty()
                        && matches!(
                            tags.tag(args[0]),
                            ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom
                        )
                    {
                        let instruction = placeholder_instruction("CALL", 0);
                        emit_value_index(state, scratch, &instruction, bound[0].runtime, false)?
                    } else {
                        bound[0].runtime
                    };
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_hex_tagged"),
                            &[val.payload().into(), val.tag().into()],
                            "hex_tagged",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_hex_tagged returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(out, tag_const(state, TAG_STRING))
                }
                // `input(prompt)`: one line, edited by readline when the program
                // configured it and stdin is a terminal. End of file raises
                // EOFError here rather than in the runtime -- the runtime cannot
                // build a Python exception, so it clears a flag and this is
                // where the flag is read. Same split as int()'s ValueError.
                ir::Builtin::Input => {
                    let prompt = match bound.first() {
                        Some(arg) if arg.known_tag != Some(TAG_NONE) => {
                            Some(emit_to_string(state, *arg)?)
                        }
                        _ => None,
                    };
                    let (payload, tag) = match &prompt {
                        Some(value) => (value.payload(), value.tag()),
                        None => (state.f64_type.const_float(0.0), tag_const(state, TAG_NONE)),
                    };
                    let ok_slot = entry_alloca(state, state.i32_type, "input_ok")?;
                    let line = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_input"),
                            &[payload.into(), tag.into(), ok_slot.into()],
                            "input_line",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_input returned void".to_owned())?
                        .into_float_value();
                    let ok = state
                        .builder
                        .build_load(state.i32_type, ok_slot, "input_ok_load")
                        .map_err(builder_error)?
                        .into_int_value();
                    let ok = state
                        .builder
                        .build_int_compare(
                            inkwell::IntPredicate::NE,
                            ok,
                            state.i32_type.const_zero(),
                            "input_has_line",
                        )
                        .map_err(builder_error)?;

                    let function = state
                        .builder
                        .get_insert_block()
                        .and_then(|block| block.get_parent())
                        .ok_or_else(|| "no current function for input()".to_owned())?;
                    let eof_bb = state.context.append_basic_block(function, "input_eof");
                    let done_bb = state.context.append_basic_block(function, "input_done");
                    state
                        .builder
                        .build_conditional_branch(ok, done_bb, eof_bb)
                        .map_err(builder_error)?;

                    state.builder.position_at_end(eof_bb);
                    if state.uses_exceptions {
                        let code = state.i32_type.const_int(EXC_CODE_EOF, false);
                        let instance = emit_construct_exception(state, scratch, code, &[])?;
                        // exception table id
                        let instance_id =
                            emit_id_index(state, instance.payload(), "input_eof_instance")?;
                        store_raised(state, code, instance_id)?;
                        emit_raise_transfer(state, scratch, &placeholder_instruction("CALL", 0))?;
                    } else {
                        // Nothing could catch it, so stop here.
                        state
                            .builder
                            .build_call(
                                state.exit_fn,
                                &[state.i32_type.const_int(1, false).into()],
                                "input_eof_exit",
                            )
                            .map_err(builder_error)?;
                        state.builder.build_unreachable().map_err(builder_error)?;
                    }

                    state.builder.position_at_end(done_bb);
                    RuntimeValue::new(line, tag_const(state, TAG_STRING))
                }
                // Attributes named at run time (`runtime/protocol.c`); a
                // literal name was lowered to an ordinary attribute access.
                ir::Builtin::GetAttr => {
                    if !(2..=3).contains(&bound.len()) {
                        return Err(format!("getattr takes two or three arguments, got {}", bound.len()));
                    }
                    let (object, name) = (bound[0].runtime, bound[1].runtime);
                    if has_getattr_override(state) {
                        let miss = match bound.get(2) {
                            Some(default) => AttributeMiss::Default(default.runtime),
                            None => AttributeMiss::Raise,
                        };
                        emit_lookup_with_getattr(state, scratch, object, name, miss)?
                    } else {
                    let fallback = bound.get(2).map(|arg| arg.runtime).unwrap_or_else(|| none_value(state));
                    let has_default = state.i32_type.const_int(u64::from(bound.len() == 3), false);
                    let tag_slot = entry_alloca(state, state.i32_type, "getattr_tag")?;
                    let payload = emit_attribute_call(state, scratch, "pyib_object_getattr", &[
                        object.payload().into(), object.tag().into(), name.payload().into(), name.tag().into(),
                        has_default.into(), fallback.payload().into(), fallback.tag().into(), tag_slot.into(),
                    ])?;
                    let tag = state.builder.build_load(state.i32_type, tag_slot, "getattr_tag_value")
                        .map_err(builder_error)?.into_int_value();
                    RuntimeValue::new(payload, tag)
                    }
                }
                ir::Builtin::SetAttr => {
                    if bound.len() != 3 {
                        return Err(format!("setattr takes three arguments, got {}", bound.len()));
                    }
                    // `setattr` is `type(obj).__setattr__(obj, name, value)`,
                    // so an override runs here too.
                    let (object, name, value) = (bound[0].runtime, bound[1].runtime, bound[2].runtime);
                    emit_attribute_store_protocol(state, scratch, tags.tag(args[0]), object, None, name, value, true)?;
                    none_value(state)
                }
                ir::Builtin::HasAttr => {
                    if bound.len() != 2 {
                        return Err(format!("hasattr takes two arguments, got {}", bound.len()));
                    }
                    let (object, name) = (bound[0].runtime, bound[1].runtime);
                    // The runtime answers an instance's own attributes and a
                    // builtin value's type; a method, property or class
                    // attribute named by a literal is the class's, so the
                    // classes that define one answer `True` by class id.
                    let classes = const_str_of(func, args[1])
                        .map(|literal| classes_defining(state, &literal))
                        .unwrap_or_default();
                    let override_getattr = has_getattr_override(state);
                    let fallback = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
                        if override_getattr {
                            return emit_lookup_with_getattr(state, unit, object, name, AttributeMiss::False);
                        }
                        let found = state.builder.build_call(state.rt.get("pyib_object_hasattr"), &[
                            object.payload().into(), object.tag().into(), name.payload().into(), name.tag().into(),
                        ], "hasattr").map_err(builder_error)?.try_as_basic_value().basic()
                            .ok_or("pyib_object_hasattr returned void")?.into_float_value();
                        Ok(RuntimeValue::new(found, tag_const(state, TAG_BOOL)))
                    };
                    if classes.is_empty() {
                        fallback(state, scratch)?
                    } else {
                        let is_object = emit_tag_in(state, object.tag(), &[TAG_OBJECT])?;
                        emit_branch_value(state, scratch, is_object, |state, unit| {
                            let class_id = crate::compiler::emit::objects::emit_object_class(state, unit, object)?;
                            let mut defines = state.context.bool_type().const_zero();
                            for class in &classes {
                                let same = state.builder.build_int_compare(inkwell::IntPredicate::EQ, class_id,
                                    state.i32_type.const_int(*class, false), "hasattr_class").map_err(builder_error)?;
                                defines = state.builder.build_or(defines, same, "hasattr_defines").map_err(builder_error)?;
                            }
                            emit_branch_value(state, unit, defines,
                                |state, _| Ok(RuntimeValue::new(state.f64_type.const_float(1.0), tag_const(state, TAG_BOOL))),
                                fallback)
                        }, fallback)?
                    }
                }
                ir::Builtin::Iter => {
                    let mut value = bound[0].runtime;
                    if let Some(list) = emit_dunder_iter_list(state, scratch, value)? {
                        value = list;
                    }
                    let list = emit_dynamic_iterable(state, scratch, value, "pyib_value_iter_list", None, None)?;
                    RuntimeValue::new(list, tag_const(state, TAG_LIST))
                }
                ir::Builtin::Hash => {
                    if bound.len() != 1 {
                        return Err(format!("hash() takes exactly one argument ({} given)", bound.len()));
                    }
                    let value = bound[0].runtime;
                    let hashed = emit_attribute_call(state, scratch, "pyib_value_hash", &[
                        value.payload().into(), value.tag().into(),
                    ])?;
                    RuntimeValue::new(hashed, tag_const(state, TAG_INT))
                }
                ir::Builtin::Id => {
                    if bound.len() != 1 {
                        return Err(format!("id() takes exactly one argument ({} given)", bound.len()));
                    }
                    let value = bound[0].runtime;
                    let id = state.builder.build_call(state.rt.get("pyib_value_id"), &[
                        value.payload().into(), value.tag().into(),
                    ], "value_id").map_err(builder_error)?.try_as_basic_value().basic()
                        .ok_or("pyib_value_id returned void")?.into_float_value();
                    RuntimeValue::new(id, tag_const(state, TAG_INT))
                }
                ir::Builtin::Object => {
                    if !bound.is_empty() {
                        return Err(format!("object() takes no arguments ({} given)", bound.len()));
                    }
                    let id = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_object_new"),
                            &[
                                state
                                    .i32_type
                                    .const_int(ir::builtin_types::BuiltinType::Object.index(), false)
                                    .into(),
                                state.i32_type.const_zero().into(),
                            ],
                            "object_new",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or("pyib_object_new returned void")?
                        .into_float_value();
                    RuntimeValue::new(id, tag_const(state, TAG_OBJECT))
                }
                // `slice(stop)`, `slice(start, stop)`, `slice(start, stop,
                // step)`: the slice object a subscript with that key would
                // hand `__getitem__` (DESIGN.md#slice-objects-and-run-time-keys).
                ir::Builtin::Slice => {
                    let none = none_value(state);
                    let bounds = match bound.as_slice() {
                        [stop] => [none, stop.runtime, none],
                        [start, stop] => [start.runtime, stop.runtime, none],
                        [start, stop, step] => [start.runtime, stop.runtime, step.runtime],
                        _ => return Err(format!("slice expected 1 to 3 arguments, got {}", bound.len())),
                    };
                    emit_slice_object(state, bounds.map(|value| (value, false)))?
                }
                ir::Builtin::IsSubclass => {
                    if bound.len() != 2 {
                        return Err(format!("issubclass takes two arguments, got {}", bound.len()));
                    }
                    let (cls, base) = (bound[0].runtime, bound[1].runtime);
                    let mut meta_cases: Vec<(u64, String)> = state
                        .classes
                        .values()
                        .filter_map(|ci| {
                            let meta = ci.metaclass.as_deref()?;
                            let target = state.resolve_member(meta, "__subclasscheck__", false)?;
                            Some((ci.index, target))
                        })
                        .collect();
                    meta_cases.sort_by_key(|(idx, _)| *idx);
                    if meta_cases.is_empty() {
                        let answer = emit_attribute_call(state, scratch, "pyib_issubclass", &[
                            cls.payload().into(), cls.tag().into(), base.payload().into(), base.tag().into(),
                        ])?;
                        RuntimeValue::new(answer, tag_const(state, TAG_BOOL))
                    } else {
                        let instruction = placeholder_instruction("CALL", 0);
                        let function = state
                            .builder
                            .get_insert_block()
                            .and_then(|b| b.get_parent())
                            .ok_or("missing function for __subclasscheck__")?;
                        let fallback_bb = state.context.append_basic_block(function, "issubclass_default");
                        let join_bb = state.context.append_basic_block(function, "issubclass_join");
                        let mut case_bbs = Vec::with_capacity(meta_cases.len());
                        let mut switch_cases = Vec::with_capacity(meta_cases.len());
                        for (idx, target) in &meta_cases {
                            let bb = state.context.append_basic_block(function, "subclasscheck_case");
                            case_bbs.push((bb, target.clone()));
                            switch_cases.push((*idx, bb));
                        }
                        crate::compiler::emit::protocol::emit_if_class_switch(
                            state,
                            base,
                            fallback_bb,
                            &switch_cases,
                        )?;
                        let mut incoming = Vec::with_capacity(case_bbs.len() + 1);
                        for (bb, target) in case_bbs {
                            state.builder.position_at_end(bb);
                            let res = emit_method_implementation(
                                state,
                                scratch,
                                &instruction,
                                &target,
                                &[bound[1].clone(), bound[0].clone()],
                                None,
                            )?;
                            emit_propagation_check(state, scratch, &instruction)?;
                            let bit = emit_truthy(
                                state,
                                scratch,
                                StackValueInfo {
                                    runtime: res,
                                    known_tag: None,
                                    known_string_id: None,
                                    known_argparser_id: None,
                                    known_global_name: None,
                                },
                            )?;
                            let as_f64 = state
                                .builder
                                .build_unsigned_int_to_float(bit, state.f64_type, "subclasscheck_bool")
                                .map_err(builder_error)?;
                            let end_bb = state.builder.get_insert_block().ok_or("missing block")?;
                            if end_bb.get_terminator().is_none() {
                                state.builder.build_unconditional_branch(join_bb).map_err(builder_error)?;
                                incoming.push((as_f64, end_bb));
                            }
                        }
                        state.builder.position_at_end(fallback_bb);
                        let answer = emit_attribute_call(state, scratch, "pyib_issubclass", &[
                            cls.payload().into(), cls.tag().into(), base.payload().into(), base.tag().into(),
                        ])?;
                        let fb_end = state.builder.get_insert_block().ok_or("missing block")?;
                        if fb_end.get_terminator().is_none() {
                            state.builder.build_unconditional_branch(join_bb).map_err(builder_error)?;
                            incoming.push((answer, fb_end));
                        }
                        state.builder.position_at_end(join_bb);
                        let phi = state.builder.build_phi(state.f64_type, "issubclass_phi").map_err(builder_error)?;
                        for (val, bb) in &incoming {
                            phi.add_incoming(&[(val, *bb)]);
                        }
                        RuntimeValue::new(phi.as_basic_value().into_float_value(), tag_const(state, TAG_BOOL))
                    }
                }
                // `type(v)`: the same class identity `v.__class__` reads.
                ir::Builtin::Type => {
                    let value = bound[0].runtime;
                    // An exception instance's type is its exception class, a
                    // TAG_EXC_CLASS value carrying the instance's class code.
                    let known = bound[0].known_tag.or_else(|| value.tag().get_zero_extended_constant());
                    let exception_class = |state: &mut CompilerState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
                        let code = emit_exception_code(state, value.payload())?;
                        let payload = state.builder.build_unsigned_int_to_float(code, state.f64_type, "type_of_exception")
                            .map_err(builder_error)?;
                        Ok(RuntimeValue::new(payload, tag_const(state, TAG_EXC_CLASS)))
                    };
                    if known == Some(TAG_EXCEPTION) {
                        exception_class(state)?
                    } else if known.is_none() && state.uses_exceptions {
                        let is_exception = emit_tag_in(state, value.tag(), &[TAG_EXCEPTION])?;
                        emit_branch_value(state, scratch, is_exception,
                            |state, _| exception_class(state),
                            |state, _| {
                                let class = state.builder.build_call(state.rt.get("pyib_instance_class"),
                                    &[value.payload().into(), value.tag().into()], "type_of")
                                    .map_err(builder_error)?.try_as_basic_value().basic()
                                    .ok_or("pyib_instance_class returned void")?.into_float_value();
                                Ok(RuntimeValue::new(class, tag_const(state, TAG_CLASS)))
                            })?
                    } else {
                    let class = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_instance_class"),
                            &[value.payload().into(), value.tag().into()],
                            "type_of",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or("pyib_instance_class returned void")?
                        .into_float_value();
                    RuntimeValue::new(class, tag_const(state, TAG_CLASS))
                    }
                }
                ir::Builtin::Next => {
                    crate::compiler::emit::generators::emit_next(
                        state,
                        scratch,
                        &placeholder_instruction("CALL", 0),
                        &bound,
                    )?
                }
            };
            // `str(n)` and the copy builtins allocate a fresh value; the rest
            // return a number or an existing id, which `track` ignores because
            // their `dst` is not among the temporaries the escape analysis
            // named.
            emit_propagation_check(state, scratch, &placeholder_instruction("CALL", 0))?;
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        // `xs[a:b]`. Step is always 1 and never omitted: `BINARY_SLICE` is the
        // two-bound form, and a third bound comes through `BUILD_SLICE`, which
        // the lowerer does not accept.
        ir::Inst::IndexTuple { dst, container, items, slices } => {
            let source = lookup(values, *container, &func.name)?;
            let lattice = tags.tag(*container);
            let receiver = tagged_by(source, tags, *container);
            let instance = crate::compiler::emit::ops::needs_instance_dunder(state, receiver, "__getitem__");
            if !instance && !matches!(lattice, ir::tags::Tag::Array | ir::tags::Tag::Top | ir::tags::Tag::Bottom) {
                return Err(format!(
                    "{}: indexing with a slice and another axis needs an ndarray",
                    func.name
                ));
            }
            let mut parts = Vec::with_capacity(items.len());
            for item in items {
                let value = lookup(values, *item, &func.name)?;
                refuse_bigint(state, value, "an index")?;
                parts.push(value);
            }
            // 0 an integer, 1 a slice, 2 an Ellipsis (see `Inst::IndexTuple`).
            let kinds = slices
                .iter()
                .enumerate()
                .map(|(axis, slice)| match (slice, &items[axis * 3..axis * 3 + 3]) {
                    (true, [a, b, c]) if a == b && b == c => 2u8,
                    (true, _) => 1,
                    (false, _) => 0,
                })
                .collect::<Vec<_>>();
            let instruction = placeholder_instruction("BINARY_SUBSCR", 0);
            let array_index = |state: &mut CompilerState<'ctx>, scratch: &mut UnitState<'ctx>| {
                if lattice == ir::tags::Tag::Array {
                    emit_numpy_scalar_index_guard(state, scratch, &instruction, source, false)?;
                }
                emit_array_index_parts(state, source, &parts, &kinds)
            };
            let result = if instance {
                // `t[0, 1:]` on an instance: `__getitem__` receives the tuple
                // CPython builds, a slice object at each sliced axis.
                if kinds.contains(&2) {
                    return Err(format!("{}: an Ellipsis index on an instance is not supported", func.name));
                }
                let key = allocate_list(state, scratch)?;
                for (axis, kind) in kinds.iter().enumerate() {
                    // An omitted bound is already a None value here.
                    let item = if *kind == 1 {
                        crate::compiler::emit::lists::emit_slice_object(state, [
                            (parts[axis * 3], false),
                            (parts[axis * 3 + 1], false),
                            (parts[axis * 3 + 2], false),
                        ])?
                    } else {
                        parts[axis * 3]
                    };
                    emit_list_append_value(state, scratch, RuntimeValue::new(key, tag_const(state, TAG_TUPLE)), item)?;
                }
                let key = tagged(RuntimeValue::new(key, tag_const(state, TAG_TUPLE)));
                crate::compiler::emit::ops::emit_instance_dunder(state, scratch, &instruction, receiver,
                    "__getitem__", &[key], "object is not subscriptable", |state, scratch| {
                        if lattice == ir::tags::Tag::Object {
                            state.builder.build_unreachable().map_err(builder_error)?;
                            return Ok(source);
                        }
                        array_index(state, scratch)
                    })?
            } else {
                array_index(state, scratch)?
            };
            values.insert(*dst, result);
        }
        ir::Inst::Slice {
            dst,
            container,
            start,
            end,
            step,
            start_none,
            end_none,
            step_none,
        } => {
            let source = lookup(values, *container, &func.name)?;
            let mut start_value = lookup(values, *start, &func.name)?;
            let mut end_value = lookup(values, *end, &func.name)?;
            let mut step_value = lookup(values, *step, &func.name)?;
            for bound in [start_value, end_value, step_value] {
                refuse_bigint(state, bound, "slice bounds")?;
            }
            let instruction = placeholder_instruction("BINARY_SLICE", 0);
            let flag = |omitted: &bool| state.i32_type.const_int(u64::from(*omitted), false);
            let mut start_none_val = flag(start_none);
            let mut end_none_val = flag(end_none);
            let mut step_none_val = flag(step_none);
            if !state.member_implementations("__index__", false).is_empty() {
                let mut coerce_bound = |val: &mut RuntimeValue<'ctx>,
                                        none_flag: &mut IntValue<'ctx>,
                                        omitted: bool,
                                        id: ir::ValueId|
                 -> Result<(), String> {
                    if !omitted
                        && matches!(
                            tags.tag(id),
                            ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom
                        )
                    {
                        let coerced = emit_value_index(state, scratch, &instruction, *val, true)?;
                        let is_none = emit_is_none(state, coerced)?;
                        *none_flag = state
                            .builder
                            .build_int_z_extend(is_none, state.i32_type, "slice_bound_none")
                            .map_err(builder_error)?;
                        *val = coerced;
                    }
                    Ok(())
                };
                coerce_bound(&mut start_value, &mut start_none_val, *start_none, *start)?;
                coerce_bound(&mut end_value, &mut end_none_val, *end_none, *end)?;
                coerce_bound(&mut step_value, &mut step_none_val, *step_none, *step)?;
            }
            // The same six operands `emit_binary_slice` builds. A stepped slice
            // reaches the identical helper -- what the emitter needs a slice
            // object for is only getting these values here.
            let operands = SliceOperands {
                start_val: start_value.payload(),
                start_none: start_none_val,
                end_val: end_value.payload(),
                end_none: end_none_val,
                step_val: step_value.payload(),
                step_none: step_none_val,
            };
            // Off the *lattice* tag rather than the runtime one: a value loaded
            // out of a local carries a tag the emitter only reads at runtime, so
            // the constant-tag check inside `emit_list_slice_operands` sees
            // nothing and the slice comes back a list. Which it did.
            //
            // A string is its own arm, not a list-shaped corner: routing one
            // into the list machinery read the list tables with a string id --
            // row 0's contents once a list existed, unmapped memory before
            // that. `pyib_str_slice` answers in characters, CPython's unit for
            // a string slice. An unsettled container (`Top`) reaches the same
            // helper through the runtime tag branch in `emit_list_slice_operands`.
            let lattice = tags.tag(*container);
            let sequence_slice = |state: &mut CompilerState<'ctx>, scratch: &mut UnitState<'ctx>| match lattice {
                ir::tags::Tag::Array => {
                    emit_array_slice(state, scratch, &instruction, source, operands)
                }
                ir::tags::Tag::Str => {
                    crate::compiler::emit::lists::emit_str_slice_operands(state, source, operands)
                }
                ir::tags::Tag::Top | ir::tags::Tag::Bottom if state.uses_arrays() => {
                    emit_untyped_slice(state, scratch, &instruction, source, operands)
                }
                lattice => {
                    // A settled kind the loaded tag hides: retag it so the
                    // constant-tag dispatch (protocol kinds included) sees it.
                    let source = match known_tag_of(lattice) {
                        Some(tag) => RuntimeValue::new(source.payload(), tag_const(state, tag)),
                        None => source,
                    };
                    emit_list_slice_operands(state, scratch, &instruction, source, operands)
                }
            };
            // `t[1:3]` on an instance: CPython hands `__getitem__` a slice
            // object, which here is a row of the three bounds wearing
            // `TAG_SLICE` (DESIGN.md#slice-objects-and-run-time-keys).
            let receiver = tagged_by(source, tags, *container);
            let result = if crate::compiler::emit::ops::needs_instance_dunder(state, receiver, "__getitem__") {
                let key = crate::compiler::emit::lists::emit_slice_object(state, [
                    (start_value, *start_none),
                    (end_value, *end_none),
                    (step_value, *step_none),
                ])?;
                let key = tagged(key);
                // A class without `__getitem__` -- a `list` subclass -- is
                // sliced as its base, which the sequence path's protocol arm
                // does for an instance.
                crate::compiler::emit::ops::emit_instance_dunder_or_base(state, scratch, &instruction, receiver,
                    "__getitem__", &[key], sequence_slice)?
            } else {
                sequence_slice(state, scratch)?
            };
            // A slice builds a fresh container, and `escape.rs` has always
            // called this site an allocation (`Inst::Slice => Some("slice")`),
            // so a site the analysis proved frame-local was simply never handed
            // to the region here. `xs[1:]` in a loop inside a function leaked
            // the whole result, 125 B/iter. An *array* slice is a view, which
            // owns no buffer: releasing one frees its descriptor only, and the
            // base is kept alive by `escape.rs`'s view-to-base edge.
            //
            // Only where the lattice settled the container on a sequence this
            // path really builds -- and a string does now too, so its fresh
            // heap string is tracked and released like any other. `Top` is
            // the one tag still excluded: an unsettled value sliced here
            // would reach the list machinery, and releasing what *that*
            // returns for a non-list would put row 0 of the list table on the
            // free list. Not tracking is always safe; this is that rule.
            if matches!(
                tags.tag(*container),
                ir::tags::Tag::List | ir::tags::Tag::Tuple | ir::tags::Tag::Array | ir::tags::Tag::Str
            ) {
                region.track(state, *dst, result)?;
            }
            values.insert(*dst, result);
        }
        // `os.sep`, `string.digits`, `os.environ`. Through the registry's own
        // dispatcher, so a constant is interned the same way and a value member
        // gets the table check it declares. It pushes, so the result comes back
        // off the scratch stack.
        ir::Inst::ModuleMember { dst, qualified, .. } => {
            let (module, member) = split_builtin_member(qualified);
            let instruction = placeholder_instruction("LOAD_ATTR", 0);
            emit_builtin_member(state, scratch, &instruction, module, member)?;
            let value = pop_value(state, scratch)?;
            values.insert(*dst, value);
        }
        ir::Inst::CallStdlib { dst, member, args, kwnames, .. } => {
            // `tagged_by` rather than `tagged`: a stdlib emitter often has to
            // know what it was handed. `csv.writer(f)` has to tell a file open
            // for writing from one open for reading, and the tag is the only
            // thing that says which -- both are files, and only one can be
            // written to.
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| lookup(values, *arg, &func.name).map(|value| tagged_by(value, tags, *arg)))
                .collect::<Result<Vec<_>, _>>()?;
            let instruction = placeholder_instruction("CALL", 0);
            if member != "builtins.repr" {
                for value in &bound { refuse_bigint(state, value.runtime, "standard-library argument conversion")?; }
            }
            let result = emit_builtin_call(state, scratch, &instruction, member, &bound, kwnames)?;
            // `ArgumentParser()` mints a registry index and hands it back as the
            // payload. Recorded against the value that built it, because that is
            // the name every later use resolves to.
            if let Some(id) = argparser_id(result) {
                argparsers.insert(*dst, id);
            }
            // A csv writer's delimiter is a compile-time constant read off the
            // `delimiter=` keyword, remembered here so the writer's `writerow`
            // uses the same one.
            if member == "csv.writer" || member == "csv.DictWriter" {
                let delimiter = csv_delimiter(state, &instruction, &bound, kwnames)?;
                csv_delimiters.insert(*dst, delimiter);
            }
            // A fresh NumPy result (`effects::numpy_fresh`) the escape analysis
            // proved frame-local. Anything else is not a temporary, and this
            // is a no-op for it.
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        // Nothing to emit: the binding was resolved at compile time, and what
        // the stack wants is the placeholder the `STORE_NAME` or `IMPORT_FROM`
        // after it consumes. Availability was settled by `can_emit`.
        ir::Inst::Import { dst, module, .. } => {
            let raw = state
                .builder
                .build_global_string_ptr(module, "import_mod_name")
                .map_err(builder_error)?
                .as_pointer_value();
            let str_id = state
                .builder
                .build_call(
                    state.rt.get("pyib_str_new"),
                    &[raw.into(), state.i32_type.const_int(module.len() as u64, false).into()],
                    "import_mod_str",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_str_new returned void".to_owned())?
                .into_float_value();
            values.insert(*dst, RuntimeValue::new(str_id, tag_const(state, TAG_MODULE)));
        }
        // A class is the one imported thing pyib can carry as a value, and
        // `class_values.py` is why it must: a name bound this way can be called.
        ir::Inst::ImportFrom { dst, offset, .. } => {
            let resolved = state
                .import_from_symbols
                .get(&(func.name.clone(), *offset))
                .map(|target| state.resolve_symbol_key(target));
            let value = match resolved.and_then(|key| state.classes.get(&key)) {
                Some(info) => RuntimeValue::new(
                    state.f64_type.const_float(info.index as f64),
                    tag_const(state, TAG_CLASS),
                ),
                None => RuntimeValue::new(
                    state.f64_type.const_float(0.0),
                    tag_const(state, TAG_FLOAT),
                ),
            };
            values.insert(*dst, value);
        }
        // The same helper `str()` reaches, which is what makes an f-string
        // substitution and an explicit `str(x)` render identically here as they
        // already do on the emitter's path.
        ir::Inst::FormatValue { dst, val, spec, conversion } => {
            let value = lookup(values, *val, &func.name)?;
            let value = tagged_by(value, tags, *val);
            let rendered = match spec {
                Some(spec) => {
                    let text = format_spec_text(func, *spec)
                        .ok_or_else(|| "computed f-string format spec reached codegen".to_owned())?;
                    emit_format_value(state, value, text, *conversion)?
                }
                None if *conversion == 2 => {
                    let id = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_repr_of"),
                            &[value.runtime.payload().into(), value.runtime.tag().into()],
                            "format_repr",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_repr_of returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(id, tag_const(state, TAG_STRING))
                }
                None => emit_to_string(state, value)?,
            };
            emit_propagation_check(state, scratch, &placeholder_instruction("FORMAT_VALUE", 0))?;
            region.track(state, *dst, rendered)?;
            values.insert(*dst, rendered);
        }
        ir::Inst::BuildString { dst, parts } => {
            let bound: Vec<StackValueInfo<'ctx>> = parts
                .iter()
                .map(|part| lookup(values, *part, &func.name).map(|v| tagged_by(v, tags, *part)))
                .collect::<Result<Vec<_>, _>>()?;
            let joined = emit_string_parts(state, bound)?;
            region.track(state, *dst, joined)?;
            values.insert(*dst, joined);
        }
        // The landing pad's body, minus the two things SSA removes: there is no
        // `sp` to rewind, and what the pad pushed is a block parameter now.
        // Nothing to release: the file was read in full at open. `False` is
        // what re-raises an exception from the body, and `can_emit` has checked
        // the manager really is a file.
        // `f(*xs)`. Nothing is bound positionally: the sequence goes over as
        // one value, and the callee either takes a sequence by design
        // (`os.path.join`) or takes nothing but `*args`.
        ir::Inst::CallStar { dst, callee, sequence } => {
            let packed = lookup(values, *sequence, &func.name)?;
            let instruction = placeholder_instruction("CALL_FUNCTION_EX", 0);
            let result = match callee {
                ir::StarCallee::Stdlib(_) => {
                    emit_path_join_sequence(state, scratch, packed)?
                }
                ir::StarCallee::Static(name)
                    if !star_takes_only_varargs(state, &resolve_ir_name(state, &scratch.module, name)) =>
                {
                    // Named or keyword-only parameters: the sequence is bound
                    // against the signature at run time, under the "*"
                    // marker `bind_call_arguments` reads -- the binding
                    // `f(*xs, **kw)` already takes.
                    let qualname = resolve_ir_name(state, &scratch.module, name);
                    let sequence = StackValueInfo { runtime: packed, known_tag: None, known_string_id: None,
                        known_argparser_id: None, known_global_name: None };
                    let star = ["*".to_owned()];
                    emit_direct_call(state, scratch, &instruction, &qualname, &[sequence], Some(&star))?
                }
                ir::StarCallee::Static(name) => {
                    let qualname = resolve_ir_name(state, &scratch.module, name);
                    let target = *state
                        .functions
                        .get(&qualname)
                        .ok_or_else(|| format!("IR star call target '{name}' is not compiled"))?;
                    let ret = state
                        .builder
                        .build_call(
                            target,
                            &[packed.payload().into(), packed.tag().into()],
                            "ir_call_ex",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| format!("{qualname} returned void"))?
                        .into_struct_value();
                    let value = state
                        .builder
                        .build_extract_value(ret, 0, "ir_call_ex_value")
                        .map_err(builder_error)?
                        .into_float_value();
                    let tag = state
                        .builder
                        .build_extract_value(ret, 1, "ir_call_ex_tag")
                        .map_err(builder_error)?
                        .into_int_value();
                    RuntimeValue::new(value, tag)
                }
            };
            // A callee that raised has to redirect here exactly as it would from
            // the emitter, as with any other call.
            emit_propagation_check(state, scratch, &instruction)?;
            values.insert(*dst, result);
        }
        ir::Inst::ContextExit { dst, manager } => {
            let value = lookup(values, *manager, &func.name)?;
            // Leaving the block normally: `manager.__exit__(None, None, None)`
            // for a class's instance; a file's own exit below otherwise.
            if matches!(tags.tag(*manager), ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                && !state.member_implementations("__exit__", false).is_empty()
            {
                let none = StackValueInfo { runtime: none_value(state), known_tag: Some(TAG_NONE),
                    known_string_id: None, known_argparser_id: None, known_global_name: None };
                let result = emit_context_protocol(state, scratch, "__exit__",
                    tagged_by(value, tags, *manager), &[none, none, none])?;
                values.insert(*dst, result);
                return Ok(());
            }
            // A read file's `__exit__` has nothing to do -- the contents were
            // slurped at `open` and no descriptor survived the call. A write
            // file's holds a live handle, and closing it is the whole reason
            // `with` is the idiom for writing: without this the bytes sit in
            // stdio's buffer and a read later in the same program sees an empty
            // file.
            if tags.tag(*manager) == ir::tags::Tag::WFile {
                state
                    .builder
                    .build_call(
                        state.rt.get("pyib_file_close"),
                        &[value.payload().into()],
                        "",
                    )
                    .map_err(builder_error)?;
            }
            values.insert(
                *dst,
                RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_BOOL)),
            );
        }
        ir::Inst::Catch { dst } => {
            values.insert(*dst, emit_catch_current(state)?);
        }
        ir::Inst::ExcPush { dst, exc } => {
            let exception = lookup(values, *exc, &func.name)?;
            values.insert(*dst, emit_push_exception(state, exception)?);
        }
        // A class is a compile-time code, and keeping it a *constant* matters
        // downstream: the message rendering asks whether the code is KeyError,
        // which only a constant can answer.
        ir::Inst::ExcClass { dst, name } => {
            let code = exception_class_code(state, &scratch.module, name)
                .ok_or_else(|| format!("'{name}' is not an exception class"))?;
            values.insert(
                *dst,
                RuntimeValue::new(
                    state.f64_type.const_float(code as f64),
                    tag_const(state, TAG_EXC_CLASS),
                ),
            );
        }
        ir::Inst::MakeExc { dst, cls, args } => {
            let class = lookup(values, *cls, &func.name)?;
            let code = exception_code_value(state, class.payload(), "exc_class_code")?;
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| lookup(values, *arg, &func.name).map(|v| tagged_by(v, tags, *arg)))
                .collect::<Result<Vec<_>, _>>()?;
            let instance = emit_construct_exception_kw(state, scratch, code, &bound, None)?;
            values.insert(*dst, instance);
        }
        ir::Inst::SetCause { exc, cause } => {
            let raised = tagged_by(lookup(values, *exc, &func.name)?, tags, *exc);
            let from = tagged_by(lookup(values, *cause, &func.name)?, tags, *cause);
            emit_set_cause(state, scratch, raised, from)?;
        }
        // Put it in flight and stop: the transfer is the terminator, which is
        // either a jump into the handler or `Propagate`.
        ir::Inst::Raise { exc } => {
            let raised = tagged_by(lookup(values, *exc, &func.name)?, tags, *exc);
            emit_raise_value(state, scratch, raised)?;
        }
        ir::Inst::Reraise => emit_reraise_current(state, scratch)?,
        ir::Inst::ExcMatches { dst, exc, cls } => {
            let exception = tagged_by(lookup(values, *exc, &func.name)?, tags, *exc);
            let class = tagged_by(lookup(values, *cls, &func.name)?, tags, *cls);
            let matched = emit_exc_match_info(state, scratch, exception, class)?;
            let as_float = state
                .builder
                .build_unsigned_int_to_float(matched, state.f64_type, "exc_matched_f64")
                .map_err(builder_error)?;
            values.insert(
                *dst,
                RuntimeValue::new(as_float, tag_const(state, TAG_BOOL)),
            );
        }
        ir::Inst::ExcHandled { previous } => {
            let previous = lookup(values, *previous, &func.name)?;
            store_exc_type(state, state.i32_type.const_zero())?;
            // The handler finished, and at the sites `handled_exceptions`
            // accepted that is where the instance dies -- DESIGN.md#memory's first
            // open leak. The set is a program *point* rather than a value,
            // because what the release names is the runtime's
            // currently-handled slot; the proof that nothing else names it is
            // in `escape.rs`.
            if released_exceptions.contains(&(block_id, inst_index)) {
                emit_release_handled_exception(state, previous)?;
            }
            emit_restore_exception(state, previous)?;
        }
    }
    Ok(())
}

/// Whether `f(*xs)` can hand the packed sequence straight to `qualname`: its
/// only parameter is `*args`, so the tuple *is* its argument list.
pub(super) fn star_takes_only_varargs(state: &CompilerState<'_>, qualname: &str) -> bool {
    state.function_params.get(qualname).is_some_and(Vec::is_empty)
        && state.function_varargs.contains_key(qualname)
        && !state.function_kwargs.contains_key(qualname)
}

