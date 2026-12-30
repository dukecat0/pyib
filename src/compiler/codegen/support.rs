use super::*;

/// Everything this codegen would refuse, checked before a single block is
/// appended.
///
/// Emission cannot be abandoned halfway: the blocks are already on the LLVM
/// function, and falling back would leave the emitter's own entry block behind
/// a half-built IR one. So every refusal is decided here, and `emit_func_from_ir`
/// only fails on what would be an outright bug.
pub(super) fn can_emit(
    state: &CompilerState<'_>,
    func: &ir::Func,
    module: &str,
    tags: &ir::tags::TagInfo,
    origins: &ir::origin::Origins,
    range_dsts: &HashSet<ir::ValueId>,
) -> Result<(), String> {
    // A generator body reaches its frame through the id it was called with, and
    // the layout it reads has to be the one the *call site* built -- which is
    // `state.generators`, filled from the bytecode before any of this. A unit the
    // IR calls a generator and that table does not is the two disagreeing, and
    // the body would read a frame nobody allocated.
    if func.is_generator && !state.generators.contains_key(&func.name) {
        return Err("a generator body with no frame layout".to_owned());
    }
    for (index, block) in func.blocks.iter().enumerate() {
        // A raise reaches its handler through `pyib_exc_type`, and that flag is
        // only tested in a program that uses exception constructs somewhere --
        // `uses_exceptions` is what gates every check the emitter emits. A
        // handler in a program without it would never be entered.
        if block.handler.is_some() && !state.uses_exceptions {
            return Err("a handler in a program with no exception constructs".to_owned());
        }
        for inst in &block.insts {
            match inst {
                // The emitter supports exactly two star-unpacked calls, and
                // `can_emit` has to agree with it rather than discover the
                // difference during emission.
                ir::Inst::CallStar { callee, .. } => match callee {
                    ir::StarCallee::Stdlib(member) if member == "os.path.join" => {}
                    ir::StarCallee::Stdlib(member) => {
                        return Err(format!("'{member}(*xs)' is not supported"));
                    }
                    ir::StarCallee::Static(name) => {
                        let qualname = resolve_ir_name(state, module, name);
                        if !state.function_params.contains_key(&qualname) {
                            return Err(format!("'{name}(*xs)' has no known signature"));
                        }
                    }
                },
                // pyib models no `__enter__`/`__exit__`, so its only context
                // manager is a file -- what `BEFORE_WITH` checks in the emitter.
                // The lowerer runs before the lattice, so the check lands here,
                // on the tag `Path.open()` carries.
                ir::Inst::ContextExit { manager, .. } => {
                    // Both file tags: a read file's `__exit__` has nothing to
                    // release, a write file's closes the handle, and `with` is
                    // the one place the two are treated alike.
                    let instance = matches!(tags.tag(*manager),
                        ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                        && !state.member_implementations("__exit__", false).is_empty();
                    if !instance && !matches!(
                        tags.tag(*manager),
                        ir::tags::Tag::File | ir::tags::Tag::WFile
                    ) {
                        return Err(format!(
                            "`with` on a {:?}, which has no __exit__",
                            tags.tag(*manager)
                        ));
                    }
                }
                // The class code is assigned over the whole compile, and a name
                // that reaches none is a compile error rather than a fallback --
                // so it is decided here, before a block is appended.
                ir::Inst::ExcClass { name, .. } => {
                    if exception_class_code(state, module, name).is_none() {
                        return Err(format!("'{name}' is not an exception class here"));
                    }
                }
                // A range carries start, end and step in a row of the range table, and its
// payload is that row's id -- so `GetIter` reads them back out wherever the
// value arrived from, and a loop over `nums = range(2, 10, 3)` counts the
// real numbers even when the range crossed an edge to get there. The
// refusal below is the gate that used to stand in for the missing bounds:
// a range that crossed an edge carried only its stop, and iterating it
// silently started at zero with a step of one, so `range(2, 10, 3)` would
// iterate the wrong numbers rather than fail. The table is what replaced
// the need for that gate, and the refusal is kept for the one shape that
// still has no row to read -- a value tagged a range that no `MakeRange`
// minted. It cannot be reached, because `MakeRange` is the sole producer
// of `Range` tags and it mints a row for every value it tags; if a future
// path ever produces one without, refusing is still cheaper than iterating
// a half-represented range.
ir::Inst::GetIter { iterable, .. } => {
    if tags.tag(*iterable) == ir::tags::Tag::Range
        && !has_range_row(range_dsts, func, origins, *iterable)
    {
        return Err("a range whose bounds were built elsewhere".to_owned());
    }
}
                ir::Inst::CallMethod { name, args, kwnames, .. }
                    if is_attribute_store_call(name, args.len(), kwnames.len()) => {}
                ir::Inst::CallMethod { obj, name, args, .. }
                    if name == "__new__" && tags.tag(*obj) == ir::tags::Tag::BuiltinType && !args.is_empty() => {}
                ir::Inst::CallMethod { obj, name, args, .. }
                    if name == "register" && tags.tag(*obj) == ir::tags::Tag::Class && args.len() == 1 => {}
                ir::Inst::CallMethod { obj, name, args, .. }
                    if name == "__init__" && tags.tag(*obj) == ir::tags::Tag::ExcClass && !args.is_empty() => {}
                ir::Inst::CallMethod { obj, name, args, kwnames, .. }
                    if is_context_call(name, args.len(), kwnames.len()) && tags.tag(*obj) != ir::tags::Tag::Object => {
                    if !matches!(tags.tag(*obj), ir::tags::Tag::File | ir::tags::Tag::WFile
                        | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                    {
                        return Err(format!("`with` on a {:?}, which has no {name}", tags.tag(*obj)));
                    }
                }
                ir::Inst::CallMethod { name, args, kwnames, .. }
                    if name == "__await__" && args.is_empty() && kwnames.is_empty() => {}
                ir::Inst::CallMethod { obj, name, args, kwnames, .. } => {
                    if matches!(tags.tag(*obj), ir::tags::Tag::Tuple | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                        && ((matches!(name.as_str(), "count" | "index") && has_namedtuple_field(state, name))
                            || name == "__init__" && state.classes.values().any(|info| info.native_tuple_fields.is_some())) {
                        return Err("NamedTuple field calls, shadowed tuple methods, and explicit initialization are not supported".to_owned());
                    }
                    if name.starts_with("$pyib$set$") || name.starts_with("$pyib$del$") {
                        let count = usize::from(name.starts_with("$pyib$set$"));
                        if args.len() != count || !kwnames.is_empty() ||
                            !(tags.tag(*obj).could_be_object() || tags.tag(*obj) == ir::tags::Tag::Tuple) {
                            return Err("invalid property assignment receiver or arguments".to_owned());
                        }
                        continue;
                    }
                    // `format` substitutes into a template that has to be a
                    // compile-time constant, and validates the whole template
                    // -- the placeholder count, the refusal of positional
                    // `{0}` and named `{name}` -- with the same checker the
                    // emitter uses. Both are `emit_string_format`'s errors,
                    // which on this path would be fatal rather than a
                    // fallback.
                    if matches!(method_kind(state, tags.tag(*obj), name), Some(BuiltinMethod::Format))
                    {
                        let template = block.insts.iter().find_map(|earlier| {
                            match earlier {
                                ir::Inst::Const { dst, value: ir::Const::Str(text) }
                                    if dst == obj =>
                                {
                                    Some(text.as_str())
                                }
                                _ => None,
                            }
                        });
                        let Some(template_text) = template else {
                            return Err("format on a template that is not a constant".to_owned());
                        };
                        check_format_template(template_text, args.len())?;
                    }
                    // A settled tag wins over the user-method rules, which is
                    // the order `emit_load_attr` uses -- and it has to be: a
                    // known string receiver settles `count` and `index`, which
                    // would otherwise fall through and index the *list* tables
                    // with a string id.
                    // An argparser's methods are emitted from a compile-time
                    // registry indexed by the parser's *id*, not from its tag,
                    // and the id is minted where the parser is built. So the
                    // question is not what the receiver's payload holds -- by
                    // the time `parser = ArgumentParser()` has been through a
                    // global it is a memory read -- but which definition the
                    // receiver names, which is what `origins` answers.
                    if tags.tag(*obj) == ir::tags::Tag::Argparser
                        && !origins
                            .of(*obj)
                            .is_some_and(|origin| builds_argparser(func, origin, index))
                    {
                        return Err(format!("'{name}' on an argparser built somewhere unsettled"));
                    }
                    if untyped_array_method(state, tags.tag(*obj), name) {
                        continue;
                    }
                    if let Some(kind) = method_kind(state, tags.tag(*obj), name) {
                        // Only a user method reaches `bind_call_arguments`; a
                        // builtin method's emitter takes its arguments
                        // positionally and would drop the names silently. The
                        // one exception is a path method, whose helper reads the
                        // names itself -- `mkdir(parents=True, exist_ok=True)`
                        // *only* takes them that way.
                        if !kwnames.is_empty()
                            && !(matches!(kind, BuiltinMethod::Str)
                                && string_keywords_supported(name, args.len(), kwnames))
                            // `move_to_end(key, last=False)`, `popitem(last=False)`:
                            // the one keyword is the next positional slot.
                            && !(matches!(kind, BuiltinMethod::Dict)
                                && matches!(name.as_str(), "move_to_end" | "popitem")
                                && kwnames.len() == 1
                                && kwnames[0] == "last")
                            && !matches!(
                                kind,
                                BuiltinMethod::Path
                                    | BuiltinMethod::Bytes
                                    | BuiltinMethod::Array
                                    | BuiltinMethod::Argparser
                                    | BuiltinMethod::Widget
                                    | BuiltinMethod::Var
                                    | BuiltinMethod::Image
                            )
                        {
                            return Err(format!("'{name}' is a builtin method with keywords"));
                        }
                        continue;
                    }
                    if dict_base_method(state, tags.tag(*obj), name)
                        || list_base_method(state, tags.tag(*obj), name)
                        || name == "__delitem__"
                        || (name == "fromkeys" && class_ref_name(func, *obj).as_deref() == Some("$builtins:dict")) {
                        continue;
                    }
                    if !state.uses_objects() || !state.is_method_name(name) {
                        return Err(format!("'{name}' is not a method of any class here"));
                    }
                    if state.runtime_method_names.contains(name) && matches!(tags.tag(*obj),
                        ir::tags::Tag::Class | ir::tags::Tag::Object | ir::tags::Tag::Tuple | ir::tags::Tag::Enum |
                        ir::tags::Tag::Top | ir::tags::Tag::Bottom) { continue; }

                    // A *class* is a legitimate receiver for the two members
                    // that do not take an instance: `C.s()` on a static method
                    // and `C.m()` on a classmethod are the ordinary spellings.
                    // Everything else on a class receiver is an unbound method
                    // call, which pyib does not model.
                    let binding = state
                        .member_binding(name)
                        .map_err(|msg| format!("{msg}"))?;
                    let class_receiver = tags.tag(*obj) == ir::tags::Tag::Class
                        && (matches!(binding, MemberBinding::Static | MemberBinding::Class)
                            || class_ref_name(func, *obj).is_some() && state.symbols.is_opaque_method(name));
                    if tags.tag(*obj) == ir::tags::Tag::Enum {
                        let is_enum_method = state.classes.iter().any(|(cls, info)| {
                            info.enum_kind.is_some()
                                && state.resolve_member(cls, name, false).is_some()
                        });
                        if is_enum_method {
                            continue;
                        }
                        return Err(format!(
                            "'{name}' on a receiver inferred as {:?}",
                            tags.tag(*obj)
                        ));
                    }
                    if !class_receiver
                        && !tags.tag(*obj).could_be_object()
                        && tags.tag(*obj) != ir::tags::Tag::Tuple
                        && !(tags.tag(*obj) == ir::tags::Tag::Exception
                            && state.exc_classes.has_member_classes())
                    {
                        return Err(format!(
                            "'{name}' on a receiver inferred as {:?}",
                            tags.tag(*obj)
                        ));
                    }
                }
                ir::Inst::Construct { class, .. } => {
                    let qualname = resolve_ir_name(state, module, class);
                    if !state.classes.contains_key(&qualname) {
                        return Err(format!("'{class}' is not a class this program defines"));
                    }
                    if let Some(info) = state.classes.get(&qualname) {
                        if info.enum_kind.is_some()
                            && (info.methods.contains_key("_missing_")
                                || info.unsupported.contains("_missing_"))
                        {
                            return Err(format!(
                                "enum '{}' defines '_missing_', which pyib cannot model (lookup would call it)"
                            , class));
                        }
                    }
                }
                ir::Inst::CallStatic { func: callee, .. } => {
                    let qualname = resolve_ir_name(state, module, callee);
                    // Arguments that cannot bind are emitted as the TypeError
                    // CPython raises when the call runs (`call_bind_error`).
                    if qualname == "enum:Enum"
                        || qualname.ends_with(":Enum")
                        || qualname.ends_with(".Enum")
                        || callee == "Enum"
                    {
                        return Err("functional enum creation is not supported (use class syntax)".to_owned());
                    }
                    if !state.functions.contains_key(&qualname) {
                        return Err(format!("call target '{callee}' is not a compiled unit"));
                    }
                    // A generator is *built* rather than called, and the lowerer
                    // says so with `MakeGenerator`. One reaching here means the
                    // two disagree about which units are generators.
                    if state.generators.contains_key(&qualname) {
                        return Err(format!("'{callee}' is a generator lowered as a call"));
                    }
                }
                // A class carried as a value resolves the same way `Construct`
                // does; a name that reaches no class here is a compile error the
                // emitter would also raise, so it has to refuse rather than emit.
                ir::Inst::ClassRef { name, .. } => {
                    if ir::builtin_types::BuiltinType::from_ref(name).is_some() {
                        continue;
                    }
                    let qualname = resolve_ir_name(state, module, name);
                    if !state.classes.contains_key(&qualname) {
                        return Err(format!("'{name}' is not a class this program defines"));
                    }
                }
                // The same three questions codegen asks, asked where refusing
                // is still an option: is this a method of a class, does that
                // class have a base, and does any base define the member.
                // `C.name(obj, ...)`: `C`'s own implementation, or the one it
                // inherits, has to be a compiled method.
                ir::Inst::CallSuper { name, class: Some(class), args, kwnames, .. } => {
                    let qualname = resolve_ir_name(state, module, class);
                    if name == "register"
                        && args.is_empty()
                        && kwnames.is_empty()
                        && state.classes.contains_key(&qualname)
                        && state.resolve_member(&qualname, "register", false).is_none()
                    {
                        continue;
                    }
                    match state.resolve_member(&qualname, name, false) {
                        Some(target) if state.functions.contains_key(&target) => {}
                        Some(target) => {
                            return Err(format!("'{class}.{name}' resolves to '{target}', which is not compiled"));
                        }
                        None => return Err(format!("'{class}.{name}(...)': '{class}' has no method '{name}'")),
                    }
                }
                ir::Inst::CallSuper { name, args, kwnames, .. }
                    if raw_super_setattr(state, func, name, args.len(), kwnames.len()) => {}
                ir::Inst::CallSuper { name, .. } => {
                    let Some(class) = func.name.rsplit_once('.').map(|(class, _)| class) else {
                        return Err(format!("super().{name}() outside a method"));
                    };
                    let Some(info) = state.classes.get(class) else {
                        return Err(format!("super() in '{class}', which is not a class here"));
                    };
                    let targets = state.super_targets(class, name);
                    if info.bases.is_empty() && targets.is_empty() && name != "__init_subclass__" && name != "__new__" {
                        return Err(format!("super() in '{class}', which has no base class"));
                    }
                    if state.runtime_method_names.contains(name) { continue; }
                    // `dict.__init__` of a dict subclass fills its base dict.
                    if (info.dict_base || info.list_base) && name == "__init__" { continue; }
                    if matches!(name.as_str(), "__init_subclass__" | "__new__") && targets.is_empty() { continue; }
                    if builtin_base_super(info, name).is_some()
                        && targets.is_empty()
                    {
                        continue;
                    }
                    if targets.is_empty() {
                        return Err(format!("super().{name}(): no base of '{class}' defines it"));
                    }
                }
                ir::Inst::CallValue { callee, kwnames, .. } => {
                    // A value callee dispatches at runtime, and every shape
                    // that dispatch has an arm for is allowed through here. A
                    // callee the lattice *settled* as something that is not
                    // callable at all -- a string, a list -- is a trap in the
                    // emitter, in a module body a compile error, so refusing
                    // here sends the unit back to that exact behaviour rather
                    // than inventing a third.
                    match tags.tag(*callee) {
                        ir::tags::Tag::NumpyDtype => {}
                        ir::tags::Tag::Class | ir::tags::Tag::BuiltinType => {}
                        ir::tags::Tag::ExcClass => {}
                        // A function held as a value, dispatched by a switch
                        // over the program's functions.
                        ir::tags::Tag::Function => {}
                        // A closure: the same switch, with the cells handed
                        // over beside it.
                        ir::tags::Tag::Closure => {}
                        // Unsettled, from either end of the lattice: `Top`
                        // because two paths disagreed about it, `Bottom`
                        // because nothing ever widened it -- which is what a
                        // value read out of a cell looks like, and so what
                        // every decorator looks like. Emission dispatches on
                        // the tag the value carries, so what this needs is that
                        // the program has something such a tag could name.
                        ir::tags::Tag::Top | ir::tags::Tag::Bottom
                            if !state.classes.is_empty()
                                || !state.function_indices.is_empty()
                                || kwnames.is_empty() => {}
                        // An instance whose class defines `__call__`. Settled
                        // as an object here, so there is nothing to dispatch on
                        // -- the call is `obj.__call__(...)` and goes straight
                        // to the method.
                        ir::tags::Tag::Object
                            if !state
                                .member_implementations("__call__", false)
                                .is_empty() => {}
                        other => {
                            return Err(format!("calling a value inferred as {other:?}"));
                        }
                    }
                    // Native functions, closures, instances and classes bind
                    // keyword names at their concrete dispatch arm.
                    if !kwnames.is_empty() && !matches!(tags.tag(*callee), ir::tags::Tag::Class
                        | ir::tags::Tag::Function | ir::tags::Tag::Closure | ir::tags::Tag::Object
                        | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                        && !(tags.tag(*callee) == ir::tags::Tag::ExcClass
                            && state.exc_classes.has_member_classes())
                    {
                        return Err("keywords on a value callee that is not a class".to_owned());
                    }
                }
                // A global only has storage if `collect_module_globals` gave it
                // any -- functions, classes and imported names are deliberately
                // excluded, because they resolve at their load site instead.
                // The emitter falls through to a local alloca for those; the IR
                // has no such fallback, so the unit goes back to the emitter.
                ir::Inst::LoadGlobal { name, .. } => {
                    let key = resolve_ir_name(state, module, name);
                    if key == "enum:Enum" || key.ends_with(":Enum") || key.ends_with(".Enum") {
                        return Err("functional enum creation is not supported (use class syntax)".to_owned());
                    }
                    if !state.module_globals.contains_key(&key) {
                        return Err(format!("'{name}' has no module-global storage"));
                    }
                }
                // A *store* with no storage is a `def` or a class binding its
                // own name, which codegen drops -- see the arm that does it. A
                // load of the same name would be a genuine gap, which is why
                // only the load arm above refuses.
                ir::Inst::StoreGlobal { .. } => {}
                // Attributes reach the *instance* path, which traps at runtime
                // on a receiver that is not an object. Nothing here can confirm
                // one -- `self` is a parameter, so it arrives as `Top` -- but the
                // lattice can rule one out, and a receiver known to be a string
                // or a list must not get that far.
                ir::Inst::GetAttr { obj, name, .. } | ir::Inst::SetAttr { obj, name, .. } => {
                    let receiver = tags.tag(*obj);
                    let is_read = matches!(inst, ir::Inst::GetAttr { .. });
                    if !is_read && receiver == ir::tags::Tag::Class && state.runtime_method_names.contains(name) { continue; }
                    if receiver == ir::tags::Tag::Tuple && is_read && state.is_method_name(name)
                        && !state.is_property_name(name) && !has_namedtuple_field(state, name) {
                        return Err("bound NamedTuple method values are not supported".to_owned());
                    }
                    if receiver == ir::tags::Tag::Tuple && state.classes.values().any(|info| info.native_tuple_fields.is_some()) {
                        continue;
                    }
                    if matches!(receiver, ir::tags::Tag::Top | ir::tags::Tag::Bottom) && has_namedtuple_field(state, name) {
                        continue;
                    }
                    if native_class_attribute(state, receiver, name) && is_read {
                        continue;
                    }
                    if name == "__class__" && is_read && matches!(receiver, ir::tags::Tag::Top | ir::tags::Tag::Bottom) {
                        return Err("ambiguous native __class__ attribute and user descriptor".to_owned());
                    }
                    if receiver == ir::tags::Tag::BuiltinType {
                        if is_read && builtin_type_attribute(name).is_some() {
                            continue;
                        }
                        return Err(format!("unsupported built-in type attribute '{name}'"));
                    }
                    if matches!(receiver, ir::tags::Tag::Class | ir::tags::Tag::ExcClass | ir::tags::Tag::Function | ir::tags::Tag::Closure)
                        && is_read
                        && builtin_type_attribute(name).is_some()
                    {
                        continue;
                    }
                    // A builtin's attributes live in that builtin's own tables
                    // -- an exception's in the exception tables, a path's in its
                    // string id -- nowhere near an attribute storage. Read through
                    // the emitter that owns them; never written, which is what
                    // the emitter refuses too.
                    if ir::builtins::attribute_of(receiver, name).is_some() {
                        if is_read {
                            continue;
                        }
                        return Err(format!("'{name}' on a {receiver:?} cannot be assigned"));
                    }
                    if receiver == ir::tags::Tag::Exception
                        && ((is_read && name == "__class__")
                            || (state.exc_classes.has_member_classes()
                                && (!state.is_property_name(name) || is_read)
                                && state.unsupported_member(name).is_none()))
                    {
                        continue;
                    }
                    // A settled builtin receiver that has no such member at all.
                    if ir::builtins::type_of(receiver).is_some() {
                        return Err(format!("'{name}' on a {receiver:?}"));
                    }
                    // Unsettled, and some builtin in this program claims the
                    // name. This is where the lattice's whole-program join is
                    // weaker than the emitter's flow-sensitive tag -- at module
                    // level `except E as e` also stores `None` to `e` in its
                    // cleanup, so the join is `Top` where the emitter knows
                    // `Exception`.
                    //
                    // Guessing either way would be a wrong answer rather than a
                    // slow one, but there is a third option for a *read*: the
                    // emitter, in this same position, dispatches on the tag at
                    // runtime. Routing to that helper cannot make the two paths
                    // disagree, because it is the same helper -- so the refusal
                    // is only needed where the helper has no arm, which is
                    // everything but a Path.
                    //
                    // A *write* needs no such arm: `emit_store_attr` assumes an
                    // instance whenever the tag is unknown, so the emitter, on
                    // this same receiver, already writes the attribute storage.
                    // Refusing here only sends the unit back to that identical
                    // code. It inherits the assumption warts and all -- a Path
                    // reaching it writes the object tables with a string id --
                    // but that is the emitter's bug to fix in one place, not a
                    // reason for the two paths to differ.
                    if let Some(claimed) = ambiguous_builtin_member(state, name) {
                        if is_read && !dynamic_attr_covers(claimed) {
                            return Err(format!("'{name}' read on a receiver that may be a {claimed:?}"));
                        }
                    }
                    // Stage 0/1 of `DESIGN.md#enums` — a class-level constant (`class C: RED = 1`)
                    // or an enum member (`class Color(Enum): RED = 1`) is reachable
                    // on a `Class` receiver and, via fallback, on an instance.
                    // The `Class` tag is not `could_be_object`, so the check below
                    // would refuse it. Allow it here when the name is known to be
                    // a class const or an enum member somewhere; codegen will trap
                    // if the concrete class at runtime has no such member.
                    if matches!(
                        receiver,
                        ir::tags::Tag::Class | ir::tags::Tag::Top | ir::tags::Tag::Bottom
                    ) && (state.has_class_const(name)
                        || state.has_enum_member(name)
                        || (matches!(name.as_str(), "__members__" | "__abstractmethods__")
                            && (state.has_enums() || name == "__abstractmethods__"))
                        || state.classes.values().any(|info| info.metaclass.is_some())
                        || (matches!(name.as_str(), "name" | "value")
                            && state.has_enums()
                            && state.enum_attr_unambiguous(name))) {
                        // For a write, the emitter still refuses `C.ATTR = value`
                        // (a `STORE_ATTR` on a `Class`), because a folded constant
                        // has no storage to mutate. Keep the read path only.
                        if is_read {
                            continue;
                        }
                    }
                    if receiver == ir::tags::Tag::Enum {
                        if matches!(name.as_str(), "name" | "value") {
                            if is_read {
                                continue;
                            }
                            return Err(format!("'{name}' on a {receiver:?} cannot be assigned"));
                        }
                        let is_enum_property = state.classes.iter().any(|(cls, info)| {
                            info.enum_kind.is_some()
                                && state.resolve_member(cls, name, true).is_some()
                        });
                        if is_enum_property {
                            if is_read {
                                continue;
                            }
                            return Err(format!("'{name}' is a @property, which cannot be assigned"));
                        }
                        return Err(format!("'{name}' on a {receiver:?}"));
                    }
                    // An array attribute on a receiver the lattice could not
                    // type: emission tests the runtime tag (see
                    // `emit_untyped_array_attribute`).
                    if is_read && matches!(receiver, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                        && state.uses_arrays()
                        && ir::builtins::attribute_of(ir::tags::Tag::Array, name).is_some()
                        && ambiguous_builtin_member(state, name).is_none()
                    {
                        continue;
                    }
                    // A function attribute (`wrapper.calls`): emission tests
                    // the runtime tag and reads the function-attribute table.
                    if matches!(receiver, ir::tags::Tag::Function | ir::tags::Tag::Closure) {
                        continue;
                    }
                    if matches!(receiver, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                        && (!is_read || state.runtime_method_names.contains(name.as_str()))
                    {
                        if !state.uses_objects() { continue; }
                    }
                    if is_read && untyped_slice_attribute(state, receiver, name) {
                        continue;
                    }
                    if is_read && (receiver == ir::tags::Tag::Memoryview || name == "__name__") {
                        continue;
                    }
                    if !state.uses_objects() {
                        return Err(format!("'{name}' on a program with no classes"));
                    }
                    if !receiver.could_be_object() {
                        return Err(format!("'{name}' on a receiver inferred as {receiver:?}"));
                    }
                    // A `@property` read looks exactly like a data load and
                    // *runs a body*, so it is emitted as the call it is rather
                    // than sent to the attribute storage, where it would find no
                    // slot and trap. Only a *read*: the emitter refuses
                    // assigning to one, and so does this.
                    if state.is_property_name(name) && !is_read {
                        return Err(format!("'{name}' is a @property, which cannot be assigned"));
                    }
                    if let Some(class_name) = state.unsupported_member(name) {
                        return Err(format!("'{class_name}.{name}' is not a plain attribute"));
                    }
                }
                // The registry's own refusals -- an unavailable member, a wrong
                // arity, a table the program did not switch on -- asked here,
                // because reaching them at emission would be past the point of
                // no return where the emitter would still have fallen back.
                ir::Inst::ModuleMember { qualified, .. } => {
                    check_member(state, qualified, None, &[])?;
                }
                ir::Inst::CallStdlib { member, args, kwnames, .. } => {
                    check_member(state, member, Some(args.len()), kwnames)?;
                }
                // A module pyib cannot build binds nothing, and reading one of
                // its names traps where it is used -- that much the emitter
                // does too. A module it has never heard of is a compile error
                // there, and this has to *refuse* rather than reproduce it: a
                // failure here is fatal, while the same failure on the emitter's
                // path leaves a non-`__main__` module droppable.
                ir::Inst::Import { module, offset, .. } => {
                    let source = import_source(state, &func.name, module, *offset);
                    if !state.unavailable_modules.contains(&source)
                        && !state.known_modules.contains(&source)
                    {
                        return Err(format!("'{source}' is not a module pyib can build"));
                    }
                }
                // Check formatting before emission so unsupported conversions
                // and specs can still make an imported module unavailable.
                ir::Inst::FormatValue { val, spec, conversion, .. } => {
                    if *conversion > 2 {
                        return Err("f-string !a conversion is not supported".to_owned());
                    }
                    let spec_text = match spec {
                        Some(id) => Some(format_spec_text(func, *id).ok_or_else(|| {
                            "computed f-string format spec is not supported".to_owned()
                        })?),
                        None => None,
                    };
                    if let Some(text) = spec_text {
                        validate_fstring_spec(text)?;
                    } else if *conversion == 2 {
                        // repr() is defined for containers and runtime-tagged
                        // values, so no compile-time str() gate is needed.
                    } else if !can_stringify(state, tags.tag(*val)) {
                        return Err(format!("str() of a {:?}", tags.tag(*val)));
                    }
                }
                ir::Inst::BuildString { parts, .. } => {
                    for part in parts {
                        if !can_stringify(state, tags.tag(*part)) {
                            return Err(format!("an f-string part inferred as {:?}", tags.tag(*part)));
                        }
                    }
                }
                ir::Inst::CallBuiltin { builtin, args, .. } => {
                    // `print` is variadic; the rest take exactly one argument.
                    // Checked here rather than at emission because a wrong
                    // arity has to fall back, and by then the blocks are built.
                    // `exit` takes a status or nothing, and the emitter refuses
                    // more than one, so this refuses the same shape.
                    if matches!(builtin, ir::Builtin::Exit) && args.len() > 1 {
                        return Err(format!(
                            "exit takes at most one argument, got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Bytes | ir::Builtin::Bytearray) && args.len() > 1 {
                        return Err(format!(
                            "bytes() takes at most one argument here (no encoding form), got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Globals) && !args.is_empty() {
                        return Err(format!("globals() takes no arguments ({} given)", args.len()));
                    }
                    if matches!(builtin, ir::Builtin::Memoryview) && args.len() != 1 {
                        return Err(format!(
                            "memoryview() takes exactly one argument ({} given)",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Dict) && args.len() > 1 {
                        return Err(format!(
                            "dict takes at most one positional argument, got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Tuple) && args.len() > 1 {
                        return Err(format!("tuple takes at most one argument, got {}", args.len()));
                    }
                    // `input()` takes a prompt or nothing, like `exit` takes a
                    // status or nothing.
                    if matches!(builtin, ir::Builtin::Input) && args.len() > 1 {
                        return Err(format!(
                            "input takes at most one argument, got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Next) && !(1..=2).contains(&args.len()) {
                        return Err(format!(
                            "next expected 1 or 2 arguments, got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Next)
                        && !matches!(
                            tags.tag(args[0]),
                            ir::tags::Tag::Generator
                                | ir::tags::Tag::Top
                                | ir::tags::Tag::Bottom
                        )
                    {
                        return Err(format!("next() of a {:?}", tags.tag(args[0])));
                    }
                    if matches!(builtin, ir::Builtin::Round) && !(1..=2).contains(&args.len()) {
                        return Err(format!(
                            "round takes one or two arguments, got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Int) && !(1..=2).contains(&args.len()) {
                        return Err(format!(
                            "int takes one or two arguments, got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Pow) && !(2..=3).contains(&args.len()) {
                        return Err(format!(
                            "pow takes two or three arguments, got {}",
                            args.len()
                        ));
                    }
                    if matches!(
                        builtin,
                        ir::Builtin::DivMod | ir::Builtin::Zip | ir::Builtin::Map
                    ) && args.len() != 2
                    {
                        return Err(format!(
                            "{} takes two arguments, got {}",
                            builtin.name(),
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::IsInstance) && args.len() != 2 {
                        return Err(format!(
                            "isinstance takes two arguments, got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Complex) && args.len() != 2 {
                        return Err(format!(
                            "complex() takes two arguments, got {}",
                            args.len()
                        ));
                    }
                    // `min`/`max` take a sequence or two or more values, and the
                    // two forms emit differently (`emit_pair_min_max` vs
                    // `emit_list_min_max`), so the arity is checked and then
                    // branched on at emission.
                    if matches!(builtin, ir::Builtin::Min | ir::Builtin::Max) && args.is_empty() {
                        return Err(format!(
                            "{} expected at least 1 argument, got 0",
                            builtin.name(),
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Object) && !args.is_empty() {
                        return Err(format!(
                            "object() takes no arguments ({} given)",
                            args.len()
                        ));
                    }
                    if !matches!(
                        builtin,
                        ir::Builtin::Print
                            | ir::Builtin::Exit
                            | ir::Builtin::Open
                            | ir::Builtin::Dict
                            | ir::Builtin::Input
                            // `set()` is empty, `set(xs)` is from a sequence;
                            // frozenset has both forms too.
                            | ir::Builtin::Set
                            | ir::Builtin::Frozenset
                            | ir::Builtin::Bytes
                            | ir::Builtin::Bytearray
                            | ir::Builtin::Memoryview
                            | ir::Builtin::Globals
                            | ir::Builtin::Round
                            | ir::Builtin::Int
                            | ir::Builtin::Pow
                            | ir::Builtin::DivMod
                            | ir::Builtin::Zip
                            | ir::Builtin::IsInstance
                            | ir::Builtin::Min
                            | ir::Builtin::Max
                            | ir::Builtin::Map
                            | ir::Builtin::Next
                            | ir::Builtin::GetAttr
                            | ir::Builtin::SetAttr
                            | ir::Builtin::HasAttr
                            | ir::Builtin::IsSubclass
                            | ir::Builtin::Tuple
                            | ir::Builtin::Slice
                            | ir::Builtin::Object
                            | ir::Builtin::Str
                            // `complex(re, im)`: the two-argument form only.
                            | ir::Builtin::Complex
                    ) && args.len() != 1
                    {
                        return Err(format!(
                            "{} takes one argument, got {}",
                            builtin.name(),
                            args.len()
                        ));
                    }
                    if matches!(
                        builtin,
                        ir::Builtin::Set | ir::Builtin::Frozenset
                    ) && args.len() > 1
                    {
                        return Err(format!(
                            "{} takes at most one argument, got {}",
                            builtin.name(),
                            args.len()
                        ));
                    }
                    // `open` takes a path and an optional literal mode.
                    if matches!(builtin, ir::Builtin::Open) && !(1..=2).contains(&args.len()) {
                        return Err(format!(
                            "open takes a path and an optional mode, got {}",
                            args.len()
                        ));
                    }
                    // Keep str()'s supported tags in sync with runtime dispatch.
                    if matches!(builtin, ir::Builtin::Str) && !(1..=3).contains(&args.len()) {
                        return Err(format!("str takes 1 to 3 arguments, got {}", args.len()));
                    }
                    if matches!(builtin, ir::Builtin::Str) && !can_stringify(state, tags.tag(args[0]))
                    {
                        return Err(format!("str() of a {:?}", tags.tag(args[0])));
                    }
                    // The sequence builtins walk the list tables, so they need
                    // a list or a tuple. `sorted` and `enumerate` are the ones
                    // CPython would accept a string for, which is why the
                    // message names the tag -- and a string *is* accepted now:
                    // it converts at emission the way a set or a range does,
                    // so it belongs in this set.
                    // A set is accepted wherever a sequence is, and reaches
                    // the same emitters: `walks_a_sequence` below materialises
                    // its members into a list first, so nothing downstream has
                    // to know a set can arrive. A generator is drained the
                    // same way -- `any(x > 3 for x in xs)` is one of the
                    // shapes genexps exist for. A range materialises too: its
                    // payload indexes the range table, and before it converted
                    // it went to the list emitters as a row id there --
                    // trapping when no list existed yet, reading a stranger's
                    // row once one did.
                    //
                    // An *unsettled* tag -- `xs` arrived through a parameter
                    // or an unpacking, so the lattice has no answer -- is
                    // accepted too: `walks_a_sequence` dispatches on the
                    // value's runtime tag and materialises whatever it turns
                    // out to be. The trap for a genuinely non-iterable moves
                    // to run time with the dispatch.
                    let sequence = |tag: ir::tags::Tag| {
                        matches!(
                            tag,
                            ir::tags::Tag::List
                                | ir::tags::Tag::Tuple
                                | ir::tags::Tag::Dict
                                | ir::tags::Tag::Set
                                | ir::tags::Tag::Generator
                                | ir::tags::Tag::Range
                                | ir::tags::Tag::Str
                                // Through the protocol (`pyib_value_iter_list`):
                                // bytes and arrays iterate, and the rest raise
                                // CPython's TypeError at run time.
                                | ir::tags::Tag::Bytes
                                | ir::tags::Tag::Bytearray
                                | ir::tags::Tag::Memoryview
                                | ir::tags::Tag::Array
                                | ir::tags::Tag::Int
                                | ir::tags::Tag::Float
                                | ir::tags::Tag::Bool
                                | ir::tags::Tag::None
                                | ir::tags::Tag::NotImplemented
                                | ir::tags::Tag::Object
                        ) || known_tag_of(tag).is_none()
                    };
                    // An enum class is a sequence for everything that walks it
                    // (DESIGN.md#enums Stage 2): `GetIter` materialises its members.
                    let is_enum_arg = |arg: ir::ValueId| {
                        enum_receiver_class(state, func, arg).is_some()
                    };
                    if matches!(
                        builtin,
                        ir::Builtin::Sorted
                            | ir::Builtin::Any
                            | ir::Builtin::All
                            | ir::Builtin::Enumerate
                    ) && !sequence(tags.tag(args[0]))
                        && !is_enum_arg(args[0])
                    {
                        return Err(format!(
                            "{}() of a {:?}",
                            builtin.name(),
                            tags.tag(args[0])
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Zip)
                        && (!sequence(tags.tag(args[0])) || !sequence(tags.tag(args[1])))
                    {
                        return Err(format!(
                            "zip() of a {:?} and a {:?}",
                            tags.tag(args[0]),
                            tags.tag(args[1])
                        ));
                    }
                    // The numeric builtins need numbers, and `round`'s ndigits
                    // refuses a float the way CPython does -- checked first so
                    // its message is about the right argument.
                    if matches!(builtin, ir::Builtin::Round)
                        && args.len() == 2
                        && !matches!(tags.tag(args[1]), ir::tags::Tag::Int | ir::tags::Tag::Bool)
                    {
                        return Err(format!(
                            "round() ndigits must be an int, got a {:?}",
                            tags.tag(args[1])
                        ));
                    }
                    let number = |tag: ir::tags::Tag| {
                        matches!(
                            tag,
                            ir::tags::Tag::Int | ir::tags::Tag::Float | ir::tags::Tag::Number | ir::tags::Tag::Bool
                        )
                    };
                    // An untyped `round()` operand is checked at run time
                    // (`pyib_value_round_operand`).
                    let number = |tag: ir::tags::Tag| number(tag)
                        || (matches!(builtin, ir::Builtin::Round) && known_tag_of(tag).is_none());
                    if matches!(builtin, ir::Builtin::Round)
                        && (!number(tags.tag(args[0]))
                            || (args.len() == 2 && !number(tags.tag(args[1]))))
                    {
                        let bad = if !number(tags.tag(args[0])) {
                            tags.tag(args[0])
                        } else {
                            tags.tag(args[1])
                        };
                        return Err(format!(
                            "{}() of a {:?}",
                            builtin.name(),
                            bad
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Pow) {
                        for arg in args {
                            if !matches!(
                                tags.tag(*arg),
                                ir::tags::Tag::Int
                                    | ir::tags::Tag::Bool
                                    | ir::tags::Tag::BigInt
                                    | ir::tags::Tag::Integer
                                    | ir::tags::Tag::Float
                                    | ir::tags::Tag::Number
                                    | ir::tags::Tag::Top
                                    | ir::tags::Tag::Bottom
                            ) {
                                return Err(format!("pow() of a {:?}", tags.tag(*arg)));
                            }
                        }
                    }
                    if matches!(builtin, ir::Builtin::DivMod) {
                        for arg in args {
                            if !matches!(tags.tag(*arg), ir::tags::Tag::Int | ir::tags::Tag::Bool
                                | ir::tags::Tag::BigInt | ir::tags::Tag::Integer | ir::tags::Tag::Float | ir::tags::Tag::Number
                                | ir::tags::Tag::Top | ir::tags::Tag::Bottom) {
                                return Err(format!("divmod() of a {:?}", tags.tag(*arg)));
                            }
                        }
                    }
                    if matches!(builtin, ir::Builtin::Hex)
                        && !matches!(
                            tags.tag(args[0]),
                            ir::tags::Tag::Int
                                | ir::tags::Tag::Bool
                                | ir::tags::Tag::BigInt
                                | ir::tags::Tag::Integer
                                | ir::tags::Tag::Top
                                | ir::tags::Tag::Bottom
                        )
                        && !(tags.tag(args[0]) == ir::tags::Tag::Object
                            && !state.member_implementations("__index__", false).is_empty())
                    {
                        return Err(format!(
                            "{}() of a {:?}",
                            builtin.name(),
                            tags.tag(args[0])
                        ));
                    }
                    // isinstance validates runtime classes and nested tuples,
                    // including exception classes, in pyib_isinstance. Invalid
                    // arguments raise TypeError at the call site.
                    // A generator can only be driven by a `for` loop, so the
                    // builtins that would otherwise consume one are refused --
                    // the same rule `emit_call` applies. The IR has no tags, so
                    // this cannot tell whether the argument *is* a generator;
                    // what saves it is that the lowerer refuses any unit that
                    // can produce one, since building a generator needs a call
                    // shape the IR has no form for.
                }
                _ => {}
            }
        }
    }
    Ok(())
}


/// The `enumerate`/`zip` calls this function consumes directly as a `for`
/// target, keyed by the call's result; and, keyed by the consuming `ForIter`'s
/// `iter` value, the call each loop reads.
///
/// Three structural facts, each checked rather than assumed: the call's result
/// is read by exactly one instruction and that instruction is a `GetIter`
/// (`list(enumerate(xs))` and a stored result need the materialised list); that
/// iterator drives a plain `for` and not a `yield from` (delegation hands the
/// *tuple* to the caller); and the loop element is read by exactly the two
/// constant subscripts an `UNPACK_SEQUENCE 2` lowers to (a single-target
/// `for pair in enumerate(xs)` wants the tuple itself).
///
/// Everything the builtin accepts reaches its call already materialised to a
/// list -- `walks_a_sequence` converts a string, a range, a set and a
/// generator, and a list or a tuple passes through -- so iterating that list by
/// index and reading `sources[k]` per unpacked position is exactly what
/// `pyib_enumerate` would have built, without building it.
///
/// A **generator** is refused outright, and that is worth stating: its loop
/// body is re-entered from the resume switch without running the block that
/// built the call, so a source the body loads (a converted string, a drained
/// generator) would be read on a path that never produced it. Spilling the
/// source to a frame slot the way `degen` does for iterators would admit the
/// shape again; until then the materialising path serves, which is what it did
/// before.
pub(super) fn enumerate_index_loops(
    func: &ir::Func,
) -> (
    HashMap<ir::ValueId, Vec<ir::ValueId>>,
    HashMap<ir::ValueId, ir::ValueId>,
) {
    use ir::Inst as I;

    if func.is_generator {
        return (HashMap::new(), HashMap::new());
    }

    // Every instruction reads, keyed by the value read, plus the one GetIter
    // per iterable -- the two tables the checks below join.
    let mut readers: HashMap<ir::ValueId, usize> = HashMap::new();
    let mut getiters: HashMap<ir::ValueId, ir::ValueId> = HashMap::new();
    let mut consts: HashMap<ir::ValueId, i64> = HashMap::new();
    let mut candidates: Vec<(ir::ValueId, Vec<ir::ValueId>)> = Vec::new();
    let mut subscripts: Vec<(ir::ValueId, ir::ValueId)> = Vec::new();
    for block in &func.blocks {
        for inst in &block.insts {
            for value in inst.used_values() {
                *readers.entry(value).or_default() += 1;
            }
            match inst {
                I::CallBuiltin { dst, builtin, args, .. }
                    if matches!(builtin, ir::Builtin::Enumerate | ir::Builtin::Zip) =>
                {
                    candidates.push((*dst, args.clone()));
                }
                I::GetIter { dst, iterable } => {
                    getiters.insert(*iterable, *dst);
                }
                I::Const { dst, value: ir::Const::Int(number) } => {
                    consts.insert(*dst, *number);
                }
                I::Subscript { container, index, .. } => {
                    subscripts.push((*container, *index));
                }
                _ => {}
            }
        }
    }

    // The call whose result feeds exactly one GetIter, keyed by that GetIter's
    // own result -- the value the loop header receives over its entry edge.
    let mut loop_calls: HashMap<ir::ValueId, (ir::ValueId, Vec<ir::ValueId>)> = HashMap::new();
    for (dst, args) in candidates {
        if readers.get(&dst).copied() != Some(1) {
            continue;
        }
        let Some(&gi) = getiters.get(&dst) else {
            continue;
        };
        loop_calls.insert(gi, (dst, args));
    }
    if loop_calls.is_empty() {
        return (HashMap::new(), HashMap::new());
    }

    // The loop element read by exactly the two constant subscripts an
    // `UNPACK_SEQUENCE 2` lowers to: position 1 (the element) first, position 0
    // (the index) on top, which is the order the `STORE_FAST`s consume. A
    // single-target `for pair in enumerate(xs)` reads the element directly and
    // keeps the materialised list.
    let unpacked: HashMap<ir::ValueId, ()> = subscripts
        .iter()
        .filter(|(container, index)| {
            readers.get(container).copied() == Some(2)
                && matches!(consts.get(index), Some(0) | Some(1))
        })
        .filter(|(container, _)| {
            subscripts
                .iter()
                .filter(|(other, _)| other == container)
                .map(|(_, index)| consts.get(index).copied())
                .collect::<std::collections::BTreeSet<_>>()
                == std::collections::BTreeSet::from([Some(0), Some(1)])
        })
        .map(|(container, _)| (*container, ()))
        .collect();

    // Which `ForIter`s the surviving iterators drive. `iter` is the loop
    // header's parameter for the iterator, so the GetIter result reaches it
    // over an edge -- the entry edge carries the GetIter's own result in the
    // position this header's parameter occupies -- or is it directly, when the
    // two share a block.
    let mut for_iter_call: HashMap<ir::ValueId, ir::ValueId> = HashMap::new();
    for (index, block) in func.blocks.iter().enumerate() {
        let ir::Terminator::ForIter { iter, element, exhausted: None, .. } = &block.term else {
            continue;
        };
        if !unpacked.contains_key(element) {
            continue;
        }
        let carried = match loop_calls.get(iter) {
            Some((call, _)) => Some(*call),
            None => {
                // `iter` is this header's parameter for the iterator; the entry
                // edge lands the GetIter's result in exactly that position.
                let position = func.blocks[index]
                    .params
                    .iter()
                    .position(|param| param == iter);
                let entry = position.and_then(|position| {
                    func.blocks
                        .iter()
                        .flat_map(|source| source.term.edges())
                        .find(|(target, edge_args)| {
                            let carried = edge_args.get(position).copied();
                            carried.is_some_and(|carried| loop_calls.contains_key(&carried))
                                && target.0 as usize == index
                        })
                        .and_then(|(_, edge_args)| edge_args.get(position).copied())
                });
                entry.and_then(|gi| loop_calls.get(&gi).map(|(call, _)| *call))
            }
        };
        if let Some(call) = carried {
            for_iter_call.insert(*iter, call);
        }
    }

    let call_loops: HashMap<ir::ValueId, Vec<ir::ValueId>> = for_iter_call
        .values()
        .filter_map(|call| {
            loop_calls
                .values()
                .find(|(candidate, _)| candidate == call)
                .map(|(_, args)| (*call, args.clone()))
        })
        .collect();
    (call_loops, for_iter_call)
}

/// The complex values this function computes without ever building a row.
///
/// A complex is a row in the runtime's table, and every arithmetic step mints
/// one: `z**2 + c` is two rows a pass, which is where mandelbrot's inner loop
/// spends its time. A value whose readers all want the two *parts* rather than
/// the row -- more complex arithmetic, `.real`, `.imag`, `abs()` -- never needs
/// the row at all, so the emitter carries `(re, im)` as two SSA doubles and
/// mints nothing.
///
/// Two facts, both checked and both conservative:
///
/// 1. the producer is arithmetic this emitter can do in registers -- `+`, `-`,
///    `*`, `**`, a negation, a `complex()` call or a complex constant -- with
///    every operand's tag settled, or a load of a global that *is* two parts
///    (`parts_globals`). Division stays in the runtime (its Smith branch is a
///    branch, not an expression), and an unsettled operand needs the coercion
///    branch `as_complex_checked` emits, so both keep the row.
/// 2. every reader is one of those same arithmetic sites, `.real`, `.imag`,
///    `abs()`, or a store into one of those same globals. A reader outside that
///    set wants the row -- and so, decisively, does a *terminator*: a value that
///    leaves through an edge is a block parameter on the other side, and a
///    parameter has no parts.
///
/// Fact 2 is what makes this safe without a dominance analysis. Parts live in
/// the emitter's own map, keyed by the value that produced them; every use is
/// in the same block as that producer, because the only way out of a block is
/// an edge, and an edge disqualifies the value.
///
/// `parts_globals` is the names, as this unit's IR spells them, of the globals
/// `entry.rs` gave a second slot to. They are what closes the loop the two
/// facts above leave open: the carrier a loop assigns is read at the top of the
/// body and written at the bottom, so with a global load producing parts and a
/// global store consuming them, `z = z**2 + c` builds no row at all.
pub(super) fn unboxed_complexes(
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
    parts_globals: &HashSet<String>,
) -> HashSet<ir::ValueId> {
    use ir::Inst as I;
    use ir::tags::Tag;

    // A tag the parts path can turn into `(re, im)` with no branch: a complex
    // reads its row, and a number the lattice proved is `(x, 0)` -- the lift
    // `coerce_complex` pays a row for.
    //
    // `Number` counts, and it is the one member of this set with no runtime tag
    // of its own: it is `Int` joined with `Float`, so the emitter cannot say
    // *which* the value is, but both carry the number itself in the payload and
    // `(x, 0)` is the same answer for both. That is what `coerce_complex`'s
    // branch computes for either arm. Without it a `complex(scale(...), ...)`
    // whose arguments are a function's joined `int`/`float` return keeps its
    // row, which is a row per pixel in `mandelbrot`'s outer loop.
    let settled = |id: ir::ValueId| {
        matches!(
            tags.tag(id),
            Tag::Complex | Tag::Int | Tag::Float | Tag::Bool | Tag::Number
        )
    };
    // The operators whose result the emitter can compute in registers. `Div` is
    // absent on purpose; see the doc comment.
    let in_registers = |op: &ir::types::BinOp| {
        matches!(
            op,
            ir::types::BinOp::Add
                | ir::types::BinOp::Sub
                | ir::types::BinOp::Mul
                | ir::types::BinOp::Pow
        )
    };
    // Whether this instruction is the *complex* arithmetic path at all: the
    // emitter picks it when either operand is a complex.
    let complex_binary = |lhs: &ir::ValueId, rhs: &ir::ValueId, op: &ir::types::BinOp| {
        in_registers(op)
            && (tags.tag(*lhs) == Tag::Complex || tags.tag(*rhs) == Tag::Complex)
            && settled(*lhs)
            && settled(*rhs)
    };

    let mut produces: HashSet<ir::ValueId> = HashSet::new();
    for block in &func.blocks {
        for inst in &block.insts {
            match inst {
                I::Bin { dst, op, lhs, rhs, .. } if complex_binary(lhs, rhs, op) => {
                    produces.insert(*dst);
                }
                I::Un { dst, op: ir::UnOp::Neg, val } if tags.tag(*val) == Tag::Complex => {
                    produces.insert(*dst);
                }
                I::Const { dst, value: ir::Const::Complex(..) } => {
                    produces.insert(*dst);
                }
                I::CallBuiltin { dst, builtin: ir::Builtin::Complex, args, .. }
                    if args.len() == 2 && args.iter().all(|arg| settled(*arg)) =>
                {
                    produces.insert(*dst);
                }
                // A two-slot global reads back as its two doubles. The tag is
                // asked as well as the slot, because a load through an *import*
                // alias reaches the same slots with no whole-program tag of its
                // own -- the lattice keys globals by the importing module -- and
                // a value the arithmetic below would not recognise as a complex
                // must not be carried as one.
                I::LoadGlobal { dst, name }
                    if parts_globals.contains(name) && tags.tag(*dst) == Tag::Complex =>
                {
                    produces.insert(*dst);
                }
                _ => {}
            }
        }
    }
    if produces.is_empty() {
        return HashSet::new();
    }

    // Every reader of every value, split into the ones that take parts and the
    // ones that want the row. A value with no reader keeps its row: nothing is
    // saved by unboxing it, and the region still has a temporary to free.
    let mut takes_parts: HashMap<ir::ValueId, usize> = HashMap::new();
    let mut wants_row: HashSet<ir::ValueId> = HashSet::new();
    for block in &func.blocks {
        for inst in &block.insts {
            let friendly: Vec<ir::ValueId> = match inst {
                I::Bin { op, lhs, rhs, .. } if complex_binary(lhs, rhs, op) => {
                    // `**` reads its exponent as a number, never as parts.
                    match op {
                        ir::types::BinOp::Pow => vec![*lhs],
                        _ => vec![*lhs, *rhs],
                    }
                }
                I::Un { op: ir::UnOp::Neg, val, .. } if tags.tag(*val) == Tag::Complex => {
                    vec![*val]
                }
                I::GetAttr { obj, name, .. }
                    if tags.tag(*obj) == Tag::Complex
                        && matches!(name.as_str(), "real" | "imag") =>
                {
                    vec![*obj]
                }
                I::CallBuiltin { builtin: ir::Builtin::Abs, args, .. }
                    if args.len() == 1 && tags.tag(args[0]) == Tag::Complex =>
                {
                    vec![args[0]]
                }
                // Storing into a two-slot global is two `store double`s, so it
                // takes parts like the arithmetic does. `settled` for the same
                // reason it guards an operand: a value whose tag the lattice
                // never pinned reaches the slots through `coerce_complex`'s
                // branch, and a branch is not the parts path.
                I::StoreGlobal { name, val } if parts_globals.contains(name) && settled(*val) => {
                    vec![*val]
                }
                _ => Vec::new(),
            };
            for value in inst.used_values() {
                if friendly.contains(&value) {
                    *takes_parts.entry(value).or_default() += 1;
                } else {
                    wants_row.insert(value);
                }
            }
        }
        for value in block.term.used_values() {
            wants_row.insert(value);
        }
    }

    produces
        .into_iter()
        .filter(|dst| takes_parts.contains_key(dst) && !wants_row.contains(dst))
        .collect()
}

/// The globals `func` names that are carried as two doubles, as *this* unit
/// spells them.
///
/// `complex_globals` is keyed by the resolved `module:name`, and an instruction
/// carries the name as written -- which an import alias makes a different
/// string. The pre-scan reads instructions, so it needs this side of the map.
pub(super) fn parts_global_names(state: &CompilerState<'_>, module: &str, func: &ir::Func) -> HashSet<String> {
    func.blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .filter_map(|inst| match inst {
            ir::Inst::LoadGlobal { name, .. } | ir::Inst::StoreGlobal { name, .. } => Some(name),
            _ => None,
        })
        .filter(|name| {
            state
                .complex_globals
                .contains_key(&resolve_ir_name(state, module, name))
        })
        .cloned()
        .collect()
}

/// `unboxed_complexes` for a unit the compile is emitting, with the two-slot
/// globals already decided.
///
/// The emitter and the growth report both ask this, and they have to get the
/// same answer: a row the emitter never builds is not an allocation to warn
/// about.
pub(crate) fn unboxed_complexes_in(
    state: &CompilerState<'_>,
    module: &str,
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
) -> HashSet<ir::ValueId> {
    unboxed_complexes(func, tags, &parts_global_names(state, module, func))
}

/// Which module globals are carried as two doubles rather than as a row id.
///
/// DESIGN.md#complex-values, *the carrier*. The candidates are the names the whole-program
/// join says only ever hold a `complex`; what this adds is the second condition,
/// and it is a *whole-program* one because the representation is:
///
/// > every load of the name, in every unit, is one `unboxed_complexes` can
/// > answer with parts.
///
/// Without it the win comes with a loss attached. Two slots make a store free --
/// no row is minted to hold what the registers already have -- but they make a
/// load that genuinely wants the row, `print(z)` or `xs.append(z)`, *mint* one
/// where before it read the id out of the slot. That trade is worth refusing:
/// a `print` in a loop would start allocating per iteration in a program that
/// allocated nothing, which is a regression however much the arithmetic gained.
/// So a name with even one such reader keeps the one-slot representation and
/// this changes nothing about it.
///
/// The loop is a fixpoint because the conditions refer to each other: a store
/// into a two-slot global is itself a parts reader, so dropping one name can
/// box a value in another name's loop and cost that name its own place. It only
/// ever removes, so it settles in at most one round per candidate, and the
/// common program has no candidates at all.
pub(crate) fn complex_parts_globals(
    state: &CompilerState<'_>,
    program: &ir::Program,
) -> HashSet<String> {
    let mut candidates: HashSet<String> = program
        .global_tags()
        .iter()
        .filter(|(_, tag)| **tag == ir::tags::Tag::Complex)
        .map(|((module, name), _)| qualify(module, name))
        // A name with no storage is a `def`, a class or an import: it resolves
        // at its load site rather than through a slot, so there is no slot to
        // give a second half to.
        .filter(|key| state.module_globals.contains_key(key))
        .collect();
    if candidates.is_empty() {
        return candidates;
    }

    let units: Vec<(&str, &ir::Func, &ir::tags::TagInfo)> = program
        .units()
        .filter_map(|(name, lowered)| match lowered {
            crate::ir::program::Lowered::Ok { func, tags, .. } => {
                Some((split_unit_name(name).0, func, tags))
            }
            crate::ir::program::Lowered::Refused { .. }
            | crate::ir::program::Lowered::Skipped { .. } => None,
        })
        .collect();

    loop {
        let mut rejected: HashSet<String> = HashSet::new();
        for (module, func, tags) in &units {
            // The candidates as *this* unit spells them: `unboxed_complexes`
            // reads the name in the instruction, which an import alias makes
            // different from the resolved key.
            let names: HashSet<String> = func
                .blocks
                .iter()
                .flat_map(|block| block.insts.iter())
                .filter_map(|inst| match inst {
                    ir::Inst::LoadGlobal { name, .. } | ir::Inst::StoreGlobal { name, .. } => {
                        Some(name)
                    }
                    _ => None,
                })
                // `parts_global_names` asks `state`, which cannot answer yet:
                // the set being decided here is what will go into it.
                .filter(|name| candidates.contains(&resolve_ir_name(state, module, name)))
                .cloned()
                .collect();
            if names.is_empty() {
                continue;
            }
            let unboxed = unboxed_complexes(func, tags, &names);
            for inst in func.blocks.iter().flat_map(|block| block.insts.iter()) {
                let ir::Inst::LoadGlobal { dst, name } = inst else {
                    continue;
                };
                let key = resolve_ir_name(state, module, name);
                if candidates.contains(&key) && !unboxed.contains(dst) {
                    rejected.insert(key);
                }
            }
        }
        if rejected.is_empty() {
            return candidates;
        }
        candidates.retain(|key| !rejected.contains(key));
        if candidates.is_empty() {
            return candidates;
        }
    }
}

