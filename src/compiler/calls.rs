use super::*;

/// Record a resolved call target, replacing the `Value` marker `PUSH_NULL` left
/// behind if there is one.
///
/// `PUSH_NULL` cannot know whether the callable that follows will resolve at
/// compile time, so it assumes not; a load that does resolve corrects it here.
/// The two must not both push, or `call_targets` would gain an entry the
/// matching CALL never removes.
pub(crate) fn push_call_target(unit: &mut UnitState<'_>, target: CallTarget) {
    if matches!(unit.call_targets.last(), Some(CallTarget::Value)) {
        unit.call_targets.pop();
    }
    unit.call_targets.push(target);
}

/// Whether the value this load produces is about to be called.
///
/// Two spellings, because CPython has two: the `Value` marker a `PUSH_NULL`
/// left on the target stack, or a `LOAD_GLOBAL` that carries its own NULL in
/// bit 0 of its operand and so had no `PUSH_NULL` to leave one.
fn in_call_position(
    state: &CompilerState<'_>,
    unit: &UnitState<'_>,
    instruction: &PyInstruction,
) -> bool {
    matches!(unit.call_targets.last(), Some(CallTarget::Value))
        || state
            .call_position_loads
            .contains(&(unit.unit_name.clone(), instruction.offset))
}

pub(crate) fn emit_load<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let name = extract_name(instruction)
        .ok_or_else(|| error_at(instruction, "unable to resolve symbol name"))?;

    // A class name is a callable that constructs an instance. Like the builtins
    // below, this means classes are not first-class values -- they resolve at
    // the load site rather than becoming something you can store or pass.
    // An imported module used as `mymod.thing`. Nothing is pushed: the next
    // LOAD_ATTR consumes the marker and resolves the qualified symbol, the same
    // way builtin names resolve at their load site.
    if instruction.opname != "LOAD_FAST" {
        if let Some(target) = state.module_refs.get(&qualify(&unit.module, &name)).cloned() {
            // Pushed rather than replacing the call marker: a module reference
            // is not the callable, it is consumed by the `LOAD_ATTR` that
            // follows, and whatever *that* resolves to is what the call needs.
            // `platformdirs.PlatformDirs(...)` is the case that shows it --
            // the member is a class held in a global, so the attribute load
            // pushes a value and the marker has to still be there for the CALL.
            unit.call_targets.push(CallTarget::ModuleRef(target));
            return Ok(());
        }
    }

    // An exception class is a type code rather than an object: calling one
    // builds an instance in the exception tables, not one with an attribute
    // dict. Checked before the general class path so a user-defined subclass of
    // `Exception` takes this route too.
    if instruction.opname != "LOAD_FAST" {
        let resolved = state.resolve_symbol(&unit.module, &name);
        if let Some(code) = state
            .exc_classes
            .custom_code(&resolved)
            .or_else(|| state.exc_classes.builtin_code(&name))
        {
            // Inside a class body the name is a *base*, and the CALL to
            // `__build_class__` only discards it.
            if matches!(unit.call_targets.last(), Some(CallTarget::BuildClass)) {
                return push_number(state, unit, state.f64_type.const_float(0.0));
            }
            return push_value(
                state,
                unit,
                RuntimeValue::new(
                    state.f64_type.const_float(code as f64),
                    tag_const(state, TAG_EXC_CLASS),
                ),
            );
        }
    }

    if instruction.opname != "LOAD_FAST" {
        let resolved = state.resolve_symbol(&unit.module, &name);
        if state.classes.contains_key(&resolved) {
            // ...except while building a class, where a class name is a *base*,
            // not something being called. `collect_classes` already recorded the
            // bases, so the load only has to leave a value for the CALL to
            // discard.
            if matches!(unit.call_targets.last(), Some(CallTarget::BuildClass)) {
                return push_number(state, unit, state.f64_type.const_float(0.0));
            }
            // `A()` resolves the constructor here and pushes no value, which is
            // what makes classes compile-time only. `held = A` cannot do that:
            // the class has to become something the stack can carry, so it
            // travels as its class id under TAG_CLASS and the eventual CALL
            // dispatches on that id.
            if in_call_position(state, unit, instruction) {
                push_call_target(unit, CallTarget::Class(resolved));
                return Ok(());
            }
            let index = state.classes[&resolved].index;
            return push_value(
                state,
                unit,
                RuntimeValue::new(
                    state.f64_type.const_float(index as f64),
                    tag_const(state, TAG_CLASS),
                ),
            );
        }
    }

    // A base pyib cannot model -- `ABC`, or anything else imported from a stub
    // module. `collect_classes` already decided to take no members from such a
    // base, so this load only has to leave a value for the class build to
    // discard, exactly like a known class in the same position. Nothing else
    // is loaded between `LOAD_BUILD_CLASS` and its `CALL`: the class body is a
    // separate code object, so only the name constant and the bases appear.
    if instruction.opname != "LOAD_FAST"
        && matches!(unit.call_targets.last(), Some(CallTarget::BuildClass))
    {
        return push_number(state, unit, state.f64_type.const_float(0.0));
    }

    if instruction.opname != "LOAD_FAST" && name == "print" {
        push_call_target(unit, CallTarget::Print);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "range" {
        push_call_target(unit, CallTarget::Range);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "len" {
        push_call_target(unit, CallTarget::Len);
        return Ok(());
    }

    // Unlike the builtins around it, `bool` yields to a user function of the
    // same name -- `tests/boolean.py` defines one. The others resolve to the
    // builtin regardless, which is a pre-existing gap rather than a decision.
    if instruction.opname != "LOAD_FAST"
        && name == "bool"
        && !state
            .function_names
            .contains(&state.resolve_symbol(&unit.module, &name))
    {
        push_call_target(unit, CallTarget::Bool);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "sum" {
        push_call_target(unit, CallTarget::Sum);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "min" {
        push_call_target(unit, CallTarget::Min);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "max" {
        push_call_target(unit, CallTarget::Max);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "abs" {
        push_call_target(unit, CallTarget::Abs);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "int" {
        push_call_target(unit, CallTarget::Int);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "float" {
        push_call_target(unit, CallTarget::Float);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "str" {
        push_call_target(unit, CallTarget::Str);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "list" {
        push_call_target(unit, CallTarget::List);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "tuple" {
        push_call_target(unit, CallTarget::Tuple);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "reversed" {
        push_call_target(unit, CallTarget::Reversed);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && matches!(name.as_str(), "exit" | "quit") {
        push_call_target(unit, CallTarget::Exit);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" {
        let resolved = state.resolve_symbol(&unit.module, &name);
        if state.function_names.contains(&resolved) {
            // A function name resolves to a compile-time *target*, which pushes
            // nothing on the operand stack -- the CALL that follows consumes the
            // marker instead. So the name has to actually be in call position.
            //
            // Without this check `alias = helper` compiled with no diagnostic
            // and then trapped at runtime: the STORE popped a stack that the
            // load had not pushed to, and the operand-stack guard reported an
            // underflow blamed on pyib. It was reachable from three shapes --
            // a plain alias, a function inside a tuple, and a function as a
            // default argument -- and `binary_trees` in Codon's benchmark suite
            // hits the third. Refusing here turns all of them into the named
            // compile error a missing feature should be.
            if !in_call_position(state, unit, instruction) {
                return Err(error_at(
                    instruction,
                    format!(
                        "function '{name}' is used as a value rather than called; pyib                          resolves functions at their call site, so one cannot be stored,                          passed as an argument, or used as a default"
                    ),
                ));
            }
            push_call_target(unit, CallTarget::UserFunction(resolved));
            return Ok(());
        }
    }

    // `from os import sep`: the alias points at a builtin member, which has no
    // unit and no global. This must not fall through to the local slot, which
    // would push an uninitialised 0 -- so an alias into a builtin module is
    // resolved here, and one naming a member pyib does not provide is an error
    // rather than a silent zero.
    if instruction.opname != "LOAD_FAST" {
        if let Some(target) = state.aliases.get(&qualify(&unit.module, &name)).cloned() {
            let (source, member) = split_unit_name(&target);
            // A name imported from a module pyib could not build. The import
            // itself bound nothing; this is where that has to be admitted,
            // which is the point of deferring it -- the name is often never
            // read on any path the program takes.
            if state.unavailable_modules.contains(source) {
                // In a module body the read happens at startup, so deferring it
                // would only move the failure to every run of the program.
                // Reporting instead lets the retry drop the whole module, and
                // its importers get the trap -- which is the same answer one
                // level up. In a function the deferral is the point: the
                // function may never be called.
                if unit.is_module_body {
                    return Err(error_at(
                        instruction,
                        format!(
                            "'{member}' comes from module '{source}', which pyib cannot build, \
                             and is read while the module is being initialised"
                        ),
                    ));
                }
                let message =
                    format!("pyib: '{member}' needs module '{source}', which pyib cannot build");
                return emit_trap(state, &message);
            }
            if is_builtin_module(source) {
                let source = source.to_owned();
                let member = member.to_owned();
                return emit_builtin_member(state, unit, instruction, &source, &member);
            }
        }
    }

    // Nothing above resolved this name, so the callee will be an ordinary
    // value. A `LOAD_GLOBAL` carrying its own NULL had no `PUSH_NULL` to leave
    // the marker, so it is added here instead; for every other spelling this
    // replaces the marker with itself and changes nothing.
    if in_call_position(state, unit, instruction) {
        push_call_target(unit, CallTarget::Value);
    }

    if let Some(id) = unit.known_string_locals.get(&name).copied() {
        return push_string_id(state, unit, id);
    }

    emit_load_local(state, unit, instruction, &name)
}

/// Resolve a call's arguments into one value per parameter, in declaration
/// order.
///
/// Positional arguments fill left to right; keyword arguments (named by the
/// preceding `KW_NAMES`) fill by name; anything still empty falls back to the
/// function's default, which Python aligns to the *last* parameters. Every
/// failure mode -- too many arguments, an unknown or duplicated keyword, a
/// parameter with neither an argument nor a default -- is an error here rather
/// than a silently wrong call.
pub(crate) fn bind_call_arguments<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
) -> Result<Vec<RuntimeValue<'ctx>>, String> {
    let params = state
        .function_params
        .get(name)
        .cloned()
        .ok_or_else(|| error_at(instruction, format!("function '{name}' has no parameter list")))?;
    let vararg = state.function_varargs.get(name).cloned();
    let kw_names = kw_names.unwrap_or(&[]);
    let positional_count = args.len() - kw_names.len();

    if positional_count > params.len() && vararg.is_none() {
        return Err(error_at(
            instruction,
            format!(
                "function '{name}' expects at most {} arguments, got {positional_count} positional",
                params.len()
            ),
        ));
    }

    let mut slots: Vec<Option<RuntimeValue<'ctx>>> = vec![None; params.len()];
    for (index, arg) in args.iter().take(positional_count.min(params.len())).enumerate() {
        slots[index] = Some(arg.runtime);
    }

    for (keyword, arg) in kw_names.iter().zip(args.iter().skip(positional_count)) {
        let index = params.iter().position(|param| param == keyword).ok_or_else(|| {
            error_at(
                instruction,
                format!("function '{name}' has no parameter named '{keyword}'"),
            )
        })?;
        if slots[index].is_some() {
            return Err(error_at(
                instruction,
                format!("function '{name}' got multiple values for parameter '{keyword}'"),
            ));
        }
        slots[index] = Some(arg.runtime);
    }

    // Defaults cover the trailing parameters: with `def f(a, b=1, c=2)`, the
    // two defaults belong to `b` and `c`.
    let defaults = state
        .function_defaults
        .get(name)
        .cloned()
        .unwrap_or_default();
    let first_defaulted = params.len() - defaults.len();

    let mut bound = Vec::with_capacity(params.len() + 1);
    for (index, slot) in slots.into_iter().enumerate() {
        match slot {
            Some(value) => bound.push(value),
            None if index >= first_defaulted => {
                bound.push(const_json_runtime_value(
                    state,
                    instruction,
                    &defaults[index - first_defaulted],
                )?);
            }
            None => {
                return Err(error_at(
                    instruction,
                    format!(
                        "function '{name}' is missing a value for parameter '{}'",
                        params[index]
                    ),
                ));
            }
        }
    }

    // `*args`: whatever positional arguments the named parameters did not take,
    // as a tuple. It is always passed, empty when there is nothing left over,
    // so the signature does not depend on the call site.
    if vararg.is_some() {
        let extra = args
            .iter()
            .take(positional_count)
            .skip(params.len().min(positional_count))
            .map(|arg| arg.runtime)
            .collect::<Vec<_>>();
        bound.push(emit_build_tuple_value(state, unit, &extra)?);
    }
    Ok(bound)
}

/// A fresh TAG_TUPLE holding `items`, for packing a `*args` parameter.
pub(crate) fn emit_build_tuple_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    items: &[RuntimeValue<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let id = allocate_list(state, unit)?;
    let tuple = RuntimeValue::new(
        state
        .builder
        .build_unsigned_int_to_float(id, state.f64_type, "vararg_tuple_id")
        .map_err(builder_error)?,
        tag_const(state, TAG_TUPLE),
    );
    for item in items {
        emit_list_append_value(state, unit, tuple, *item)?;
    }
    Ok(tuple)
}

/// One of `Path`'s three methods, given its receiver and arguments.
///
/// Extracted from `emit_call`'s `CallTarget::PathMethod` arm so the IR path can
/// reach it the way it reaches `emit_string_method` and `emit_list_method`. It
/// was inline, and that is exactly why a proven path failed with "no class
/// defines a method named 'mkdir'": `can_emit` could tell the receiver was a
/// path, and codegen had nowhere to send it.
pub(crate) fn emit_path_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
    names: &[String],
) -> Result<RuntimeValue<'ctx>, String> {
    match name {
        "exists" => {
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    format!("Path.exists takes no arguments, got {}", args.len()),
                ));
            }
            emit_path_exists(state, receiver)
        }
        "open" => {
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    "Path.open() takes no arguments; mode and encoding are not modelled",
                ));
            }
            emit_path_open(state, instruction, receiver)
        }
        "mkdir" => {
            if let Some(unknown) = names
                .iter()
                .find(|name| !matches!(name.as_str(), "parents" | "exist_ok"))
            {
                return Err(error_at(
                    instruction,
                    format!("Path.mkdir does not support the '{unknown}' argument"),
                ));
            }
            if args.len() != names.len() {
                return Err(error_at(
                    instruction,
                    "Path.mkdir takes its arguments by keyword",
                ));
            }
            // Absent means false, matching pathlib's defaults; present
            // means whatever the value is truthy as, decided at
            // runtime.
            let flag = |state: &mut CompilerState<'ctx>,
                            key: &str|
             -> Result<IntValue<'ctx>, String> {
                match names.iter().position(|name| name == key) {
                    Some(position) => emit_truthy(state, unit, args[position]),
                    None => Ok(state.context.bool_type().const_zero()),
                }
            };
            let parents = flag(state, "parents")?;
            let exist_ok = flag(state, "exist_ok")?;
            emit_path_mkdir(state, instruction, receiver, parents, exist_ok)
        }
        _ => {
            return Err(error_at(
                instruction,
                format!("'Path.{name}' is not supported"),
            ))
        }
    }
}

/// `parser.add_argument(...)` or `parser.parse_args()`.
///
/// Extracted from `emit_call`'s arm so the IR path can reach it, the way
/// `emit_path_method` was. Both need the parser's *compile-time* id rather than
/// only its tag: an argparser's payload indexes a registry of argument
/// definitions built while compiling, and the methods are emitted from that
/// registry rather than called.
pub(crate) fn emit_argparser_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver_info: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let parser_id = receiver_info
        .known_argparser_id
        .ok_or_else(|| error_at(instruction, "argparser: cannot determine parser ID"))?;
    match name {
        "add_argument" => emit_argparser_add_argument(state, instruction, parser_id, args),
        "parse_args" => emit_argparser_parse_args(state, unit, instruction, parser_id, args),
        _ => Err(error_at(
            instruction,
            format!("'ArgumentParser.{name}' is not supported"),
        )),
    }
}


pub(crate) fn emit_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let argc = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "CALL missing argument count"))?;

    let mut args = Vec::with_capacity(argc);
    for _ in 0..argc {
        args.push(pop_value_info(state, unit)?);
    }
    args.reverse();

    // Taken unconditionally so a stale entry cannot leak into a later call; the
    // builtin arms below reject it rather than silently dropping the names.
    let kw_names = unit.pending_kw_names.take();
    if let Some(names) = &kw_names {
        if !matches!(
            unit.call_targets.last(),
            Some(CallTarget::UserFunction(_))
                | Some(CallTarget::Method(_))
                | Some(CallTarget::Class(_))
                // A class reached through a variable takes the same keywords a
                // named one does; the runtime dispatch checks each candidate
                // class accepts them.
                | Some(CallTarget::Value)
                // `Path.mkdir(parents=..., exist_ok=...)` is only ever spelled
                // with keywords.
                | Some(CallTarget::PathMethod(_))
        ) {
            return Err(error_at(
                instruction,
                format!(
                    "keyword arguments ({}) are only supported for user-defined functions, \
                     methods, and constructors",
                    names.join(", ")
                ),
            ));
        }
    }

    // A generator has to be *driven*, not indexed: these all read a length and
    // walk it, which on a generator id would quietly read the list tables and
    // give an empty result. Only iteration drives one, so anything else is
    // refused rather than answered wrongly.
    if matches!(
        unit.call_targets.last(),
        Some(CallTarget::List)
            | Some(CallTarget::Tuple)
            | Some(CallTarget::Reversed)
            | Some(CallTarget::Sum)
            | Some(CallTarget::Min)
            | Some(CallTarget::Max)
            | Some(CallTarget::Len)
    ) && args
        .first()
        .is_some_and(|arg| known_or_const_tag(*arg, TAG_GENERATOR))
    {
        return Err(error_at(
            instruction,
            "a generator can only be consumed by a `for` loop; \
             list(), tuple(), sum(), min(), max(), len(), and reversed() over one \
             are not supported",
        ));
    }

    match unit.call_targets.pop() {
        Some(CallTarget::Print) => {
            emit_print_call(state, &args)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        Some(CallTarget::Range) => {
            if args.len() < 1 || args.len() > 3 {
                return Err(error_at(
                    instruction,
                    format!("range expects 1 to 3 arguments, got {argc}"),
                ));
            }
            let (start, stop, step) = match args.len() {
                1 => (
                    state.f64_type.const_float(0.0),
                    args[0].runtime.payload(),
                    state.f64_type.const_float(1.0),
                ),
                2 => (
                    args[0].runtime.payload(),
                    args[1].runtime.payload(),
                    state.f64_type.const_float(1.0),
                ),
                3 => (
                    args[0].runtime.payload(),
                    args[1].runtime.payload(),
                    args[2].runtime.payload(),
                ),
                _ => unreachable!(),
            };
            unit.range_args = Some((start, stop, step));
            push_value(
                state,
                unit,
                RuntimeValue::new(stop, tag_const(state, TAG_RANGE)),
            )
        }
        Some(CallTarget::Len) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("len expects one argument, got {argc}"),
                ));
            }
            let len = emit_len_value(state, unit, args[0])?;
            push_int(state, unit, len)
        }
        Some(CallTarget::Bool) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("bool expects one argument, got {argc}"),
                ));
            }
            let bit = emit_truthy(state, unit, args[0])?;
            let out = state
                .builder
                .build_unsigned_int_to_float(bit, state.f64_type, "bool_f64")
                .map_err(builder_error)?;
            push_bool(state, unit, out)
        }
        Some(CallTarget::Sum) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("sum expects one argument, got {argc}"),
                ));
            }
            let sum = emit_list_sum(state, unit, args[0].runtime)?;
            push_value(state, unit, sum)
        }
        Some(CallTarget::Min) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("min expects one argument, got {argc}"),
                ));
            }
            let min = emit_list_min_max(state, unit, args[0].runtime, false)?;
            push_value(state, unit, min)
        }
        Some(CallTarget::Max) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("max expects one argument, got {argc}"),
                ));
            }
            let max = emit_list_min_max(state, unit, args[0].runtime, true)?;
            push_value(state, unit, max)
        }
        Some(CallTarget::Abs) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("abs expects one argument, got {argc}"),
                ));
            }
            let value = args[0].runtime.payload();
            let zero = state.f64_type.const_float(0.0);
            let neg = state
                .builder
                .build_float_neg(value, "abs_neg")
                .map_err(builder_error)?;
            let is_negative = state
                .builder
                .build_float_compare(FloatPredicate::OLT, value, zero, "abs_is_negative")
                .map_err(builder_error)?;
            let out = state
                .builder
                .build_select(is_negative, neg, value, "abs_value")
                .map_err(builder_error)?
                .into_float_value();
            // `abs` keeps its operand's type: `abs(-3)` is an int and
            // `abs(-3.0)` a float. Where the tag never settled it travels
            // unchanged, which is right either way.
            match args[0].known_tag {
                Some(TAG_INT) | Some(TAG_BOOL) => push_int(state, unit, out),
                Some(TAG_FLOAT) => push_number(state, unit, out),
                _ => push_value(state, unit, RuntimeValue::new(out, args[0].runtime.tag())),
            }
        }
        Some(CallTarget::Int) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("int expects one argument, got {argc}"),
                ));
            }
            let out = emit_numeric_conversion(state, unit, instruction, args[0], true)?;
            push_int(state, unit, out)
        }
        Some(CallTarget::Float) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("float expects one argument, got {argc}"),
                ));
            }
            let out = emit_numeric_conversion(state, unit, instruction, args[0], false)?;
            push_number(state, unit, out)
        }
        Some(CallTarget::Str) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("str expects one argument, got {argc}"),
                ));
            }
            let rendered = emit_to_string(state, args[0])?;
            push_value(state, unit, rendered)
        }
        Some(CallTarget::List) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("list currently supports exactly one argument, got {argc}"),
                ));
            }
            emit_list_copy(state, unit, args[0].runtime, false, TAG_LIST)
        }
        Some(CallTarget::Tuple) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("tuple currently supports exactly one argument, got {argc}"),
                ));
            }
            emit_list_copy(state, unit, args[0].runtime, false, TAG_TUPLE)
        }
        Some(CallTarget::Reversed) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("reversed currently supports exactly one argument, got {argc}"),
                ));
            }
            emit_list_copy(state, unit, args[0].runtime, true, TAG_LIST)
        }
        Some(CallTarget::ListMethod(name)) => {
            emit_list_method(state, unit, instruction, &name, args)
        }
        Some(CallTarget::StringMethod(name)) => {
            emit_string_method(state, unit, instruction, &name, args)
        }
        Some(CallTarget::SharedMethod(name)) => {
            emit_shared_method(state, unit, instruction, &name, args)
        }
        Some(CallTarget::DictMethod(name)) => {
            emit_dict_method(state, unit, instruction, &name, args)
        }
        Some(CallTarget::ArgparserMethod(name)) => {
            let receiver_info = pop_value_info(state, unit)?;
            let value = emit_argparser_method(state, unit, instruction, &name, receiver_info, &args)?;
            push_value(state, unit, value)
        }
        Some(CallTarget::FileMethod(name)) => {
            let receiver = pop_value(state, unit)?;
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    format!("file.{name}() takes no arguments, got {}", args.len()),
                ));
            }
            if name == "close" {
                // The file was fully read at open, so there is no handle left
                // to release.
                return push_value(state, unit, none_value(state));
            }
            push_value(
                state,
                unit,
                RuntimeValue::new(receiver.payload(), tag_const(state, TAG_STRING)),
            )
        }
        // `__exit__(None, None, None)` on the way out of a `with`. The three
        // Nones are already popped as arguments; the context manager is what
        // `BEFORE_WITH` left below them. Returning a falsy value is what tells
        // the exception path that nothing was suppressed.
        Some(CallTarget::ContextExit) => {
            let _manager = pop_value(state, unit)?;
            push_bool(state, unit, state.f64_type.const_float(0.0))
        }
        Some(CallTarget::PathMethod(name)) => {
            // The receiver sits below the explicit arguments, the same way it
            // does for a list or string method.
            let receiver = pop_value(state, unit)?;
            let value = emit_path_method(
                state,
                unit,
                instruction,
                &name,
                receiver,
                &args,
                kw_names.as_deref().unwrap_or(&[]),
            )?;
            push_value(state, unit, value)
        }
        // `assert cond, msg`: the message rides in the self slot, so it is
        // still on the stack above the class rather than counted as an
        // argument.
        Some(CallTarget::AssertionError) => {
            let mut args = args;
            if args.is_empty() {
                args.push(pop_value_info(state, unit)?);
            }
            let cls = pop_value(state, unit)?;
            let code = exception_code_value(state, cls.payload(), "assert_class_code")?;
            let instance = emit_construct_exception(state, unit, code, &args)?;
            push_value(state, unit, instance)
        }
        Some(CallTarget::Class(name)) => {
            emit_instantiate(state, unit, instruction, &name, &args, kw_names.as_deref())
        }
        Some(CallTarget::Method(name)) => {
            emit_method_call(state, unit, instruction, &name, &args, kw_names.as_deref())
        }
        // `LOAD_BUILD_CLASS(body, name)`: the class was resolved at compile
        // time, so drop the arguments and leave a placeholder for the
        // STORE_NAME that follows.
        Some(CallTarget::BuildClass) => {
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        // `mymod(...)` -- a module is not callable.
        Some(CallTarget::ModuleRef(source)) => Err(error_at(
            instruction,
            format!("module '{source}' is not callable"),
        )),
        Some(CallTarget::Builtin(name)) => {
            let result = emit_builtin_call(state, unit, instruction, &name, &args)?;
            push_value(state, unit, result)
        }
        Some(CallTarget::Exit) => {
            let code = if args.is_empty() {
                state.i32_type.const_zero()
            } else if args.len() == 1 {
                state
                    .builder
                    .build_float_to_signed_int(args[0].runtime.payload(), state.i32_type, "exit_code")
                    .map_err(builder_error)?
            } else {
                return Err(error_at(
                    instruction,
                    format!("exit currently supports at most one argument, got {argc}"),
                ));
            };
            state
                .builder
                .build_call(state.exit_fn, &[code.into()], "exit_call")
                .map_err(builder_error)?;
            state.builder.build_unreachable().map_err(builder_error)?;
            Ok(())
        }
        Some(CallTarget::Format) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("format currently supports exactly one argument, got {argc}"),
                ));
            }
            let template = pop_value_info(state, unit)?;
            let result = emit_string_format(state, instruction, template, args[0])?;
            push_value(state, unit, result)
        }
        Some(CallTarget::UserFunction(name)) => {
            let bound = bind_call_arguments(state, unit, instruction, &name, &args, kw_names.as_deref())?;
            // Calling a generator function does not run it: it builds the
            // generator and leaves the body for the first `next()`.
            if state.generators.contains_key(&name) {
                let generator = emit_make_generator(state, unit, &name, &bound)?;
                return push_value_info(
                    state,
                    unit,
                    StackValueInfo {
                        runtime: generator,
                        known_string_id: None,
                        known_tag: Some(TAG_GENERATOR),
                        known_argparser_id: None,
                    },
                );
            }
            let callee = *state
                .functions
                .get(&name)
                .ok_or_else(|| error_at(instruction, format!("function '{name}' is undefined")))?;
            let mut call_args = Vec::with_capacity(bound.len() * 2);
            for arg in &bound {
                call_args.push(arg.payload().into());
                call_args.push(arg.tag().into());
            }
            let ret = state
                .builder
                .build_call(callee, &call_args, "call")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| error_at(instruction, "function returned void"))?
                .into_struct_value();
            let value = state
                .builder
                .build_extract_value(ret, 0, "call_value")
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_extract_value(ret, 1, "call_tag")
                .map_err(builder_error)?
                .into_int_value();
            // The tag now comes back from the callee, so a function returning
            // different types on different paths is handled correctly. The
            // static inference survives only as a `known_tag` hint: when every
            // return agrees, downstream compile-time dispatch still applies.
            let known_tag = state.function_return_tags.get(&name).copied().flatten();
            push_value_info(
                state,
                unit,
                StackValueInfo {
                    runtime: RuntimeValue::new(value, tag),
                    known_string_id: None,
                    known_tag,
                    known_argparser_id: None,
                },
            )?;
            // The callee may have propagated an exception; redirect if so.
            emit_propagation_check(state, unit, instruction)
        }
        // Both spellings of "the callee is just a value": `Value` when the load
        // said so, `None` for the paths that push a value without a marker.
        Some(CallTarget::Value) | None => {
            emit_value_call(state, unit, instruction, &args, kw_names.as_deref())
        }
    }
}

/// `f(*args)`: the arguments arrive as one tuple whose length is only known at
/// runtime, so nothing can be bound positionally at compile time.
///
/// Two callees can still be served, which is enough for the shape real code
/// uses. `os.path.join` folds over the sequence -- that is how
/// `platformdirs` assembles every directory it reports. And a function whose
/// only parameter is `*args` takes the tuple through unchanged, which is
/// argument forwarding.
///
/// Anything else would mean splitting a runtime-length tuple across fixed
/// parameters, and the calling convention here is one `(value, tag)` pair per
/// parameter fixed at compile time, so there is nothing to split it into.
pub(crate) fn emit_call_function_ex<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    // Bit 0 means a mapping of keyword arguments was pushed as well.
    if instruction.arg.is_some_and(|flags| flags & 1 != 0) {
        return Err(error_at(
            instruction,
            "**kwargs unpacking is not supported by native lowering",
        ));
    }
    let sequence = pop_value_info(state, unit)?;

    match unit.call_targets.pop() {
        Some(CallTarget::Builtin(name)) if name == "os.path.join" => {
            let result = emit_path_join_sequence(state, unit, sequence.runtime)?;
            push_value(state, unit, result)
        }
        Some(CallTarget::UserFunction(name))
            if state.function_params.get(&name).is_some_and(Vec::is_empty)
                && state.function_varargs.contains_key(&name) =>
        {
            let callee = *state
                .functions
                .get(&name)
                .ok_or_else(|| error_at(instruction, format!("function '{name}' is undefined")))?;
            let ret = state
                .builder
                .build_call(
                    callee,
                    &[sequence.runtime.payload().into(), sequence.runtime.tag().into()],
                    "call_ex",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| error_at(instruction, "function returned void"))?
                .into_struct_value();
            let value = state
                .builder
                .build_extract_value(ret, 0, "call_ex_value")
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_extract_value(ret, 1, "call_ex_tag")
                .map_err(builder_error)?
                .into_int_value();
            push_value(state, unit, RuntimeValue::new(value, tag))?;
            emit_propagation_check(state, unit, instruction)
        }
        other => Err(error_at(
            instruction,
            format!(
                "star-unpacked arguments are only supported for os.path.join and for a \
                 function whose only parameter is *args, not for {}",
                match other {
                    Some(target) => format!("{target:?}"),
                    None => "this callee".to_owned(),
                }
            ),
        )),
    }
}

/// A call whose callee is a value on the stack rather than a name resolved at
/// compile time.
fn emit_value_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
) -> Result<(), String> {
    let callee_tag = unit.known_tag_stack.last().copied().flatten();

    // Calling an exception class (e.g. `ValueError("msg")`) builds an instance
    // carrying the class code, the rendered message, and the args tuple.
    if callee_tag == Some(TAG_EXC_CLASS) {
        let cls = pop_value(state, unit)?;
        let code = exception_code_value(state, cls.payload(), "exc_class_code")?;
        let instance = emit_construct_exception(state, unit, code, args)?;
        return push_value(state, unit, instance);
    }

    // A class travelling as a value. When the tag is unknown the value could be
    // anything, so the dispatch checks it at runtime and traps on whatever is
    // not a class -- better than refusing here, which would make the construct
    // impossible rather than merely unproven.
    if callee_tag == Some(TAG_CLASS) || (callee_tag.is_none() && !state.classes.is_empty()) {
        let callee = pop_value_info(state, unit)?;
        return emit_instantiate_dynamic(state, unit, instruction, callee, args, kw_names);
    }

    // The callee is something pyib cannot call. Inside a function that is
    // deferred, for the same reason an unbuildable import is: the call may sit
    // on a path the program never takes. `platformdirs` calls `_android_folder`
    // -- imported from a module that does not exist here -- behind a test for
    // `$ANDROID_DATA`. A module body gets the compile error, since it runs.
    if unit.is_module_body {
        return Err(error_at(instruction, "CALL has no callable target"));
    }
    emit_trap(state, "pyib: value is not callable")
}

pub(crate) fn emit_build_sequence<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    tag: u64,
) -> Result<(), String> {
    let count = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "build sequence missing element count"))?;
    let mut items = Vec::with_capacity(count);
    for _ in 0..count {
        items.push(pop_value(state, unit)?);
    }
    items.reverse();

    let id = allocate_list(state, unit)?;
    let sequence = RuntimeValue::new(
        state
        .builder
        .build_unsigned_int_to_float(id, state.f64_type, "seq_id_f64")
        .map_err(builder_error)?,
        tag_const(state, tag),
    );
    for item in items {
        emit_list_append_value(state, unit, sequence, item)?;
    }
    push_value(state, unit, sequence)
}

pub(crate) fn emit_const_array_tuple<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let tuple = emit_const_json_tuple(state, unit, instruction, &instruction.argval)?;
    push_value(state, unit, tuple)
}

fn emit_const_json_tuple<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    value: &JsonValue,
) -> Result<RuntimeValue<'ctx>, String> {
    let items = value
        .as_array()
        .ok_or_else(|| error_at(instruction, "tuple constant is not an array"))?;
    let id = allocate_list(state, unit)?;
    let tuple = RuntimeValue::new(
        state
        .builder
        .build_unsigned_int_to_float(id, state.f64_type, "const_tuple_id_f64")
        .map_err(builder_error)?,
        tag_const(state, TAG_TUPLE),
    );
    for item in items {
        let item = match item {
            JsonValue::Array(_) => emit_const_json_tuple(state, unit, instruction, item)?,
            _ => const_json_runtime_value(state, instruction, item)?,
        };
        emit_list_append_value(state, unit, tuple, item)?;
    }
    Ok(tuple)
}

pub(crate) fn emit_list_extend<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let count = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "LIST_EXTEND missing argument count"))?;
    if count != 1 {
        return Err(error_at(
            instruction,
            format!("LIST_EXTEND currently supports exactly one source, got {count}"),
        ));
    }
    let source = pop_value_info(state, unit)?;
    let target_info = pop_value_info(state, unit)?;
    let target = target_info.runtime;
    if known_or_const_tag(source, TAG_LIST) || known_or_const_tag(source, TAG_TUPLE) {
        let length = emit_list_length(state, unit, source.runtime)?;
        let index_ptr = state
            .builder
            .build_alloca(state.i32_type, "list_extend_i")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(index_ptr, state.i32_type.const_zero())
            .map_err(builder_error)?;
        emit_counted_loop(state, "list_extend", index_ptr, length, |state| {
            let index = state
                .builder
                .build_load(state.i32_type, index_ptr, "list_extend_index")
                .map_err(builder_error)?
                .into_int_value();
            let item = emit_list_load_index(state, unit, source.runtime, index)?;
            emit_list_append_value(state, unit, target, item)
        })?;
    } else {
        return Err(error_at(
            instruction,
            "LIST_EXTEND source is not a supported list value",
        ));
    }
    push_value_info(state, unit, target_info)
}

pub(crate) fn emit_binary_subscr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let known_slice_id = unit.known_slice_stack.last().copied().flatten();
    let index_info = pop_value_info(state, unit)?;
    let index = index_info.runtime;
    let container = pop_value_info(state, unit)?;

    if known_or_const_tag(index_info, TAG_SLICE) {
        let slice_value = emit_list_slice(
            state,
            unit,
            instruction,
            container.runtime,
            index,
            known_slice_id,
        )?;
        return push_value(state, unit, slice_value);
    }

    match container
        .known_tag
        .or_else(|| container.runtime.tag().get_zero_extended_constant())
    {
        Some(TAG_DICT) => {
            if !state.uses_dict {
                return Err(error_at(instruction, "dict subscript on non-dict value"));
            }
            let value = emit_dict_load_key(state, unit, container.runtime, index, Some(instruction))
                .map_err(|msg| error_at(instruction, msg))?;
            push_value(state, unit, value)
        }
        Some(TAG_STRING) => {
            let value =
                emit_string_subscript(state, unit, instruction, container.runtime, index.payload())?;
            push_value(state, unit, value)
        }
        Some(_) => {
            if !state.uses_list {
                return Err(error_at(instruction, "list subscript on non-list value"));
            }
            let message = if container.known_tag == Some(TAG_TUPLE) {
                "tuple index out of range"
            } else {
                "list index out of range"
            };
            let index = emit_normalize_list_index(
                state,
                unit,
                container.runtime,
                index.payload(),
                "subscr_index",
                Some((instruction, message)),
            )?;
            let value = emit_list_load_index(state, unit, container.runtime, index)
                .map_err(|msg| error_at(instruction, msg))?;
            push_value(state, unit, value)
        }
        None => {
            let current_block = state
                .builder
                .get_insert_block()
                .ok_or_else(|| error_at(instruction, "missing current block for BINARY_SUBSCR"))?;
            let function = current_block.get_parent().ok_or_else(|| {
                error_at(instruction, "missing current function for BINARY_SUBSCR")
            })?;
            let after_bb = state.context.append_basic_block(function, "subscr_after");
            let value_ptr = state
                .builder
                .build_alloca(state.f64_type, "subscr_value")
                .map_err(builder_error)?;
            let tag_ptr = state
                .builder
                .build_alloca(state.i32_type, "subscr_tag")
                .map_err(builder_error)?;

            let is_slice_index = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    index.tag(),
                    tag_const(state, TAG_SLICE),
                    "subscr_is_slice",
                )
                .map_err(builder_error)?;
            let slice_bb = state.context.append_basic_block(function, "subscr_slice");
            let index_bb = state.context.append_basic_block(function, "subscr_index");
            state
                .builder
                .build_conditional_branch(is_slice_index, slice_bb, index_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(slice_bb);
            if let Some(slots) = resolve_slice_slots(unit, index, known_slice_id) {
                let operands = emit_load_slice_operands(state, slots)?;
                let slice_value =
                    emit_list_slice_operands(state, unit, instruction, container.runtime, operands)?;
                state
                    .builder
                    .build_store(value_ptr, slice_value.payload())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_store(tag_ptr, slice_value.tag())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else {
                // No compile-time slice state exists for this value, so a slice
                // tag can never reach this branch at runtime.
                state
                    .builder
                    .build_call(
                        state.exit_fn,
                        &[state.i32_type.const_int(1, false).into()],
                        "unsupported_dynamic_slice",
                    )
                    .map_err(builder_error)?;
                state.builder.build_unreachable().map_err(builder_error)?;
            }

            state.builder.position_at_end(index_bb);

            // A string is a container too, and here its tag is only known at
            // runtime -- a parameter, or something read out of another
            // container. Settle it with the same compare the known-tag arm
            // above makes at compile time, so it cannot reach the list path.
            let string_bb = state.context.append_basic_block(function, "subscr_string");
            let other_bb = state.context.append_basic_block(function, "subscr_other");
            let is_string = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    container.runtime.tag(),
                    tag_const(state, TAG_STRING),
                    "subscr_is_string",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_string, string_bb, other_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(string_bb);
            let string_value =
                emit_string_subscript(state, unit, instruction, container.runtime, index.payload())?;
            state
                .builder
                .build_store(value_ptr, string_value.payload())
                .map_err(builder_error)?;
            state
                .builder
                .build_store(tag_ptr, string_value.tag())
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(other_bb);

            if state.uses_dict && state.uses_list {
                let dict_bb = state.context.append_basic_block(function, "subscr_dict");
                let list_bb = state.context.append_basic_block(function, "subscr_list");
                let is_dict = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        container.runtime.tag(),
                        tag_const(state, TAG_DICT),
                        "subscr_is_dict",
                    )
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_conditional_branch(is_dict, dict_bb, list_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(dict_bb);
                let dict_value = emit_dict_load_key(state, unit, container.runtime, index, Some(instruction))
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_store(value_ptr, dict_value.payload())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_store(tag_ptr, dict_value.tag())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(list_bb);
                let list_index = emit_normalize_list_index(
                    state,
                    unit,
                    container.runtime,
                    index.payload(),
                    "subscr_index",
                    Some((instruction, "list index out of range")),
                )?;
                let list_value = emit_list_load_index(state, unit, container.runtime, list_index)
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_store(value_ptr, list_value.payload())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_store(tag_ptr, list_value.tag())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_dict {
                let dict_value = emit_dict_load_key(state, unit, container.runtime, index, Some(instruction))
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_store(value_ptr, dict_value.payload())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_store(tag_ptr, dict_value.tag())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_list {
                let list_index = emit_normalize_list_index(
                    state,
                    unit,
                    container.runtime,
                    index.payload(),
                    "subscr_index",
                    Some((instruction, "list index out of range")),
                )?;
                let list_value = emit_list_load_index(state, unit, container.runtime, list_index)
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_store(value_ptr, list_value.payload())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_store(tag_ptr, list_value.tag())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else {
                // Neither table exists in this program, so the string branch
                // above is the only one a real value can take. Trap rather than
                // read a dummy table, the way the slice branch does.
                state
                    .builder
                    .build_call(
                        state.exit_fn,
                        &[state.i32_type.const_int(1, false).into()],
                        "subscr_not_a_container",
                    )
                    .map_err(builder_error)?;
                state.builder.build_unreachable().map_err(builder_error)?;
            }

            if state.uses_dict && state.uses_list {
                let _ = slice_bb;
                let _ = index_bb;
            }

            state.builder.position_at_end(after_bb);
            let value = state
                .builder
                .build_load(state.f64_type, value_ptr, "subscr_value_load")
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_load(state.i32_type, tag_ptr, "subscr_tag_load")
                .map_err(builder_error)?
                .into_int_value();
            push_value(state, unit, RuntimeValue::new(value, tag))
        }
    }
}

pub(crate) fn emit_store_subscr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let index_info = pop_value_info(state, unit)?;
    let index = index_info.runtime;
    let container = pop_value_info(state, unit)?;
    let value = pop_value(state, unit)?;

    if known_or_const_tag(index_info, TAG_SLICE) {
        return Err(error_at(
            instruction,
            "slice assignment is not yet supported",
        ));
    }

    match container
        .known_tag
        .or_else(|| container.runtime.tag().get_zero_extended_constant())
    {
        Some(TAG_DICT) => {
            if !state.uses_dict {
                return Err(error_at(instruction, "dict store on non-dict value"));
            }
            emit_dict_store_key(state, unit, container.runtime, index, value)
                .map_err(|msg| error_at(instruction, msg))
        }
        Some(_) => {
            if !state.uses_list {
                return Err(error_at(instruction, "list store on non-list value"));
            }
            let index = emit_normalize_list_index(
                state,
                unit,
                container.runtime,
                index.payload(),
                "store_subscr_index",
                Some((instruction, "list assignment index out of range")),
            )?;
            emit_list_store_index(state, unit, container.runtime, index, value)
                .map_err(|msg| error_at(instruction, msg))
        }
        None => {
            let current_block = state
                .builder
                .get_insert_block()
                .ok_or_else(|| error_at(instruction, "missing current block for STORE_SUBSCR"))?;
            let function = current_block.get_parent().ok_or_else(|| {
                error_at(instruction, "missing current function for STORE_SUBSCR")
            })?;
            let after_bb = state
                .context
                .append_basic_block(function, "store_subscr_after");

            let is_slice = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    index.tag(),
                    tag_const(state, TAG_SLICE),
                    "store_subscr_is_slice",
                )
                .map_err(builder_error)?;
            let slice_bb = state
                .context
                .append_basic_block(function, "store_subscr_slice");
            let index_bb = state
                .context
                .append_basic_block(function, "store_subscr_index");
            state
                .builder
                .build_conditional_branch(is_slice, slice_bb, index_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(slice_bb);
            state
                .builder
                .build_call(
                    state.exit_fn,
                    &[state.i32_type.const_int(1, false).into()],
                    "unsupported_slice_assign",
                )
                .map_err(builder_error)?;
            state.builder.build_unreachable().map_err(builder_error)?;

            state.builder.position_at_end(index_bb);

            if state.uses_dict && state.uses_list {
                let dict_bb = state
                    .context
                    .append_basic_block(function, "store_subscr_dict");
                let list_bb = state
                    .context
                    .append_basic_block(function, "store_subscr_list");
                let is_dict = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        container.runtime.tag(),
                        tag_const(state, TAG_DICT),
                        "store_subscr_is_dict",
                    )
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_conditional_branch(is_dict, dict_bb, list_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(dict_bb);
                emit_dict_store_key(state, unit, container.runtime, index, value)
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(list_bb);
                let list_index = emit_normalize_list_index(
                    state,
                    unit,
                    container.runtime,
                    index.payload(),
                    "store_subscr_index",
                    Some((instruction, "list assignment index out of range")),
                )?;
                emit_list_store_index(state, unit, container.runtime, list_index, value)
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_dict {
                emit_dict_store_key(state, unit, container.runtime, index, value)
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_list {
                let list_index = emit_normalize_list_index(
                    state,
                    unit,
                    container.runtime,
                    index.payload(),
                    "store_subscr_index",
                    Some((instruction, "list assignment index out of range")),
                )?;
                emit_list_store_index(state, unit, container.runtime, list_index, value)
                    .map_err(|msg| error_at(instruction, msg))?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else {
                return Err(error_at(
                    instruction,
                    "STORE_SUBSCR requires list or dict support",
                ));
            }

            state.builder.position_at_end(after_bb);
            Ok(())
        }
    }
}

pub(crate) fn emit_list_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    match name {
        "append" => {
            if args.len() != 1 {
                return Err(error_at(instruction, "append expects one argument"));
            }
            emit_list_append_value(state, unit, receiver, args[0].runtime)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "pop" => {
            if args.len() > 1 {
                return Err(error_at(instruction, "pop expects at most one argument"));
            }
            let value = if args.is_empty() {
                emit_list_pop_value(state, unit, instruction, receiver)?
            } else {
                emit_list_pop_at_index(state, unit, receiver, args[0].runtime)?
            };
            push_value(state, unit, value)
        }
        "count" => {
            if args.len() != 1 {
                return Err(error_at(instruction, "count expects one argument"));
            }
            let value = emit_list_count_value(state, unit, receiver, args[0].runtime)?;
            push_int(state, unit, value)
        }
        "index" => {
            if args.len() != 1 {
                return Err(error_at(instruction, "index expects one argument"));
            }
            let value = emit_list_index_value(state, unit, receiver, args[0].runtime)?;
            push_int(state, unit, value)
        }
        "sort" => {
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    "sort currently supports no arguments",
                ));
            }
            emit_list_sort(state, unit, receiver)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "reverse" => {
            if !args.is_empty() {
                return Err(error_at(
                    instruction,
                    "reverse currently supports no arguments",
                ));
            }
            emit_list_reverse_in_place(state, unit, receiver)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "insert" => {
            if args.len() != 2 {
                return Err(error_at(instruction, "insert expects two arguments"));
            }
            emit_list_insert(state, unit, receiver, args[0].runtime, args[1].runtime)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "remove" => {
            if args.len() != 1 {
                return Err(error_at(instruction, "remove expects one argument"));
            }
            emit_list_remove(state, unit, instruction, receiver, args[0].runtime)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "clear" => {
            if !args.is_empty() {
                return Err(error_at(instruction, "clear expects no arguments"));
            }
            emit_list_clear(state, unit, receiver)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "extend" => {
            if args.len() != 1 {
                return Err(error_at(instruction, "extend expects one argument"));
            }
            emit_list_extend_method(state, unit, receiver, args[0].runtime)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        _ => Err(error_at(
            instruction,
            format!("list method '{name}' is not supported"),
        )),
    }
}

/// `int(x)` / `float(x)`.
///
/// A string has to be parsed; anything else is already a number and only needs
/// truncating, for `int`. The two used to share the truncating path, which read
/// a string's table id as its value.
pub(crate) fn emit_numeric_conversion<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    arg: StackValueInfo<'ctx>,
    want_int: bool,
) -> Result<FloatValue<'ctx>, String> {
    // `int` truncates toward zero; `float` of a number is already the answer.
    let truncate = |state: &mut CompilerState<'ctx>,
                    value: FloatValue<'ctx>|
     -> Result<FloatValue<'ctx>, String> {
        if !want_int {
            return Ok(value);
        }
        let whole = state
            .builder
            .build_float_to_signed_int(value, state.i32_type, "int_cast")
            .map_err(builder_error)?;
        state
            .builder
            .build_signed_int_to_float(whole, state.f64_type, "int_cast_f64")
            .map_err(builder_error)
    };

    match arg
        .known_tag
        .or_else(|| arg.runtime.tag().get_zero_extended_constant())
    {
        Some(TAG_STRING) => emit_string_to_number(state, unit, instruction, arg.runtime, want_int),
        Some(_) => truncate(state, arg.runtime.payload()),
        None => {
            // The tag is only known at runtime -- a parameter, or a value out of
            // a container. Branch on it rather than assuming a number.
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| error_at(instruction, "no current function for int()/float()"))?;
            let result_ptr = state
                .builder
                .build_alloca(state.f64_type, "convert_result")
                .map_err(builder_error)?;
            let string_bb = state.context.append_basic_block(function, "convert_string");
            let number_bb = state.context.append_basic_block(function, "convert_number");
            let after_bb = state.context.append_basic_block(function, "convert_after");
            let is_string = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    arg.runtime.tag(),
                    tag_const(state, TAG_STRING),
                    "convert_is_string",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_string, string_bb, number_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(string_bb);
            let parsed = emit_string_to_number(state, unit, instruction, arg.runtime, want_int)?;
            state
                .builder
                .build_store(result_ptr, parsed)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(number_bb);
            let truncated = truncate(state, arg.runtime.payload())?;
            state
                .builder
                .build_store(result_ptr, truncated)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(after_bb);
            Ok(state
                .builder
                .build_load(state.f64_type, result_ptr, "convert_result_load")
                .map_err(builder_error)?
                .into_float_value())
        }
    }
}

/// `count` / `index` on a receiver whose type is only known at runtime.
///
/// Both `str` and `list` define these names. Choosing by name alone picked
/// `list`, which then read the list tables with a string id -- a wrong answer
/// followed by a segfault. The tag travels with the value, so the choice can be
/// deferred to a single compare against `TAG_STRING`. Both arms produce a
/// number, so only the payload has to be merged.
pub(crate) fn emit_shared_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    if args.len() != 1 {
        return Err(error_at(
            instruction,
            format!("{name} expects one argument, got {}", args.len()),
        ));
    }
    let needle = args[0].runtime;

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, format!("no current function for '{name}'")))?;
    let result_ptr = state
        .builder
        .build_alloca(state.f64_type, "shared_result")
        .map_err(builder_error)?;
    let string_bb = state.context.append_basic_block(function, "shared_string");
    let list_bb = state.context.append_basic_block(function, "shared_list");
    let after_bb = state.context.append_basic_block(function, "shared_after");

    let is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            receiver.tag(),
            tag_const(state, TAG_STRING),
            "shared_is_string",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_string, string_bb, list_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(string_bb);
    let string_result = if name == "count" {
        emit_string_count(state, receiver, needle)?
    } else {
        emit_string_index_of(state, unit, instruction, receiver, needle)?
    };
    state
        .builder
        .build_store(result_ptr, string_result.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(list_bb);
    if state.uses_list {
        let list_result = if name == "count" {
            emit_list_count_value(state, unit, receiver, needle)?
        } else {
            emit_list_index_value(state, unit, receiver, needle)?
        };
        state
            .builder
            .build_store(result_ptr, list_result)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    } else {
        // No lists in this program, so the tables are dummies and the receiver
        // had nowhere to come from. Trap rather than read them.
        state
            .builder
            .build_call(
                state.exit_fn,
                &[state.i32_type.const_int(1, false).into()],
                "shared_not_string_exit",
            )
            .map_err(builder_error)?;
        state.builder.build_unreachable().map_err(builder_error)?;
    }

    state.builder.position_at_end(after_bb);
    let result = state
        .builder
        .build_load(state.f64_type, result_ptr, "shared_result_load")
        .map_err(builder_error)?
        .into_float_value();
    // A count and an offset are Python ints whichever arm produced them.
    push_int(state, unit, result)
}

pub(crate) fn emit_len_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    value: StackValueInfo<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    if known_or_const_tag(value, TAG_STRING) {
        if let Some(id) = value
            .known_string_id
            .or_else(|| const_string_id(state, value.runtime.payload()))
        {
            return Ok(state
                .f64_type
                .const_float(state.string_values[id].chars().count() as f64));
        }
        // Runtime string: read its length from the heap table.
        let length = emit_string_char_count(state, value.runtime.payload())?;
        return state
            .builder
            .build_unsigned_int_to_float(length, state.f64_type, "len_string_f64")
            .map_err(builder_error);
    }
    let len = match value
        .known_tag
        .or_else(|| value.runtime.tag().get_zero_extended_constant())
    {
        Some(TAG_DICT) => {
            if !state.uses_dict {
                return Err("len on non-dict value without dict support".to_owned());
            }
            emit_dict_length(state, unit, value.runtime)?
        }
        Some(_) => {
            if !state.uses_list {
                return Err("len on non-list value without list support".to_owned());
            }
            emit_list_length(state, unit, value.runtime)?
        }
        None => {
            let current_block = state
                .builder
                .get_insert_block()
                .ok_or_else(|| "missing current block for len".to_owned())?;
            let function = current_block
                .get_parent()
                .ok_or_else(|| "missing current function for len".to_owned())?;
            let after_bb = state.context.append_basic_block(function, "len_after");
            let len_ptr = state
                .builder
                .build_alloca(state.i32_type, "len_result")
                .map_err(builder_error)?;

            // A string's length lives in the string table, not in the list or
            // dict tables. Without this branch `len(x)` on a value whose tag is
            // only known at runtime -- an environment lookup, or a function
            // returning a string on some paths -- took the list path and
            // evaluated to 0.
            let string_bb = state.context.append_basic_block(function, "len_string_dyn");
            let non_string_bb = state
                .context
                .append_basic_block(function, "len_non_string");
            let is_string = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.runtime.tag(),
                    tag_const(state, TAG_STRING),
                    "len_is_string",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_string, string_bb, non_string_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(string_bb);
            let dyn_len = emit_string_char_count(state, value.runtime.payload())?;
            state
                .builder
                .build_store(len_ptr, dyn_len)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(non_string_bb);
            if state.uses_dict && state.uses_list {
                let dict_bb = state.context.append_basic_block(function, "len_dict");
                let list_bb = state.context.append_basic_block(function, "len_list");
                let is_dict = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        value.runtime.tag(),
                        tag_const(state, TAG_DICT),
                        "len_is_dict",
                    )
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_conditional_branch(is_dict, dict_bb, list_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(dict_bb);
                let dict_len = emit_dict_length(state, unit, value.runtime)?;
                state
                    .builder
                    .build_store(len_ptr, dict_len)
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;

                state.builder.position_at_end(list_bb);
                let list_len = emit_list_length(state, unit, value.runtime)?;
                state
                    .builder
                    .build_store(len_ptr, list_len)
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_dict {
                let dict_len = emit_dict_length(state, unit, value.runtime)?;
                state
                    .builder
                    .build_store(len_ptr, dict_len)
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else if state.uses_list {
                let list_len = emit_list_length(state, unit, value.runtime)?;
                state
                    .builder
                    .build_store(len_ptr, list_len)
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            } else {
                // Only strings are possible here, and the string branch above
                // already handled them; this path is unreachable at runtime.
                state
                    .builder
                    .build_store(len_ptr, state.i32_type.const_zero())
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_unconditional_branch(after_bb)
                    .map_err(builder_error)?;
            }

            state.builder.position_at_end(after_bb);
            state
                .builder
                .build_load(state.i32_type, len_ptr, "len_result_load")
                .map_err(builder_error)?
                .into_int_value()
        }
    };
    state
        .builder
        .build_unsigned_int_to_float(len, state.f64_type, "len_f64")
        .map_err(builder_error)
}

/// `sum(xs)`. `pyib_list_sum` in runtime/containers.c.
pub(crate) fn emit_list_sum<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // The tag comes back through an out-parameter, like `min`/`max`'s: whether
    // the answer is an int depends on every element, which only the scan sees.
    let tag_slot = state
        .builder
        .build_alloca(state.i32_type, "list_sum_tag")
        .map_err(builder_error)?;
    let total = state
        .builder
        .build_call(
            state.rt.get("pyib_list_sum"),
            &[list.payload().into(), tag_slot.into()],
            "list_sum",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_sum returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "list_sum_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(total, tag))
}

/// `min(xs)` / `max(xs)`. `pyib_list_min_max` in runtime/containers.c.
///
/// The winner's tag comes back through an out-parameter rather than the return
/// value: `min` of a list of strings is a string, so the payload alone would be
/// a bare table id.
pub(crate) fn emit_list_min_max<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    want_max: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let tag_slot = state
        .builder
        .build_alloca(state.i32_type, "list_min_max_tag")
        .map_err(builder_error)?;
    let value = state
        .builder
        .build_call(
            state.rt.get("pyib_list_min_max"),
            &[
                list.payload().into(),
                state.context.bool_type().const_int(want_max as u64, false).into(),
                tag_slot.into(),
            ],
            "list_min_max",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_list_min_max returned void".to_owned())?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "list_min_max_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue::new(value, tag))
}

pub(crate) fn emit_load_attr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let name = extract_name(instruction)
        .ok_or_else(|| error_at(instruction, "unable to resolve attribute name"))?;

    // `mymod.thing`: the preceding LOAD_NAME left a module marker instead of a
    // value, so resolve the qualified symbol and bind it as if it had been
    // named directly.
    if let Some(CallTarget::ModuleRef(source)) = unit.call_targets.last().cloned() {
        unit.call_targets.pop();
        // `pkg.sub.thing`: `import pkg.sub` binds only `pkg`, so the submodule
        // is reached by attribute access. Push a fresh marker and let the next
        // LOAD_ATTR resolve the member, the same way `os.path.join` chains.
        let nested = format!("{source}.{name}");
        if state.known_modules.contains(&nested) {
            push_call_target(unit, CallTarget::ModuleRef(nested));
            return Ok(());
        }
        // Through `resolve_symbol` rather than a bare `qualify`, because the
        // member may be one the module imported rather than defined: reading
        // `pkg.f` where `pkg` did `from .impl import f` has to follow that
        // alias the same way a bare `f` inside `pkg` would.
        let qualified = state.resolve_symbol(&source, &name);
        if state.function_names.contains(&qualified) {
            push_call_target(unit, CallTarget::UserFunction(qualified));
            return Ok(());
        }
        if state.classes.contains_key(&qualified) {
            push_call_target(unit, CallTarget::Class(qualified));
            return Ok(());
        }
        if let Some((value, tag)) = state.module_globals.get(&qualified).copied() {
            return emit_load_global_slot(state, unit, value, tag);
        }
        if is_builtin_module(&source) {
            return emit_builtin_member(state, unit, instruction, &source, &name);
        }
        return Err(error_at(
            instruction,
            format!("module '{source}' has no member '{name}' that pyib can resolve"),
        ));
    }

    // 3.12 sets the low oparg bit for a method-style load (`xs.count(3)` and
    // `obj.m()` push NULL|self); a plain read (`self.count`) does not. That bit
    // is the only reliable way to tell an instance attribute from a builtin
    // method call, since the receiver's tag is usually unknown here -- `self` is
    // a parameter, so it only carries a tag at runtime. Without this split, an
    // attribute named `count`, `index`, or `split` was silently dispatched to
    // the list/string method path and evaluated to 0.
    let method_style =
        instruction.opname == "LOAD_METHOD" || instruction.arg.is_some_and(|arg| arg & 1 == 1);

    // The method bit alone is not enough: 3.12 sets it for `xs.count(1)` but
    // *not* for `sep.join(parts)`, so a program containing any class would send
    // the latter down the instance-attribute path. When the receiver's tag is
    // known it settles the question outright, so check it first.
    let receiver_tag = unit.known_tag_stack.last().copied().flatten();
    match receiver_tag {
        // A known string receiver settles `count`/`index` too: without this they
        // fall through to the list arm below and index the list tables with a
        // string id.
        Some(TAG_STRING) if is_string_method(&name) || is_shared_string_method(&name) => {
            let receiver = pop_value(state, unit)?;
            push_call_target(unit, CallTarget::StringMethod(name.to_owned()));
            return push_value(state, unit, receiver);
        }
        // A file's contents are its payload, so `.read()` is a retag and
        // `.close()` has nothing to do.
        Some(TAG_FILE) if matches!(name.as_str(), "read" | "close") => {
            let receiver = pop_value(state, unit)?;
            push_call_target(unit, CallTarget::FileMethod(name.to_owned()));
            return push_value(state, unit, receiver);
        }
        Some(TAG_PATH) if is_path_method(&name) => {
            let receiver = pop_value(state, unit)?;
            push_call_target(unit, CallTarget::PathMethod(name.to_owned()));
            return push_value(state, unit, receiver);
        }
        Some(TAG_PATH) => {
            let receiver = pop_value(state, unit)?;
            let value = emit_path_attribute(state, unit, instruction, &name, receiver)?;
            return push_value(state, unit, value);
        }
        Some(TAG_DICT) if is_dict_method(&name) => {
            let receiver = pop_value(state, unit)?;
            push_call_target(unit, CallTarget::DictMethod(name.to_owned()));
            return push_value(state, unit, receiver);
        }
        Some(TAG_ARGPARSER) => {
            let receiver_info = pop_value_info(state, unit)?;
            push_call_target(unit, CallTarget::ArgparserMethod(name.to_owned()));
            return push_value_info(state, unit, receiver_info);
        }
        Some(TAG_LIST) | Some(TAG_TUPLE) if is_list_method(&name) => {
            let receiver = pop_value(state, unit)?;
            push_call_target(unit, CallTarget::ListMethod(name.to_owned()));
            return push_value(state, unit, receiver);
        }
        // The two attributes an exception instance has. Anything else would be
        // a member of a user-defined subclass, which pyib rejects when it
        // collects the class.
        Some(TAG_EXCEPTION) => {
            let receiver = pop_value(state, unit)?;
            let value = emit_exception_attribute(state, instruction, &name, receiver)?;
            return push_value(state, unit, value);
        }
        _ => {}
    }

    // A path method on a receiver whose tag is only known at runtime -- a Path
    // returned from a function, or read out of a container. Safe to decide by
    // name here: `mkdir` and `exists` belong to no other type pyib supports,
    // and a class defining one of them takes precedence below.
    if receiver_tag.is_none()
        && state.uses_paths
        && is_path_method(&name)
        && !state.is_method_name(&name)
    {
        let receiver = pop_value(state, unit)?;
        push_call_target(unit, CallTarget::PathMethod(name.to_owned()));
        return push_value(state, unit, receiver);
    }

    if state.uses_objects() && !method_style {
        // A `@property` read looks exactly like a data load but runs a body.
        if state.is_property_name(&name) {
            let receiver = pop_value(state, unit)?;
            return emit_property_load(state, unit, instruction, &name, receiver);
        }
        if let Some(class_name) = state.unsupported_member(&name) {
            return Err(error_at(
                instruction,
                format!(
                    "'{class_name}.{name}' is a decorated definition or class variable, \
                     which is not supported (only plain methods and instance attributes are)"
                ),
            ));
        }
        let receiver = pop_value(state, unit)?;
        // A Path answering this name has to be considered before assuming an
        // instance; see the note on the class-free case below.
        if state.uses_paths && is_path_attribute(&name) {
            return emit_dynamic_load_attr(state, unit, instruction, &name, receiver);
        }
        let value = emit_object_load_attr(state, unit, &name, receiver)?;
        return push_value(state, unit, value);
    }

    // A `Path` can arrive with no compile-time tag -- returned from a function
    // or method, or read out of a container -- and its attributes live nowhere
    // near an attribute storage. When the name is one a Path answers, decide at
    // runtime rather than assuming. Gated on the program actually building
    // Paths, so a class-free program keeps its clearer compile error.
    if state.uses_paths && !method_style && is_path_attribute(&name) {
        let receiver = pop_value(state, unit)?;
        return emit_dynamic_load_attr(state, unit, instruction, &name, receiver);
    }

    // A method call. Name-based dispatch cannot tell a list from an instance
    // when both define the name, so refuse rather than guess.
    if state.uses_objects() && state.is_method_name(&name) {
        if is_list_method(&name) || is_string_method(&name) {
            return Err(error_at(
                instruction,
                format!(
                    "'{name}' is both a class method and a builtin list/str method; \
                     pyib dispatches methods by name and cannot tell which is meant"
                ),
            ));
        }
        let receiver = pop_value(state, unit)?;
        push_call_target(unit, CallTarget::Method(name.to_owned()));
        return push_value(state, unit, receiver);
    }

    // `count`/`index` are defined by both `str` and `list`, and nothing above
    // settled which this is -- the receiver is a parameter, or came out of a
    // container. Its tag is known at runtime even though it is not known here,
    // so defer the choice rather than assuming list.
    if is_shared_string_method(&name) {
        let receiver = pop_value(state, unit)?;
        push_call_target(unit, CallTarget::SharedMethod(name.to_owned()));
        return push_value(state, unit, receiver);
    }
    if is_list_method(&name) {
        let receiver = pop_value(state, unit)?;
        push_call_target(unit, CallTarget::ListMethod(name.to_owned()));
        return push_value(state, unit, receiver);
    }
    if is_string_method(&name) {
        let receiver = pop_value(state, unit)?;
        push_call_target(unit, CallTarget::StringMethod(name.to_owned()));
        return push_value(state, unit, receiver);
    }
    if name == "format" {
        push_call_target(unit, CallTarget::Format);
        Ok(())
    } else {
        Err(error_at(
            instruction,
            format!("attribute '{name}' is not supported by native lowering"),
        ))
    }
}
