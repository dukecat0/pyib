use super::*;

// Exception handling for the Python 3.12 "zero-cost" model.
//
// CPython 3.12 has no SETUP_FINALLY/POP_BLOCK opcodes; instead each code object
// carries an exception table mapping instruction ranges to handler offsets. When
// an instruction inside a covered range raises, the interpreter unwinds the value
// stack to the recorded depth, pushes the exception, and jumps to the handler.
//
// An exception *class* is an integer type code (see `ExceptionClasses`); an
// exception *instance* is an id into the `pyib_exc_*` tables, which hold the
// class code, the message, the args tuple, and `__cause__`. Four module-level
// globals drive control flow:
//   * `pyib_exc_type`          - class code of the exception propagating, or 0.
//   * `pyib_exc_value`         - instance id to go with it.
//   * `pyib_exc_current`       - class code of the exception being handled,
//                                used by RERAISE (and bare `raise`).
//   * `pyib_exc_current_value` - instance id to go with that.
//
// A raising instruction (division by zero, an out-of-range index, a missing dict
// key, RAISE_VARARGS, or a user-function call that propagated) sets the pair and
// then transfers control to the enclosing handler's landing pad, or returns from
// the function to propagate to the caller. The landing pad unwinds the stack,
// pushes the exception instance, clears `pyib_exc_type`, and branches to the
// handler block.

pub(crate) const EXC_CODE_EXCEPTION: u64 = 1;
pub(crate) const EXC_CODE_ZERO_DIVISION: u64 = 2;
pub(crate) const EXC_CODE_VALUE: u64 = 3;
pub(crate) const EXC_CODE_INDEX: u64 = 5;
pub(crate) const EXC_CODE_KEY: u64 = 6;
pub(crate) const EXC_CODE_ASSERTION: u64 = 11;
pub(crate) const EXC_CODE_ARITHMETIC: u64 = 12;
pub(crate) const EXC_CODE_LOOKUP: u64 = 13;
/// `__cause__` of an exception raised without `from`.
pub(crate) const EXC_NO_CAUSE: u64 = u32::MAX as u64;
pub(crate) const INITIAL_EXC_TABLE_CAPACITY: u64 = 64;

/// The builtin classes, in code order starting at 1: `(name, parent code)`.
/// `BaseException` and `Exception` share code 1 -- nothing pyib models sits
/// between them -- so `except Exception` catches everything, as it did before
/// the hierarchy became a real parent chain.
static BUILTIN_EXCEPTIONS: &[(&str, u64)] = &[
    ("Exception", 0),
    ("ZeroDivisionError", EXC_CODE_ARITHMETIC),
    ("ValueError", EXC_CODE_EXCEPTION),
    ("TypeError", EXC_CODE_EXCEPTION),
    ("IndexError", EXC_CODE_LOOKUP),
    ("KeyError", EXC_CODE_LOOKUP),
    ("RuntimeError", EXC_CODE_EXCEPTION),
    ("StopIteration", EXC_CODE_EXCEPTION),
    ("OverflowError", EXC_CODE_ARITHMETIC),
    ("NameError", EXC_CODE_EXCEPTION),
    ("AssertionError", EXC_CODE_EXCEPTION),
    ("ArithmeticError", EXC_CODE_EXCEPTION),
    ("LookupError", EXC_CODE_EXCEPTION),
];

/// The names a program can write for a builtin exception class, `BaseException`
/// included -- which has no row of its own because it shares `Exception`'s code.
///
/// For `Symbols`, so the lowerer can tell `except ValueError` from a global
/// load without knowing what a class code is.
pub(crate) fn builtin_exception_names() -> HashSet<String> {
    BUILTIN_EXCEPTIONS
        .iter()
        .map(|(name, _)| (*name).to_owned())
        .chain(std::iter::once("BaseException".to_owned()))
        .collect()
}

/// Fixed strings the exception machinery needs interned before unit
/// compilation freezes the string table: the messages pyib raises with, the
/// empty message an argument-less exception carries, and KeyError's quote.
pub(crate) fn exception_message_texts() -> &'static [&'static str] {
    &[
        "",
        "'",
        "integer division or modulo by zero",
        "integer modulo by zero",
        "division by zero",
        "list index out of range",
        "tuple index out of range",
        "list assignment index out of range",
        "pop from empty list",
        "list.remove(x): x not in list",
        "substring not found",
        "string index out of range",
        // `int(s)`/`float(s)` name the offending text, so these are the prefix
        // of a message finished at runtime rather than the whole of one.
        "invalid literal for int() with base 10: ",
        "could not convert string to float: ",
    ]
}

/// Every exception class the program can name, builtin or user-defined, keyed
/// by the code stored in an instance. Codes index `names`/`parents` directly,
/// so entry 0 is a placeholder for "no class".
#[derive(Clone, Debug, Default)]
pub(crate) struct ExceptionClasses {
    /// Class name per code, for the uncaught-exception report and `repr()`.
    pub(crate) names: Vec<String>,
    /// Parent code per code, 0 where there is none. This is what
    /// `pyib_exc_matches` walks, so a user subclass is caught by a handler for
    /// any of its bases without any of it being special-cased.
    pub(crate) parents: Vec<u64>,
    /// Qualified name -> code, for user-defined subclasses only.
    pub(crate) custom: HashMap<String, u64>,
}

impl ExceptionClasses {
    /// Code for a builtin class named directly in the source.
    pub(crate) fn builtin_code(&self, name: &str) -> Option<u64> {
        if name == "BaseException" {
            return Some(EXC_CODE_EXCEPTION);
        }
        BUILTIN_EXCEPTIONS
            .iter()
            .position(|(candidate, _)| *candidate == name)
            .map(|index| index as u64 + 1)
    }

    /// Code for a user-defined subclass, by qualified name.
    pub(crate) fn custom_code(&self, qualified: &str) -> Option<u64> {
        self.custom.get(qualified).copied()
    }

    pub(crate) fn name(&self, code: u64) -> &str {
        self.names
            .get(code as usize)
            .map(String::as_str)
            .unwrap_or("BaseException")
    }

    /// One past the highest code, i.e. the length of the parent table.
    pub(crate) fn len(&self) -> usize {
        self.parents.len()
    }
}

/// The bare class name in `mymod:Outer.Inner`, which is how a class is written
/// in the source and how its exceptions print.
fn simple_class_name(qualified: &str) -> &str {
    qualified
        .rsplit(|character| character == ':' || character == '.')
        .next()
        .unwrap_or(qualified)
}

/// Build the class table: the builtins, then every user class that inherits
/// (directly or transitively) from one of them.
///
/// A subclass that defines members is rejected rather than quietly reduced to a
/// bare type code: pyib models an exception as `(class, message, args)`, so a
/// custom `__init__` or method would silently not run.
pub(crate) fn collect_exception_classes(
    classes: &HashMap<String, ClassInfo>,
) -> Result<ExceptionClasses, String> {
    let mut table = ExceptionClasses {
        names: vec!["BaseException".to_owned()],
        parents: vec![0],
        custom: HashMap::new(),
    };
    for (name, parent) in BUILTIN_EXCEPTIONS {
        table.names.push((*name).to_owned());
        table.parents.push(*parent);
    }

    // Names sorted so codes do not depend on HashMap iteration order, and
    // repeated until nothing new resolves so a subclass of a subclass lands
    // whichever order the two are declared in.
    let mut names: Vec<&String> = classes.keys().collect();
    names.sort();
    loop {
        let mut progressed = false;
        for name in &names {
            if table.custom.contains_key(*name) {
                continue;
            }
            let info = &classes[*name];
            // Bases arrive qualified (`mymod:Exception`), and a nested one
            // carries dots as well, so both separators are stripped to reach
            // the bare class name a builtin is known by.
            let Some(parent) = info.bases.iter().find_map(|base| {
                table
                    .builtin_code(simple_class_name(base))
                    .or_else(|| table.custom_code(base))
            }) else {
                continue;
            };
            if !info.methods.is_empty()
                || !info.properties.is_empty()
                || !info.unsupported.is_empty()
            {
                return Err(format!(
                    "exception class '{name}' defines members, which pyib cannot model \
                     (an exception carries only its class, message, and args)"
                ));
            }
            let code = table.parents.len() as u64;
            table.names.push(simple_class_name(name).to_owned());
            table.parents.push(parent);
            table.custom.insert((*name).clone(), code);
            progressed = true;
        }
        if !progressed {
            break;
        }
    }
    Ok(table)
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
///
/// The rule itself lives in `ir::lower`, where the lowerer also needs it to
/// decide where a block ends: both paths have to agree about which handler an
/// offset belongs to, and a second copy here is exactly how they would stop.
pub(crate) fn covering_entry(unit: &UnitState<'_>, offset: usize) -> Option<ExceptionEntry> {
    crate::ir::lower::covering_entry(&unit.exc_table, offset).cloned()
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

/// Record the exception now in flight: class code plus instance id. Every raise
/// site goes through here so the two globals cannot drift apart.
pub(crate) fn store_raised<'ctx>(
    state: &CompilerState<'ctx>,
    code: IntValue<'ctx>,
    instance: IntValue<'ctx>,
) -> Result<(), String> {
    store_exc_type(state, code)?;
    state
        .builder
        .build_store(state.exc_value_ptr, instance)
        .map_err(builder_error)?;
    Ok(())
}

/// Slot holding one field of exception instance `id`.
pub(crate) fn emit_exc_field_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    table_ptr: PointerValue<'ctx>,
    id: IntValue<'ctx>,
    name: &str,
) -> Result<PointerValue<'ctx>, String> {
    emit_id_table_slot(state, table_ptr, state.i32_type.into(), id, name)
}

pub(crate) fn emit_exc_field<'ctx>(
    state: &CompilerState<'ctx>,
    table_ptr: PointerValue<'ctx>,
    id: IntValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    let ptr = emit_exc_field_ptr(state, table_ptr, id, name)?;
    Ok(state
        .builder
        .build_load(state.i32_type, ptr, name)
        .map_err(builder_error)?
        .into_int_value())
}

pub(crate) fn emit_exc_value_field<'ctx>(
    state: &CompilerState<'ctx>,
    table_ptr: PointerValue<'ctx>,
    id: IntValue<'ctx>,
    name: &str,
) -> Result<FloatValue<'ctx>, String> {
    let ptr = emit_id_table_slot(state, table_ptr, state.f64_type.into(), id, name)?;
    Ok(state
        .builder
        .build_load(state.f64_type, ptr, name)
        .map_err(builder_error)?
        .into_float_value())
}

/// The class code carried by a TAG_EXC_CLASS payload. A class named in the
/// source is a constant, and keeping it one matters: the message rendering
/// asks whether the code is KeyError, which only a constant can answer.
pub(crate) fn exception_code_value<'ctx>(
    state: &CompilerState<'ctx>,
    value: FloatValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    match value.get_constant() {
        Some((raw, _)) if raw >= 0.0 && raw.fract() == 0.0 => {
            Ok(state.i32_type.const_int(raw as u64, false))
        }
        _ => float_to_i32(state, value, name),
    }
}

/// Class code of the exception instance carried by `value` (a TAG_EXCEPTION
/// payload).
pub(crate) fn emit_exception_code<'ctx>(
    state: &CompilerState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    // exception table id
    let id = emit_id_index(state, value, "exc_instance_id")?;
    emit_exc_field(state, state.exc_codes_ptr, id, "exc_code")
}

/// Emit the body of `pyib_new_exception(code, message, args) -> id`: take the
/// next instance id, grow the tables if needed, and fill the four columns.
pub(crate) fn emit_new_exception_function<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<(), String> {
    let function = state.new_exception_fn;
    let entry_bb = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry_bb);
    let code = function
        .get_nth_param(0)
        .ok_or_else(|| "pyib_new_exception is missing its code parameter".to_owned())?
        .into_int_value();
    let message = function
        .get_nth_param(1)
        .ok_or_else(|| "pyib_new_exception is missing its message parameter".to_owned())?
        .into_float_value();
    let args = function
        .get_nth_param(2)
        .ok_or_else(|| "pyib_new_exception is missing its args parameter".to_owned())?
        .into_float_value();

    let id = state
        .builder
        .build_load(state.i32_type, state.next_exc_id_ptr, "exc_id")
        .map_err(builder_error)?
        .into_int_value();
    let next = state
        .builder
        .build_int_add(id, state.i32_type.const_int(1, false), "next_exc_id")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(state.next_exc_id_ptr, next)
        .map_err(builder_error)?;
    emit_grow_id_table(
        state,
        id,
        state.exc_table_capacity_ptr,
        &[state.exc_messages_ptr, state.exc_args_ptr],
        &[
            state.exc_codes_ptr,
            state.exc_causes_ptr,
        ],
        INITIAL_EXC_TABLE_CAPACITY,
        "exc",
    )?;
    for (table, value, name) in [
        (state.exc_codes_ptr, code, "exc_new_code"),
        (
            state.exc_causes_ptr,
            state.i32_type.const_int(EXC_NO_CAUSE, false),
            "exc_new_cause",
        ),
    ] {
        let slot = emit_exc_field_ptr(state, table, id, name)?;
        state
            .builder
            .build_store(slot, value)
            .map_err(builder_error)?;
    }
    for (table, value, name) in [
        (state.exc_messages_ptr, message, "exc_new_message"),
        (state.exc_args_ptr, args, "exc_new_args"),
    ] {
        let slot = emit_id_table_slot(state, table, state.f64_type.into(), id, name)?;
        state
            .builder
            .build_store(slot, value)
            .map_err(builder_error)?;
    }
    state.builder.build_return(Some(&id)).map_err(builder_error)?;
    Ok(())
}

/// Emit the body of `pyib_exc_matches(exc_code, cls_code) -> i1`: walk the
/// exception's parent chain looking for the handler's class. One loop covers
/// the builtin hierarchy and user-defined subclasses alike.
pub(crate) fn emit_exc_matches_function<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<(), String> {
    let function = state.exc_matches_fn;
    let entry_bb = state.context.append_basic_block(function, "entry");
    let loop_bb = state.context.append_basic_block(function, "walk");
    let next_bb = state.context.append_basic_block(function, "walk_next");
    let found_bb = state.context.append_basic_block(function, "matched");
    let done_bb = state.context.append_basic_block(function, "done");
    state.builder.position_at_end(entry_bb);

    let exc_code = function
        .get_nth_param(0)
        .ok_or_else(|| "pyib_exc_matches is missing its exception parameter".to_owned())?
        .into_int_value();
    let cls_code = function
        .get_nth_param(1)
        .ok_or_else(|| "pyib_exc_matches is missing its class parameter".to_owned())?
        .into_int_value();
    let result_ptr = state
        .builder
        .build_alloca(state.context.bool_type(), "match_result")
        .map_err(builder_error)?;
    let current_ptr = state
        .builder
        .build_alloca(state.i32_type, "match_current")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, state.context.bool_type().const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(current_ptr, exc_code)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(loop_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(loop_bb);
    let current = state
        .builder
        .build_load(state.i32_type, current_ptr, "match_code")
        .map_err(builder_error)?
        .into_int_value();
    // Code 0 is "no parent", and a code past the table cannot be a class we
    // know -- either ends the walk.
    let in_range = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::ULT,
            current,
            state
                .i32_type
                .const_int(state.exc_classes.len() as u64, false),
            "match_in_range",
        )
        .map_err(builder_error)?;
    let non_zero = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            current,
            state.i32_type.const_zero(),
            "match_non_zero",
        )
        .map_err(builder_error)?;
    let keep_walking = state
        .builder
        .build_and(in_range, non_zero, "match_keep_walking")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(keep_walking, next_bb, done_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(next_bb);
    let hit = state
        .builder
        .build_int_compare(inkwell::IntPredicate::EQ, current, cls_code, "match_hit")
        .map_err(builder_error)?;
    let climb_bb = state.context.append_basic_block(function, "walk_climb");
    state
        .builder
        .build_conditional_branch(hit, found_bb, climb_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(climb_bb);
    let parents_type = state
        .i32_type
        .array_type(state.exc_classes.len().max(1) as u32);
    let parent_slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                parents_type,
                state.exc_parents_ptr,
                &[state.i32_type.const_zero(), current],
                "match_parent_slot",
            )
            .map_err(builder_error)?
    };
    let parent = state
        .builder
        .build_load(state.i32_type, parent_slot, "match_parent")
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_store(current_ptr, parent)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(loop_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(found_bb);
    state
        .builder
        .build_store(result_ptr, state.context.bool_type().const_int(1, false))
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(done_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(done_bb);
    let result = state
        .builder
        .build_load(state.context.bool_type(), result_ptr, "match_load")
        .map_err(builder_error)?;
    state
        .builder
        .build_return(Some(&result))
        .map_err(builder_error)?;
    Ok(())
}

/// Allocate an exception instance with an already-built message and args tuple.
pub(crate) fn emit_new_exception_call<'ctx>(
    state: &CompilerState<'ctx>,
    code: IntValue<'ctx>,
    message: FloatValue<'ctx>,
    args: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(
            state.new_exception_fn,
            &[code.into(), message.into(), args.into()],
            "new_exception",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_new_exception returned void".to_owned())?
        .into_int_value())
}

/// Build an exception instance from a class code and the arguments the class
/// was called with, and return it as a TAG_EXCEPTION value.
///
/// The args always become a real tuple so `e.args` is a plain read. The message
/// is rendered here, at construction, because that is where the argument's tag
/// is most likely to be known: `str(e)` later has only the id.
pub(crate) fn emit_construct_exception<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    code: IntValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let args_id = allocate_list(state, unit)?;
    let args_tuple = RuntimeValue::new(
        state
        .builder
        .build_unsigned_int_to_float(args_id, state.f64_type, "exc_args_id_f64")
        .map_err(builder_error)?,
        tag_const(state, TAG_TUPLE),
    );
    for arg in args {
        emit_list_append_value(state, unit, args_tuple, arg.runtime)?;
    }
    let message = emit_exception_message(state, code, args)?;
    let instance = emit_new_exception_call(state, code, message, args_tuple.payload())?;
    Ok(RuntimeValue::new(
        // exception table id, generation 0 (the exception table never recycles)
        emit_pack_id(state, instance, state.i32_type.const_zero(), "exc_instance_f64")?,
        tag_const(state, TAG_EXCEPTION),
    ))
}

/// The string id `str(e)` should yield. CPython renders a single argument with
/// `str()`, no arguments as the empty string, and several as the args tuple --
/// the last of which needs a list to render, so it is left to the printer and
/// the stored message stays empty.
fn emit_exception_message<'ctx>(
    state: &mut CompilerState<'ctx>,
    code: IntValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<FloatValue<'ctx>, String> {
    let empty = state.f64_type.const_float(string_id(state, "")? as f64);
    if args.len() != 1 {
        return Ok(empty);
    }
    let arg = args[0];
    // `str()` covers scalars; a container argument has no string form here, so
    // it keeps the empty message rather than failing the compile.
    let known = arg
        .known_tag
        .or_else(|| arg.runtime.tag().get_zero_extended_constant());
    if let Some(tag) = known {
        if !matches!(
            tag,
            TAG_STRING | TAG_PATH | TAG_FLOAT | TAG_INT | TAG_BOOL | TAG_NONE
        ) {
            return Ok(empty);
        }
    }
    let text = emit_to_string(state, arg)?;
    // KeyError renders its key with repr(), which is what puts the quotes on
    // `KeyError: 'missing'`; only a string key gains them. Neither the class
    // nor the argument's tag is necessarily a constant here -- both arrive
    // through the operand stack -- so what cannot be ruled out at compile time
    // is decided at runtime.
    let code_is_key = match code.get_zero_extended_constant() {
        Some(EXC_CODE_KEY) => None,
        // string table id
        Some(_) => return Ok(text.payload()),
        None => Some(
            state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    code,
                    state.i32_type.const_int(EXC_CODE_KEY, false),
                    "exc_message_is_key",
                )
                .map_err(builder_error)?,
        ),
    };
    let arg_is_string = match known {
        Some(TAG_STRING) => None,
        // string table id
        Some(_) => return Ok(text.payload()),
        None => Some(
            state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    arg.runtime.tag(),
                    tag_const(state, TAG_STRING),
                    "exc_message_arg_is_string",
                )
                .map_err(builder_error)?,
        ),
    };
    let quote_text = |state: &mut CompilerState<'ctx>,
                      text: RuntimeValue<'ctx>|
     -> Result<RuntimeValue<'ctx>, String> {
        let quote = runtime_string_value(state, string_id(state, "'")?)?;
        let opened = emit_runtime_concat(state, quote, text)?;
        emit_runtime_concat(state, opened, quote)
    };
    let condition = match (code_is_key, arg_is_string) {
        // Both settled at compile time: quote unconditionally.
        (None, None) => {
            let quoted = quote_text(state, text)?;
            // string table id
            return Ok(quoted.payload());
        }
        (Some(left), Some(right)) => state
            .builder
            .build_and(left, right, "exc_message_quote")
            .map_err(builder_error)?,
        (Some(only), None) | (None, Some(only)) => only,
    };

    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while building an exception message".to_owned())?;
    let result_ptr = state
        .builder
        .build_alloca(state.f64_type, "exc_message_slot")
        .map_err(builder_error)?;
    let quoted_bb = state.context.append_basic_block(function, "exc_message_quoted");
    let plain_bb = state.context.append_basic_block(function, "exc_message_plain");
    let after_bb = state.context.append_basic_block(function, "exc_message_ready");
    state
        .builder
        .build_conditional_branch(condition, quoted_bb, plain_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(quoted_bb);
    let quoted = quote_text(state, text)?;
    state
        .builder
        .build_store(result_ptr, quoted.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(plain_bb);
    state
        .builder
        .build_store(result_ptr, text.payload())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    let message = state
        .builder
        .build_load(state.f64_type, result_ptr, "exc_message_load")
        .map_err(builder_error)?
        .into_float_value();
    Ok(message)
}

/// The instance id for a value being raised: an exception is already one, a
/// class is constructed with no arguments, and an unknown tag decides at
/// runtime (`raise e` inside a handler, where `e` came off the stack).
pub(crate) fn emit_exception_instance<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    value: StackValueInfo<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let known = value
        .known_tag
        .or_else(|| value.runtime.tag().get_zero_extended_constant());
    match known {
        // exception table id
        Some(TAG_EXCEPTION) => emit_id_index(state, value.runtime.payload(), "raise_instance"),
        Some(TAG_EXC_CLASS) => {
            let code = exception_code_value(state, value.runtime.payload(), "raise_class_code")?;
            let instance = emit_construct_exception(state, unit, code, &[])?;
            // exception table id
            emit_id_index(state, instance.payload(), "raise_constructed")
        }
        _ => {
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| "missing function while raising a value".to_owned())?;
            let result_ptr = state
                .builder
                .build_alloca(state.i32_type, "raise_instance_slot")
                .map_err(builder_error)?;
            let class_bb = state.context.append_basic_block(function, "raise_class");
            let instance_bb = state.context.append_basic_block(function, "raise_exc");
            let after_bb = state.context.append_basic_block(function, "raise_ready");
            let is_class = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.runtime.tag(),
                    tag_const(state, TAG_EXC_CLASS),
                    "raise_is_class",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_class, class_bb, instance_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(class_bb);
            let code = exception_code_value(state, value.runtime.payload(), "raise_dyn_class_code")?;
            let constructed = emit_construct_exception(state, unit, code, &[])?;
            // exception table id
            let constructed_id = emit_id_index(state, constructed.payload(), "raise_dyn_constructed")?;
            state
                .builder
                .build_store(result_ptr, constructed_id)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(instance_bb);
            // exception table id
            let existing = emit_id_index(state, value.runtime.payload(), "raise_dyn_instance")?;
            state
                .builder
                .build_store(result_ptr, existing)
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(after_bb);
            Ok(state
                .builder
                .build_load(state.i32_type, result_ptr, "raise_instance_load")
                .map_err(builder_error)?
                .into_int_value())
        }
    }
}

/// `e.args` and `e.__cause__`, the two attributes an exception instance
/// carries. Both are plain table reads: the args tuple is built when the
/// instance is, and `__cause__` is `None` until `raise ... from` fills it in.
pub(crate) fn emit_exception_attribute<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // exception table id
    let id = emit_id_index(state, receiver.payload(), "exc_attr_id")?;
    match name {
        "args" => {
            let args = emit_exc_value_field(state, state.exc_args_ptr, id, "exc_attr_args")?;
            Ok(RuntimeValue::new(args, tag_const(state, TAG_TUPLE)))
        }
        "__cause__" => {
            let cause = emit_exc_field(state, state.exc_causes_ptr, id, "exc_attr_cause")?;
            let missing = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    cause,
                    state.i32_type.const_int(EXC_NO_CAUSE, false),
                    "exc_attr_no_cause",
                )
                .map_err(builder_error)?;
            let cause_f64 = state
                .builder
                .build_unsigned_int_to_float(cause, state.f64_type, "exc_attr_cause_f64")
                .map_err(builder_error)?;
            // `None` and the instance differ in tag as well as payload, so both
            // halves are selected.
            let value = state
                .builder
                .build_select(
                    missing,
                    state.f64_type.const_float(0.0),
                    cause_f64,
                    "exc_attr_cause_value",
                )
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_select(
                    missing,
                    tag_const(state, TAG_NONE),
                    tag_const(state, TAG_EXCEPTION),
                    "exc_attr_cause_tag",
                )
                .map_err(builder_error)?
                .into_int_value();
            Ok(RuntimeValue::new(value, tag))
        }
        other => Err(error_at(
            instruction,
            format!("an exception has no attribute '{other}' that pyib models"),
        )),
    }
}

/// Raise a builtin exception with a fixed message from inside an emitted
/// operation (a bad index, a missing key). Terminates the current block, then
/// leaves the builder in a fresh unreachable-from-here block so the caller can
/// keep emitting the non-raising path.
pub(crate) fn emit_raise_builtin<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    code: u64,
    message: &str,
) -> Result<(), String> {
    let code_value = state.i32_type.const_int(code, false);
    let message_id = state.f64_type.const_float(string_id(state, message)? as f64);
    let args_id = allocate_list(state, unit)?;
    let args_tuple = RuntimeValue::new(
        state
        .builder
        .build_unsigned_int_to_float(args_id, state.f64_type, "builtin_exc_args_f64")
        .map_err(builder_error)?,
        tag_const(state, TAG_TUPLE),
    );
    let text = runtime_string_value(state, string_id(state, message)?)?;
    emit_list_append_value(state, unit, args_tuple, text)?;
    let instance = emit_new_exception_call(state, code_value, message_id, args_tuple.payload())?;
    store_raised(state, code_value, instance)?;
    emit_raise_transfer(state, unit, instruction)
}

/// Raise IndexError when a normalised subscript falls outside `0..len`.
///
/// Like the division check, this only fires in a program that uses exception
/// constructs somewhere: `pyib_exc_type` is only tested after operations that
/// can raise, and a program with no handlers emits none of those tests, so a
/// raise there would set a flag nothing reads. A bad index in such a program
/// still reads past the end, as it did before.
pub(crate) fn emit_index_bounds_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    index: IntValue<'ctx>,
    length: IntValue<'ctx>,
    message: &str,
) -> Result<(), String> {
    if !state.uses_exceptions {
        return Ok(());
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for a bounds check"))?;
    let not_negative = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SGE,
            index,
            state.i32_type.const_zero(),
            "index_not_negative",
        )
        .map_err(builder_error)?;
    let within = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SLT, index, length, "index_within")
        .map_err(builder_error)?;
    let in_range = state
        .builder
        .build_and(not_negative, within, "index_in_range")
        .map_err(builder_error)?;
    let raise_bb = state.context.append_basic_block(function, "index_raise");
    let ok_bb = state.context.append_basic_block(function, "index_ok");
    state
        .builder
        .build_conditional_branch(in_range, ok_bb, raise_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(raise_bb);
    emit_raise_builtin(state, unit, instruction, EXC_CODE_INDEX, message)?;

    state.builder.position_at_end(ok_bb);
    Ok(())
}

/// Raise `KeyError(key)` for a dict lookup that found nothing. The key is a
/// runtime value, so the message is rendered from it rather than fixed.
pub(crate) fn emit_missing_key_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    found: IntValue<'ctx>,
    key: RuntimeValue<'ctx>,
) -> Result<(), String> {
    if !state.uses_exceptions {
        return Ok(());
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for a key check"))?;
    let missing = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            found,
            state.i32_type.const_int(u32::MAX as u64, false),
            "key_missing",
        )
        .map_err(builder_error)?;
    let raise_bb = state.context.append_basic_block(function, "key_raise");
    let ok_bb = state.context.append_basic_block(function, "key_ok");
    state
        .builder
        .build_conditional_branch(missing, raise_bb, ok_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(raise_bb);
    let code = state.i32_type.const_int(EXC_CODE_KEY, false);
    let instance = emit_construct_exception(
        state,
        unit,
        code,
        &[StackValueInfo {
            runtime: key,
            known_tag: key.tag().get_zero_extended_constant(),
            known_string_id: None,
            known_argparser_id: None,
        }],
    )?;
    // exception table id
    let instance_id = emit_id_index(state, instance.payload(), "key_error_instance")?;
    store_raised(state, code, instance_id)?;
    emit_raise_transfer(state, unit, instruction)?;

    state.builder.position_at_end(ok_bb);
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
    emit_integer_range_check(state, unit, instruction)?;
    Ok(())
}

/// Trap when integer arithmetic leaves the range a double represents exactly.
///
/// pyib has one number type, so a Python `int` is an `f64` and stops being exact
/// past 2^53: `2**53 + 1` evaluates to 9007199254740992 rather than
/// ...993, with nothing said. That is the only place in the compiler where a
/// program produces a wrong answer quietly rather than failing, and it
/// contradicts the property the project sells -- if it compiles, it runs.
///
/// The real fix is a distinct integer tag with its own payload, which is
/// scheduled with the NaN-boxed representation (see DESIGN.md, *Values*). This
/// buys the *property* in the meantime, and deliberately errs toward saying
/// nothing: the check is emitted only where `integer_ops` proves both operands
/// are Python ints, because a float operand means the double already is the
/// answer CPython would give and a trap would kill a correct program.
///
/// The limit is looser than the eventual design's, which traps at 46 bits, so
/// nothing accepted here becomes unacceptable later.
///
/// One deliberate imprecision: a few results at or past the limit are still
/// exact -- `2**52 + 2**52` is a power of two and lands cleanly -- and they trap
/// too. Reporting only genuine precision loss means an exact-error computation
/// (2Sum, or an FMA for products) on every integer operation in every loop; a
/// single compare is the trade, and a program sitting on that boundary is one
/// the coming 46-bit limit rejects anyway.
pub(crate) fn emit_integer_range_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    if !unit.integer_ops.contains(&instruction.offset) {
        return Ok(());
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function while checking integer range"))?;

    // Taken off and put straight back, the way `emit_swap` does. The round trip
    // is lossless here specifically: an arithmetic result was pushed through
    // `push_value_info`, which seeds the none and slice stacks with exactly the
    // `false` / `None` that pushing it again will seed. The alloca'd stack means
    // the load and store it costs do not survive mem2reg.
    let result = pop_value_info(state, unit)?;
    push_value_info(state, unit, result)?;
    let result = result.runtime;
    let limit = state.f64_type.const_float(9007199254740992.0);
    let negative_limit = state.f64_type.const_float(-9007199254740992.0);
    // Inclusive, and that is the whole point rather than an off-by-one. The
    // check sees the *rounded* result, and `2**53 + 1` rounds down to exactly
    // 2**53 -- so a strict `>` would miss the smallest wrong answer there is.
    // 2**53 is the last integer whose successor is still representable, which
    // makes "strictly below it" the range where integer arithmetic is sound.
    let above = state
        .builder
        .build_float_compare(FloatPredicate::OGE, result.payload(), limit, "int_above_range")
        .map_err(builder_error)?;
    let below = state
        .builder
        .build_float_compare(
            FloatPredicate::OLE,
            result.payload(),
            negative_limit,
            "int_below_range",
        )
        .map_err(builder_error)?;
    let out_of_range = state
        .builder
        .build_or(above, below, "int_out_of_range")
        .map_err(builder_error)?;

    let trap_bb = state
        .context
        .append_basic_block(function, "int_range_trap");
    let ok_bb = state.context.append_basic_block(function, "int_range_ok");
    state
        .builder
        .build_conditional_branch(out_of_range, trap_bb, ok_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(trap_bb);
    emit_trap(
        state,
        "pyib: integer arithmetic exceeded 2**53, where a float stops \
         representing every integer exactly",
    )?;

    state.builder.position_at_end(ok_bb);
    Ok(())
}

/// Raise ZeroDivisionError when `divisor` is zero. The caller still computes
/// (and later discards) the arithmetic result; the following propagation check
/// redirects control when this fired.
///
/// The instance is built inside the branch: allocating one per division -- taken
/// or not -- would grow the table on every loop iteration.
pub(crate) fn emit_zero_division_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    divisor: FloatValue<'ctx>,
    symbol: &str,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while checking for division by zero".to_owned())?;
    let is_zero = state
        .builder
        .build_float_compare(
            FloatPredicate::OEQ,
            divisor,
            state.f64_type.const_float(0.0),
            "div_zero",
        )
        .map_err(builder_error)?;
    let raise_bb = state.context.append_basic_block(function, "div_zero_raise");
    let after_bb = state.context.append_basic_block(function, "div_zero_after");
    state
        .builder
        .build_conditional_branch(is_zero, raise_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(raise_bb);
    let code = state.i32_type.const_int(EXC_CODE_ZERO_DIVISION, false);
    let message = zero_division_message(symbol);
    let message_id = state.f64_type.const_float(string_id(state, message)? as f64);
    let args_id = allocate_list(state, unit)?;
    let args_tuple = RuntimeValue::new(
        state
        .builder
        .build_unsigned_int_to_float(args_id, state.f64_type, "div_zero_args_f64")
        .map_err(builder_error)?,
        tag_const(state, TAG_TUPLE),
    );
    let text = runtime_string_value(state, string_id(state, message)?)?;
    emit_list_append_value(state, unit, args_tuple, text)?;
    let instance = emit_new_exception_call(state, code, message_id, args_tuple.payload())?;
    store_raised(state, code, instance)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    Ok(())
}

/// CPython words the message by operator, and all pyib numbers are f64, so this
/// follows the integer wording -- which is what the operands print as.
pub(crate) fn zero_division_message(symbol: &str) -> &'static str {
    match symbol {
        "%" | "%=" => "integer modulo by zero",
        "/" | "/=" => "division by zero",
        _ => "integer division or modulo by zero",
    }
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
    // The pad always pushes the exception instance last, so the top of the
    // stack is a TAG_EXCEPTION whatever the handler was entered for. That is
    // what lets `except ... as e` bind a value whose tag is known, and so what
    // makes `e.args` and `str(e)` resolve.
    if let Some(top) = unit.known_tag_stack.last_mut() {
        *top = Some(TAG_EXCEPTION);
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
            .build_in_bounds_gep(unit.stack_type, unit.stack_ptr, &[zero, sp], "exc_push_slot")
            .map_err(builder_error)?
    };
    state.builder.build_store(slot, value).map_err(builder_error)?;
    let tag_slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                unit.tag_stack_type,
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
        let instance = state
            .builder
            .build_load(state.i32_type, state.exc_value_ptr, "exc_pad_value")
            .map_err(builder_error)?
            .into_int_value();
        state
            .builder
            .build_store(state.exc_current_ptr, code)
            .map_err(builder_error)?;
        state
            .builder
            .build_store(state.exc_current_value_ptr, instance)
            .map_err(builder_error)?;

        if lasti {
            emit_runtime_push_raw(
                state,
                unit,
                state.f64_type.const_float(0.0),
                tag_const(state, TAG_FLOAT),
            )?;
        }
        // The *instance* goes on the stack, so `except ... as e` binds
        // something that still knows its message and args.
        let instance_f64 = emit_pack_id(state, instance, state.i32_type.const_zero(), "exc_pad_value_f64")?;
        emit_runtime_push_raw(state, unit, instance_f64, tag_const(state, TAG_EXCEPTION))?;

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
    unit: &UnitState<'ctx>,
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
    // A message-less `assert` raises the class `LOAD_ASSERTION_ERROR` pushed
    // without ever calling it, leaving its marker for this raise to drop.
    if matches!(unit.call_targets.last(), Some(CallTarget::AssertionError)) {
        unit.call_targets.pop();
    }
    // Bare `raise`: re-raise the exception currently being handled.
    if instruction.arg.unwrap_or(0) == 0 {
        return emit_reraise(state, unit, instruction);
    }
    // `raise <exc> from <cause>` leaves the cause on top.
    let cause = if instruction.arg.unwrap_or(0) >= 2 {
        Some(pop_value_info(state, unit)?)
    } else {
        None
    };
    let raised = pop_value_info(state, unit)?;
    let instance = emit_exception_instance(state, unit, raised)?;
    if let Some(cause) = cause {
        let cause_id = emit_cause_id(state, unit, cause)?;
        let slot = emit_exc_field_ptr(state, state.exc_causes_ptr, instance, "raise_cause_slot")?;
        state
            .builder
            .build_store(slot, cause_id)
            .map_err(builder_error)?;
    }
    let code = emit_exc_field(state, state.exc_codes_ptr, instance, "raise_code")?;
    store_raised(state, code, instance)?;
    emit_raise_transfer(state, unit, instruction)
}

/// Put `raised` in flight, without transferring: the instance is built if a
/// class was named, its class code is read back, and both globals are set.
///
/// `emit_raise_varargs` is this plus the stack and the transfer. The IR splits
/// them because there the transfer is the block's terminator.
pub(crate) fn emit_raise_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    raised: StackValueInfo<'ctx>,
) -> Result<(), String> {
    let instance = emit_exception_instance(state, unit, raised)?;
    let code = emit_exc_field(state, state.exc_codes_ptr, instance, "raise_code")?;
    store_raised(state, code, instance)
}

/// `raise X from Y`: record `cause` as `X.__cause__`.
pub(crate) fn emit_set_cause<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    raised: StackValueInfo<'ctx>,
    cause: StackValueInfo<'ctx>,
) -> Result<(), String> {
    let instance = emit_exception_instance(state, unit, raised)?;
    let cause_id = emit_cause_id(state, unit, cause)?;
    let slot = emit_exc_field_ptr(state, state.exc_causes_ptr, instance, "raise_cause_slot")?;
    state
        .builder
        .build_store(slot, cause_id)
        .map_err(builder_error)?;
    Ok(())
}

/// Put the exception *being handled* back in flight, without transferring.
pub(crate) fn emit_reraise_current<'ctx>(state: &CompilerState<'ctx>) -> Result<(), String> {
    let code = state
        .builder
        .build_load(state.i32_type, state.exc_current_ptr, "reraise_code")
        .map_err(builder_error)?
        .into_int_value();
    let instance = state
        .builder
        .build_load(state.i32_type, state.exc_current_value_ptr, "reraise_value")
        .map_err(builder_error)?
        .into_int_value();
    store_raised(state, code, instance)
}

/// The landing pad's body without the stack: record the exception in flight as
/// the one being handled, clear the flag, and hand back the instance.
///
/// This is `emit_landing_pads` minus the two things SSA removes -- the `sp`
/// rewind and the pushes -- and it is what `Inst::Catch` emits.
pub(crate) fn emit_catch_current<'ctx>(
    state: &CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let code = state
        .builder
        .build_load(state.i32_type, state.exc_type_ptr, "catch_code")
        .map_err(builder_error)?
        .into_int_value();
    let instance = state
        .builder
        .build_load(state.i32_type, state.exc_value_ptr, "catch_value")
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_store(state.exc_current_ptr, code)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(state.exc_current_value_ptr, instance)
        .map_err(builder_error)?;
    store_exc_type(state, state.i32_type.const_zero())?;
    Ok(RuntimeValue::new(
        emit_pack_id(state, instance, state.i32_type.const_zero(), "catch_value_f64")?,
        tag_const(state, TAG_EXCEPTION),
    ))
}

/// The class code a name resolves to, builtin or user-defined, or `None` when
/// the name is not an exception class here.
pub(crate) fn exception_class_code(
    state: &CompilerState<'_>,
    module: &str,
    name: &str,
) -> Option<u64> {
    let resolved = state.resolve_symbol(module, name);
    state
        .exc_classes
        .custom_code(&resolved)
        .or_else(|| state.exc_classes.builtin_code(name))
}

/// The instance id to record as `__cause__`. `raise X from None` clears it,
/// which is exactly the sentinel a plain `raise X` starts with.
fn emit_cause_id<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    cause: StackValueInfo<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let known = cause
        .known_tag
        .or_else(|| cause.runtime.tag().get_zero_extended_constant());
    if known == Some(TAG_NONE) {
        return Ok(state.i32_type.const_int(EXC_NO_CAUSE, false));
    }
    emit_exception_instance(state, unit, cause)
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
    let instance = state
        .builder
        .build_load(state.i32_type, state.exc_current_value_ptr, "reraise_value")
        .map_err(builder_error)?
        .into_int_value();
    store_raised(state, code, instance)?;
    emit_raise_transfer(state, unit, instruction)
}

/// PUSH_EXC_INFO: stack `[.., exc]` becomes `[.., prev, exc]`.
pub(crate) fn emit_push_exc_info<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<(), String> {
    let exc = pop_value_info(state, unit)?;
    let prev = RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_EXCEPTION));
    push_value(state, unit, prev)?;
    push_value_info(state, unit, exc)
}

/// Whether an exception *instance* is caught by a handler for class code `cls`,
/// decided at runtime by walking the class's parent chain.
pub(crate) fn emit_exc_match_value<'ctx>(
    state: &CompilerState<'ctx>,
    exc: FloatValue<'ctx>,
    cls: FloatValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let exc_code = emit_exception_code(state, exc)?;
    let cls_code = float_to_i32(state, cls, "exc_cls_code")?;
    Ok(state
        .builder
        .build_call(
            state.exc_matches_fn,
            &[exc_code.into(), cls_code.into()],
            "exc_match",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_exc_matches returned void".to_owned())?
        .into_int_value())
}

/// CHECK_EXC_MATCH: stack `[.., exc, cls]` becomes `[.., exc, matched]`.
pub(crate) fn emit_check_exc_match<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<(), String> {
    let cls = pop_value_info(state, unit)?;
    let exc = pop_value_info(state, unit)?;
    let matched = emit_exc_match_info(state, unit, exc, cls)?;

    push_value_info(state, unit, exc)?;
    let matched_f64 = state
        .builder
        .build_unsigned_int_to_float(matched, state.f64_type, "exc_matched_f64")
        .map_err(builder_error)?;
    push_bool(state, unit, matched_f64)
}

/// Whether `exc` is caught by a handler for `cls`, where `cls` may be a tuple.
///
/// The stack-shuffling half of `CHECK_EXC_MATCH` lives in the caller, because
/// the IR path has the two values already and no stack to take them off.
pub(crate) fn emit_exc_match_info<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    exc: StackValueInfo<'ctx>,
    cls: StackValueInfo<'ctx>,
) -> Result<IntValue<'ctx>, String> {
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
        let exc_value = exc.runtime.payload();
        let cls_runtime = cls.runtime;
        emit_counted_loop(state, "exc_tuple", index_ptr, len, |state| {
            let index = state
                .builder
                .build_load(state.i32_type, index_ptr, "exc_tuple_idx")
                .map_err(builder_error)?
                .into_int_value();
            let elem = emit_list_load_index(state, unit, cls_runtime, index)?;
            let m = emit_exc_match_value(state, exc_value, elem.payload())?;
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
        emit_exc_match_value(state, exc.runtime.payload(), cls.runtime.payload())?
    };
    Ok(matched)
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
        RuntimeValue::new(
            state.f64_type.const_float(EXC_CODE_ASSERTION as f64),
            tag_const(state, TAG_EXC_CLASS),
        ),
    )?;
    // Marks the shape a following `CALL 0` has to be read in; see
    // `CallTarget::AssertionError`.
    unit.call_targets.push(CallTarget::AssertionError);
    Ok(())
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
    let write_bytes = |state: &CompilerState<'ctx>,
                       ptr: PointerValue<'ctx>,
                       len: IntValue<'ctx>,
                       name: &str|
     -> Result<(), String> {
        state
            .builder
            .build_call(
                write_fn,
                &[state.i32_type.const_int(2, false).into(), ptr.into(), len.into()],
                name,
            )
            .map_err(builder_error)?;
        Ok(())
    };

    // The class name comes from a switch over the code; the message is a
    // string id, so it is read from the string table like any other text. The
    // result is CPython's last traceback line, without the traceback.
    let message_bb = state.context.append_basic_block(main_fn, "uncaught_message");
    let mut cases = Vec::new();
    for code_value in 1..state.exc_classes.len() as u64 {
        let name = state.exc_classes.name(code_value).to_owned();
        let (name_ptr, len) = intern_cstr_global(state, &name);
        let case_bb = state.context.append_basic_block(main_fn, "uncaught_case");
        cases.push((state.i32_type.const_int(code_value, false), case_bb, name_ptr, len));
    }
    let default_bb = state.context.append_basic_block(main_fn, "uncaught_default");
    let switch_cases: Vec<_> = cases.iter().map(|(value, bb, _, _)| (*value, *bb)).collect();
    state
        .builder
        .build_switch(code, default_bb, &switch_cases)
        .map_err(builder_error)?;

    let (fallback_ptr, fallback_len) = intern_cstr_global(state, "BaseException");
    for (case_bb, name_ptr, len) in cases
        .iter()
        .map(|(_, bb, ptr, len)| (*bb, *ptr, *len))
        .chain(std::iter::once((default_bb, fallback_ptr, fallback_len)))
    {
        state.builder.position_at_end(case_bb);
        write_bytes(
            state,
            name_ptr,
            state.i32_type.const_int(len as u64, false),
            "write_exc_name",
        )?;
        state
            .builder
            .build_unconditional_branch(message_bb)
            .map_err(builder_error)?;
    }

    state.builder.position_at_end(message_bb);
    let instance = state
        .builder
        .build_load(state.i32_type, state.exc_value_ptr, "uncaught_instance")
        .map_err(builder_error)?
        .into_int_value();
    let message_id = emit_exc_value_field(state, state.exc_messages_ptr, instance, "uncaught_message_id")?;
    let message_index = emit_id_index(state, message_id, "uncaught_message_index")?;
    let message_len = emit_string_len(state, message_index)?;
    let has_message = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            message_len,
            state.i32_type.const_zero(),
            "uncaught_has_message",
        )
        .map_err(builder_error)?;
    let with_message_bb = state
        .context
        .append_basic_block(main_fn, "uncaught_with_message");
    let newline_bb = state.context.append_basic_block(main_fn, "uncaught_newline");
    state
        .builder
        .build_conditional_branch(has_message, with_message_bb, newline_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(with_message_bb);
    let (colon_ptr, colon_len) = intern_cstr_global(state, ": ");
    write_bytes(
        state,
        colon_ptr,
        state.i32_type.const_int(colon_len as u64, false),
        "write_exc_colon",
    )?;
    let message_ptr = emit_string_ptr(state, message_index)?;
    write_bytes(state, message_ptr, message_len, "write_exc_message")?;
    state
        .builder
        .build_unconditional_branch(newline_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(newline_bb);
    let (newline_ptr, newline_len) = intern_cstr_global(state, "\n");
    write_bytes(
        state,
        newline_ptr,
        state.i32_type.const_int(newline_len as u64, false),
        "write_exc_newline",
    )?;
    state
        .builder
        .build_call(state.exit_fn, &[state.i32_type.const_int(1, false).into()], "exit_exc")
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
