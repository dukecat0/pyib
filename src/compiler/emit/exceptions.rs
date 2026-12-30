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
//                                used by bare `raise`.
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
pub(crate) const EXC_CODE_TYPE: u64 = 4;
pub(crate) const EXC_CODE_INDEX: u64 = 5;
pub(crate) const EXC_CODE_KEY: u64 = 6;
pub(crate) const EXC_CODE_RUNTIME: u64 = 7;
pub(crate) const EXC_CODE_ARITHMETIC: u64 = 12;
pub(crate) const EXC_CODE_LOOKUP: u64 = 13;
pub(crate) const EXC_CODE_ATTRIBUTE: u64 = 14;
/// `input()` at end of file. Appended last, so its code is the list length --
/// codes are dense positions, and nothing before it may move.
pub(crate) const EXC_CODE_EOF: u64 = 15;
/// `next()` on an exhausted iterator.
pub(crate) const EXC_CODE_STOPITERATION: u64 = 8;
pub(crate) const EXC_CODE_OVERFLOW: u64 = 9;
/// `__cause__` of an exception raised without `from`.
pub(crate) const EXC_NO_CAUSE: u64 = u32::MAX as u64;
pub(crate) const INITIAL_EXC_TABLE_CAPACITY: u64 = 64;

/// `BaseException`, the root. Appended last, after the codes other code
/// already names, with `Exception` re-parented under it: every builtin class
/// pyib raises derives from `Exception`, so `except Exception` and `except
/// BaseException` catch the same builtins, while `issubclass(BaseException,
/// Exception)` is False and a class deriving from `BaseException` directly
/// escapes `except Exception`, as in CPython.
pub(crate) const EXC_CODE_BASE_EXCEPTION: u64 = 19;

/// The builtin classes, in code order starting at 1: `(name, parent code)`.
static BUILTIN_EXCEPTIONS: &[(&str, u64)] = &[
    ("Exception", EXC_CODE_BASE_EXCEPTION),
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
    ("AttributeError", EXC_CODE_EXCEPTION),
    ("EOFError", EXC_CODE_EXCEPTION),
    ("NotImplementedError", EXC_CODE_RUNTIME),
    ("OSError", EXC_CODE_EXCEPTION),
    // A local read before any assignment reached it (`LOAD_FAST_CHECK`).
    // A NameError, so `except NameError` catches it as CPython's does.
    ("UnboundLocalError", 10),
    ("BaseException", 0),
    ("StopAsyncIteration", EXC_CODE_EXCEPTION),
    ("TimeoutError", 17),
    ("GeneratorExit", EXC_CODE_BASE_EXCEPTION),
];

/// The names a program can write for a builtin exception class.
///
/// For `Symbols`, so the lowerer can tell `except ValueError` from a global
/// load without knowing what a class code is.
pub(crate) fn builtin_exception_names() -> HashSet<String> {
    BUILTIN_EXCEPTIONS.iter().map(|(name, _)| (*name).to_owned()).collect()
}

/// Fixed strings the exception machinery needs interned before unit
/// compilation freezes the string table: the messages pyib raises with, the
/// empty message an argument-less exception carries, and KeyError's quote.
pub(crate) fn exception_message_texts() -> &'static [&'static str] {
    &[
        "",
        "'",
        // Checked division emits these guards even when an integer path is
        // selected later. Catchable errors require pre-interned messages.
        "unsupported numeric operands for //",
        "unsupported numeric operands for //=",
        "unsupported numeric operands for %",
        "unsupported numeric operands for %=",
        "unsupported numeric operands for divmod",
        "BigInt/float operator // is not supported",
        "BigInt/float operator //= is not supported",
        "BigInt/float operator % is not supported",
        "BigInt/float operator %= is not supported",
        "BigInt/float operator divmod is not supported",
        "ord() expected a character",
        // A call through a value of unknown type whose `__call__` arm no
        // class could bind (`emit_call_value`).
        "__call__() cannot take these arguments",
        // The operator protocol's refusals (`ops::emit_instance_dunder`).
        "bad operand type for unary -",
        "bad operand type for unary ~",
        "bad operand type for abs()",
        "object is not subscriptable",
        "unsupported operand type(s) for @",
        "object does not support the context manager protocol",
        "object can't be used in 'await' expression",
        "generator ignored GeneratorExit",
        "generator exit",
        "'<' not supported between these operands",
        "'<=' not supported between these operands",
        "'>' not supported between these operands",
        "'>=' not supported between these operands",
        "chr() argument must be an integer",
        "chr() arg not in range(0x110000)",
        "cannot read file",
        "np.load expects a str or pathlib.Path file name",
        "np.load: cannot read the file",
        "np.load: not a well-formed .npy file",
        "load_file expects a str or pathlib.Path file name",
        "load_file: cannot read the file",
        "load_file: not a well-formed safetensors file",
        "binary arithmetic on bytes is not supported",
        "tuple repetition requires an integer count",
        "can't multiply sequence by non-int",
        "tuple repetition exceeds native sequence size",
        "tuple repetition with this index protocol is not supported",
        "'bytes' object does not support item assignment",
        "division by zero",
        "negative shift count",
        "shift operands must be integers",
        "bitwise operands must be integers",
        "int() base must be >= 2 and <= 36, or 0",
        "invalid literal for int()",
        "int() can't convert non-string with explicit base",
        "write() argument must be str",
        "property requires an object",
        "property has no setter",
        "property has no deleter",
        "object has no such attribute",
        "isinstance() arg 2 must be a type, a tuple of types, or a union",
        "catching classes that do not inherit from BaseException is not allowed",
        "rounded value too large to represent",
        "cannot convert float NaN to integer",
        "cannot convert float infinity to integer",
        "dictionary changed size during iteration",
        "release unlocked lock",
        "list index out of range",
        "tuple index out of range",
        "list assignment index out of range",
        "pop from empty list",
        "pop index out of range",
        "dict.pop() needs at least one argument",
        "list.pop() takes at most one argument",
        "list.remove(x): x not in list",
        "set.remove(x): x not in set",
        "method cannot bind these arguments",
        "os.putenv() failed",
        "os.unsetenv() failed",
        "os.open() failed",
        "os.read() failed",
        "os.write() failed",
        "os.close() failed",
        "os.lseek() failed",
        "os.dup() failed",
        "os.dup2() failed",
        "os.pipe() failed",
        "os.ftruncate() failed",
        "os.fsync() failed",
        "os.fork() failed",
        "os.waitpid() failed",
        "os.kill() failed",
        "os.setsid() failed",
        "os.stat() failed",
        "os.lstat() failed",
        "os.fstat() failed",
        "os.execv() failed",
        "os.execvp() failed",
        "os.execve() failed",
        "os.scandir() failed",
        "fcntl.fcntl() failed",
        "fcntl.ioctl() failed",
        "fcntl.flock() failed",
        "fcntl.lockf() failed",
        "signal.signal() failed",
        "signal.getsignal() failed",
        "signal.raise_signal() failed",
        "mmap.mmap() failed",
        "mmap.close() failed",
        "mmap.size() failed",
        "mmap.read() failed",
        "mmap.write() failed",
        "mmap.flush() failed",
        "mmap.resize() failed",
        "mmap.find() failed",
        "mmap.move() failed",
        "mmap.__getitem__() failed",
        "mmap.__setitem__() failed",
        // A mutation on a frozenset names the method, CPython's wording; one
        // message per mutating method, since the table freezes before any
        // unit compiles and these cannot be built on the fly.
        "'frozenset' object has no attribute 'add'",
        "'frozenset' object has no attribute 'discard'",
        "'frozenset' object has no attribute 'remove'",
        "'frozenset' object has no attribute 'clear'",
        "'frozenset' object has no attribute 'update'",
        "substring not found",
        "Tk Variable master must be a Tcl/Tk interpreter",
        "integer argument required",
        "separator must be str or None",
        "empty separator",
        "str.replace arguments must be str",
        "list.count() takes exactly one argument",
        "list.index(x): x not in list",
        "tuple.index(x): x not in tuple",
        "sequence method requires a list or tuple receiver",
        "string method requires a string receiver",
        "str search argument must be str",
        "string method does not accept these keyword arguments",
        "method does not take these arguments",
        "min() iterable argument is empty",
        "max() iterable argument is empty",
        "slice indices must be integers or None or have an __index__ method",
        "str.expandtabs() tabsize must be an integer",
        "Python int too large to convert to C int",
        "No active exception to reraise",
        "str.removeprefix() requires a string receiver",
        "str.removesuffix() requires a string receiver",
        "str.removeprefix() argument must be str",
        "str.removesuffix() argument must be str",
        "string index out of range",
        crate::compiler::builtins::numpy::ARRAY_INDEX_MESSAGE,
        crate::compiler::builtins::numpy::ARRAY_AMBIGUOUS_MESSAGE,
        crate::compiler::builtins::numpy::ARRAY_EMPTY_TRUTH_MESSAGE,
        // `int(s)`/`float(s)` name the offending text, so these are the prefix
        // of a message finished at runtime rather than the whole of one.
        "invalid literal for int() with base 10: ",
        "could not convert string to float: ",
        // `%` formatting whose argument count disagrees with its placeholders.
        // CPython's wording, both TypeError.
        "not enough arguments for format string",
        "not all arguments converted during string formatting",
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
    /// Code -> qualified class name for custom exception classes that define
    /// members (methods, properties, or attribute slots) or inherit from one
    /// that does. Instances of these classes carry a backing `TAG_OBJECT` in
    /// `pyib_exc_objects`.
    pub(crate) member_classes: HashMap<u64, String>,
}

impl ExceptionClasses {
    /// Code for a builtin class named directly in the source.
    pub(crate) fn builtin_code(&self, name: &str) -> Option<u64> {
        BUILTIN_EXCEPTIONS
            .iter()
            .position(|(candidate, _)| *candidate == name)
            .map(|index| index as u64 + 1)
    }

    /// Code for a user-defined subclass, by qualified name.
    pub(crate) fn custom_code(&self, qualified: &str) -> Option<u64> {
        self.custom.get(qualified).copied()
    }

    pub(crate) fn member_class(&self, code: u64) -> Option<&str> {
        self.member_classes.get(&code).map(String::as_str)
    }

    pub(crate) fn has_member_classes(&self) -> bool {
        !self.member_classes.is_empty()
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
/// Subclasses that define methods, properties, or instance attributes get a
/// backing `TAG_OBJECT` stored in `pyib_exc_objects`.
pub(crate) fn collect_exception_classes(
    classes: &HashMap<String, ClassInfo>,
) -> Result<ExceptionClasses, String> {
    let mut table = ExceptionClasses {
        names: vec!["BaseException".to_owned()],
        parents: vec![0],
        custom: HashMap::new(),
        member_classes: HashMap::new(),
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
            if !info.unsupported.is_empty() {
                return Err(format!(
                    "exception class '{name}' defines members, which pyib cannot model \
                     (an exception carries only its class, message, and args)"
                ));
            }
            let code = table.parents.len() as u64;
            table.names.push(simple_class_name(name).to_owned());
            table.parents.push(parent);
            table.custom.insert((*name).clone(), code);
            if !info.methods.is_empty()
                || !info.properties.is_empty()
                || !info.attr_slots.is_empty()
                || table.member_classes.contains_key(&parent)
            {
                table.member_classes.insert(code, (*name).clone());
            }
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
        .build_store(emit_exec_field_ptr(state, ExecField::ExcType)?, value)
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
        .build_store(emit_exec_field_ptr(state, ExecField::ExcValue)?, instance)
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

/// Emit the body of `pyib_new_exception(code, message, args) -> id`: take a
/// row -- recycled where one is free, fresh otherwise -- and fill its columns.
///
/// The free list is why this is not simply a counter any more. Every exception
/// a program raised used to keep its row for the life of the process, because
/// this table had no way to give one back: 33 B/iter in a module-level loop that
/// raises and catches, growing linearly and without bound. `collect.c`'s sweep
/// puts an unreachable row on the list this reads.
///
/// The head is biased by one so that zero -- what the global starts at -- means
/// the list is empty, and a released row carries a negative `codes` entry, which
/// is what tells the sweep and the tracer that there is nothing behind it. Both
/// devices are `generators.rs`'s, and for the same reason: this table belongs to
/// the generated module, so `regions.c` cannot name it and only emitted code and
/// the collector can touch it.
pub(crate) fn emit_new_exception_function<'ctx>(
    state: &mut CompilerState<'ctx>,
) -> Result<(), String> {
    let function = state.new_exception_fn;
    let entry_bb = state.context.append_basic_block(function, "entry");
    let reuse_bb = state.context.append_basic_block(function, "exc_row_reuse");
    let fresh_bb = state.context.append_basic_block(function, "exc_row_fresh");
    let taken_bb = state.context.append_basic_block(function, "exc_row_taken");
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

    let head = state
        .builder
        .build_load(state.i32_type, state.exc_free_head_ptr, "exc_free_head")
        .map_err(builder_error)?
        .into_int_value();
    let has_free = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            head,
            state.i32_type.const_zero(),
            "exc_row_has_free",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(has_free, reuse_bb, fresh_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(reuse_bb);
    let reused_id = state
        .builder
        .build_int_sub(head, state.i32_type.const_int(1, false), "exc_row_reused")
        .map_err(builder_error)?;
    let link = emit_exc_field(state, state.exc_links_ptr, reused_id, "exc_row_link")?;
    state
        .builder
        .build_store(state.exc_free_head_ptr, link)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(taken_bb)
        .map_err(builder_error)?;
    let reuse_end = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing block after reusing an exception row".to_owned())?;

    state.builder.position_at_end(fresh_bb);
    let fresh_id = state
        .builder
        .build_load(state.i32_type, state.next_exc_id_ptr, "exc_id")
        .map_err(builder_error)?
        .into_int_value();
    let next = state
        .builder
        .build_int_add(fresh_id, state.i32_type.const_int(1, false), "next_exc_id")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(state.next_exc_id_ptr, next)
        .map_err(builder_error)?;
    emit_grow_id_table(
        state,
        fresh_id,
        state.exc_table_capacity_ptr,
        &[state.exc_messages_ptr, state.exc_args_ptr, state.exc_objects_ptr],
        &[
            state.exc_codes_ptr,
            state.exc_causes_ptr,
            state.exc_gens_ptr,
            state.exc_links_ptr,
        ],
        INITIAL_EXC_TABLE_CAPACITY,
        "exc",
    )?;
    // A fresh row starts at generation 1, never 0, so every exception id has a
    // bit set above its index and an accessor that forgot to unpack one indexes
    // far off the end on the first exception rather than on some later reuse.
    // The generator table does the same, and DESIGN.md#memory records why.
    let fresh_gen_slot = emit_exc_field_ptr(state, state.exc_gens_ptr, fresh_id, "exc_fresh_gen")?;
    state
        .builder
        .build_store(fresh_gen_slot, state.i32_type.const_int(1, false))
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(taken_bb)
        .map_err(builder_error)?;
    // `emit_grow_id_table` splits the block, so the edge into `taken_bb` leaves
    // from wherever the builder ended up rather than from `fresh_bb`.
    let fresh_end = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing block after growing the exception table".to_owned())?;

    state.builder.position_at_end(taken_bb);
    let id_phi = state
        .builder
        .build_phi(state.i32_type, "exc_row_id")
        .map_err(builder_error)?;
    id_phi.add_incoming(&[(&reused_id, reuse_end), (&fresh_id, fresh_end)]);
    let id = id_phi.as_basic_value().into_int_value();

    // Invariant 3 in DESIGN.md#memory. The threshold counts allocations, and this one
    // is made by the generated module rather than by the runtime, so nothing
    // else would count it -- and a sweep that never runs reclaims nothing,
    // which is exactly how the generator table measured before it did this.
    state
        .builder
        .build_call(state.rt.get("pyib_gc_note_object_allocation"), &[], "")
        .map_err(builder_error)?;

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
        (
            state.exc_objects_ptr,
            state.f64_type.const_float(-1.0),
            "exc_new_object",
        ),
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

/// The generation row `id` currently wears, for packing into a TAG_EXCEPTION
/// value.
///
/// Every exception *value* carries it, and every reader masks it off with
/// `emit_id_index`, so the only consumer is `pyib_exc_index` in
/// runtime/pyib_rt.h -- which is the point: a handler that kept `e` past the
/// collection that swept it now traps naming the table instead of reading
/// whichever exception took the row next.
pub(crate) fn emit_exc_generation<'ctx>(
    state: &CompilerState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    emit_exc_field(state, state.exc_gens_ptr, id, "exc_generation")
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
    let result_ptr = entry_alloca(state, state.context.bool_type(), "match_result")?;
    let current_ptr = entry_alloca(state, state.i32_type, "match_current")?;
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
    let args_tuple = RuntimeValue::new(args_id, tag_const(state, TAG_TUPLE));
    for arg in args {
        emit_list_append_value(state, unit, args_tuple, arg.runtime)?;
    }
    let message = emit_exception_message(state, code, args)?;
    let instance = emit_new_exception_call(state, code, message, args_tuple.payload())?;
    let generation = emit_exc_generation(state, instance)?;
    Ok(RuntimeValue::new(
        emit_pack_id(state, instance, generation, "exc_instance_f64")?,
        tag_const(state, TAG_EXCEPTION),
    ))
}

pub(crate) fn emit_construct_exception_kw<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    code: IntValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
) -> Result<RuntimeValue<'ctx>, String> {
    let args_id = allocate_list(state, unit)?;
    let args_tuple = RuntimeValue::new(args_id, tag_const(state, TAG_TUPLE));
    for arg in args {
        emit_list_append_value(state, unit, args_tuple, arg.runtime)?;
    }
    let message = emit_exception_message(state, code, args)?;
    let instance = emit_new_exception_call(state, code, message, args_tuple.payload())?;
    // The row's generation travels in the value: the table recycles now, so an
    // id issued against a row's previous occupant has to be distinguishable
    // from one issued against this occupant.
    let generation = emit_exc_generation(state, instance)?;
    let exc_value = RuntimeValue::new(
        emit_pack_id(state, instance, generation, "exc_instance_f64")?,
        tag_const(state, TAG_EXCEPTION),
    );
    if state.exc_classes.has_member_classes() {
        let mut member_classes: Vec<(u64, String)> = state
            .exc_classes
            .member_classes
            .iter()
            .map(|(&c, n)| (c, n.clone()))
            .collect();
        member_classes.sort_by_key(|(c, _)| *c);
        if let Some(const_code) = code.get_zero_extended_constant() {
            if let Some(class_name) = state.exc_classes.member_class(const_code).map(str::to_owned) {
                emit_init_member_exception(state, unit, instance, exc_value, &class_name, args, kw_names)?;
            } else if kw_names.is_some_and(|kws| !kws.is_empty()) {
                return Err("keyword arguments on a builtin exception class are not supported".to_owned());
            }
        } else {
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| "missing function while constructing exception".to_owned())?;
            let after_bb = state.context.append_basic_block(function, "exc_member_after");
            for (member_code, class_name) in member_classes {
                let hit_bb = state.context.append_basic_block(function, "exc_member_hit");
                let next_bb = state.context.append_basic_block(function, "exc_member_next");
                let matches = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        code,
                        state.i32_type.const_int(member_code, false),
                        "exc_member_match",
                    )
                    .map_err(builder_error)?;
                state
                    .builder
                    .build_conditional_branch(matches, hit_bb, next_bb)
                    .map_err(builder_error)?;
                state.builder.position_at_end(hit_bb);
                emit_init_member_exception(state, unit, instance, exc_value, &class_name, args, kw_names)?;
                if !block_has_terminator(state) {
                    state
                        .builder
                        .build_unconditional_branch(after_bb)
                        .map_err(builder_error)?;
                }
                state.builder.position_at_end(next_bb);
            }
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(after_bb);
        }
    }
    Ok(exc_value)
}

fn emit_init_member_exception<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instance: IntValue<'ctx>,
    exc_value: RuntimeValue<'ctx>,
    class_name: &str,
    args: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
) -> Result<(), String> {
    let class_index = state
        .classes
        .get(class_name)
        .ok_or_else(|| format!("missing class layout for exception class '{class_name}'"))?
        .index;
    let backing = allocate_object(state, class_index)?;
    let slot = emit_id_table_slot(
        state,
        state.exc_objects_ptr,
        state.f64_type.into(),
        instance,
        "exc_init_object_slot",
    )?;
    state
        .builder
        .build_store(slot, backing)
        .map_err(builder_error)?;
    if let Some(init_qualname) = state.resolve_member(class_name, "__init__", false) {
        let instruction = placeholder_instruction("CALL", args.len());
        let mut call_args = Vec::with_capacity(args.len() + 1);
        call_args.push(StackValueInfo {
            runtime: exc_value,
            known_tag: Some(TAG_EXCEPTION),
            known_string_id: None,
            known_argparser_id: None,
            known_global_name: None,
        });
        call_args.extend_from_slice(args);
        emit_direct_call(state, unit, &instruction, &init_qualname, &call_args, kw_names)?;
        emit_propagation_check(state, unit, &instruction)?;
    }
    Ok(())
}

/// Handle `ExcClass.__init__(self, *args)` (e.g., `ValueError.__init__(self, errmsg)`
/// inside `JSONDecodeError.__init__`). Dispatches to the class's own `__init__`
/// when it is a member-bearing exception class defining one, and otherwise
/// updates `self`'s message and `args` tuple in place.
pub(crate) fn emit_exception_init_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    cls_value: RuntimeValue<'ctx>,
    bound: &[StackValueInfo<'ctx>],
    kw_names: Option<&[String]>,
) -> Result<RuntimeValue<'ctx>, String> {
    let cls_code = exception_code_value(state, cls_value.payload(), "exc_init_cls_code")?;
    let self_info = bound[0];
    let init_args = &bound[1..];
    let update_base = |state: &mut CompilerState<'ctx>,
                       unit: &mut UnitState<'ctx>|
     -> Result<(), String> {
        let id = emit_id_index(state, self_info.runtime.payload(), "exc_base_init_id")?;
        let args_id = allocate_list(state, unit)?;
        let args_tuple = RuntimeValue::new(args_id, tag_const(state, TAG_TUPLE));
        for arg in init_args {
            emit_list_append_value(state, unit, args_tuple, arg.runtime)?;
        }
        let exc_code = emit_exc_field(state, state.exc_codes_ptr, id, "exc_base_init_code")?;
        let message = emit_exception_message(state, exc_code, init_args)?;
        let msg_slot = emit_id_table_slot(
            state,
            state.exc_messages_ptr,
            state.f64_type.into(),
            id,
            "exc_base_init_msg_slot",
        )?;
        state
            .builder
            .build_store(msg_slot, message)
            .map_err(builder_error)?;
        let args_slot = emit_id_table_slot(
            state,
            state.exc_args_ptr,
            state.f64_type.into(),
            id,
            "exc_base_init_args_slot",
        )?;
        state
            .builder
            .build_store(args_slot, args_tuple.payload())
            .map_err(builder_error)?;
        Ok(())
    };
    if let Some(const_code) = cls_code.get_zero_extended_constant() {
        if let Some(init_qualname) = state
            .exc_classes
            .member_class(const_code)
            .and_then(|class_name| state.classes.get(class_name))
            .and_then(|info| info.methods.get("__init__"))
            .cloned()
        {
            emit_direct_call(state, unit, instruction, &init_qualname, bound, kw_names)?;
            emit_propagation_check(state, unit, instruction)?;
        } else {
            update_base(state, unit)?;
        }
        return Ok(none_value(state));
    }
    let mut custom_inits: Vec<(u64, String)> = state
        .exc_classes
        .member_classes
        .iter()
        .filter_map(|(&code, class_name)| {
            state
                .classes
                .get(class_name)
                .and_then(|info| info.methods.get("__init__"))
                .map(|init| (code, init.clone()))
        })
        .collect();
    custom_inits.sort_by_key(|(code, _)| *code);
    if custom_inits.is_empty() {
        update_base(state, unit)?;
        return Ok(none_value(state));
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function for exception __init__".to_owned())?;
    let after_bb = state.context.append_basic_block(function, "exc_init_after");
    for (member_code, init_qualname) in custom_inits {
        let hit_bb = state.context.append_basic_block(function, "exc_init_hit");
        let next_bb = state.context.append_basic_block(function, "exc_init_next");
        let matches = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                cls_code,
                state.i32_type.const_int(member_code, false),
                "exc_init_match",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_conditional_branch(matches, hit_bb, next_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(hit_bb);
        emit_direct_call(state, unit, instruction, &init_qualname, bound, kw_names)?;
        emit_propagation_check(state, unit, instruction)?;
        if !block_has_terminator(state) {
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
        }
        state.builder.position_at_end(next_bb);
    }
    update_base(state, unit)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    Ok(none_value(state))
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
    let result_ptr = entry_alloca(state, state.f64_type, "exc_message_slot")?;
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
    unit: &mut UnitState<'ctx>,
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
            let instance = emit_construct_exception_kw(state, unit, code, &[], None)?;
            // exception table id
            emit_id_index(state, instance.payload(), "raise_constructed")
        }
        _ => {
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| "missing function while raising a value".to_owned())?;
            let result_ptr = entry_alloca(state, state.i32_type, "raise_instance_slot")?;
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
            let constructed = emit_construct_exception_kw(state, unit, code, &[], None)?;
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
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // exception table id
    let id = emit_id_index(state, receiver.payload(), "exc_attr_id")?;
    match name {
        "__class__" => {
            let code = emit_exc_field(state, state.exc_codes_ptr, id, "exc_attr_class")?;
            let payload = state
                .builder
                .build_unsigned_int_to_float(code, state.f64_type, "exc_attr_class_f64")
                .map_err(builder_error)?;
            Ok(RuntimeValue::new(payload, tag_const(state, TAG_EXC_CLASS)))
        }
        "args" => {
            let args = emit_exc_value_field(state, state.exc_args_ptr, id, "exc_attr_args")?;
            Ok(RuntimeValue::new(args, tag_const(state, TAG_TUPLE)))
        }
        "value" => {
            let args = emit_exc_value_field(state, state.exc_args_ptr, id, "exc_attr_val_args")?;
            let tuple_id = emit_id_index(state, args, "exc_attr_val_tid")?;
            let len_ptr = emit_list_length_ptr(state, unit, tuple_id)?;
            let len = state
                .builder
                .build_load(state.i32_type, len_ptr, "exc_attr_val_len")
                .map_err(builder_error)?
                .into_int_value();
            let has_val = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::SGT,
                    len,
                    state.i32_type.const_zero(),
                    "exc_attr_has_val",
                )
                .map_err(builder_error)?;
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| "missing function for exception.value".to_owned())?;
            let some_bb = state.context.append_basic_block(function, "exc_val_some");
            let none_bb = state.context.append_basic_block(function, "exc_val_none");
            let after_bb = state.context.append_basic_block(function, "exc_val_after");
            state
                .builder
                .build_conditional_branch(has_val, some_bb, none_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(some_bb);
            let zero = state.i32_type.const_zero();
            let val_ptr = emit_list_value_ptr(state, unit, tuple_id, zero)?;
            let tag_ptr = emit_list_tag_ptr(state, unit, tuple_id, zero)?;
            let item_val = state
                .builder
                .build_load(state.f64_type, val_ptr, "exc_val_payload")
                .map_err(builder_error)?
                .into_float_value();
            let item_tag = state
                .builder
                .build_load(state.i32_type, tag_ptr, "exc_val_tag")
                .map_err(builder_error)?
                .into_int_value();
            state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
            state.builder.position_at_end(none_bb);
            state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
            state.builder.position_at_end(after_bb);
            let phi_val = state.builder.build_phi(state.f64_type, "exc_val_res").map_err(builder_error)?;
            phi_val.add_incoming(&[(&item_val, some_bb), (&state.f64_type.const_float(0.0), none_bb)]);
            let phi_tag = state.builder.build_phi(state.i32_type, "exc_val_res_tag").map_err(builder_error)?;
            phi_tag.add_incoming(&[(&item_tag, some_bb), (&tag_const(state, TAG_NONE), none_bb)]);
            Ok(RuntimeValue::new(
                phi_val.as_basic_value().into_float_value(),
                phi_tag.as_basic_value().into_int_value(),
            ))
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
            // Packed, not converted: `causes` holds a bare row index, and the
            // value handed back has to carry that row's generation like every
            // other exception value does. The index is clamped to zero when
            // there is no cause, because the generation column is read
            // unconditionally and `EXC_NO_CAUSE` is not an index -- the select
            // below throws the value away in that case anyway.
            let cause_index = state
                .builder
                .build_select(
                    missing,
                    state.i32_type.const_zero(),
                    cause,
                    "exc_attr_cause_index",
                )
                .map_err(builder_error)?
                .into_int_value();
            let cause_generation = emit_exc_generation(state, cause_index)?;
            let cause_f64 =
                emit_pack_id(state, cause_index, cause_generation, "exc_attr_cause_f64")?;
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
        other => {
            if state.exc_classes.has_member_classes() {
                if state.is_property_name(other) {
                    emit_property_load(state, unit, instruction, other, receiver)?;
                    pop_value(state, unit)
                } else {
                    emit_object_load_attr(state, unit, other, receiver)
                }
            } else {
                Err(error_at(
                    instruction,
                    format!("an exception has no attribute '{other}' that pyib models"),
                ))
            }
        }
    }
}

/// Raise a builtin exception with a fixed message from inside an emitted
/// operation (a bad index, a missing key). Terminates the current block; the
/// caller must position the builder at a continuation before emitting more code.
pub(crate) fn emit_raise_builtin<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    code: u64,
    message: &str,
) -> Result<(), String> {
    let code_value = state.i32_type.const_int(code, false);
    let message_id = state.f64_type.const_float(string_id(state, message)? as f64);
    emit_raise_builtin_in_flight(state, code_value, message_id)?;
    emit_raise_transfer(state, unit, instruction)
}

/// Guard a normalised subscript against falling outside `0..len`.
///
/// In a program that models exceptions this raises IndexError; in one that does
/// not, it traps with the same message. The check is emitted either way — a bad
/// index must never read past the end, and before Task 1 it did, because the
/// raise path was compiled out and nothing replaced it. `tests/unguarded_errors.py`
/// is what pins it.
pub(crate) fn emit_index_bounds_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    index: IntValue<'ctx>,
    length: IntValue<'ctx>,
    message: &str,
) -> Result<(), String> {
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
            index.get_type().const_zero(),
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
    let bad_bb = state.context.append_basic_block(function, "index_bad");
    let ok_bb = state.context.append_basic_block(function, "index_ok");
    state
        .builder
        .build_conditional_branch(in_range, ok_bb, bad_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(bad_bb);
    if state.uses_exceptions {
        emit_raise_builtin(state, unit, instruction, EXC_CODE_INDEX, message)?;
    } else {
        emit_trap(state, &format!("pyib: {message}"))?;
    }

    state.builder.position_at_end(ok_bb);
    Ok(())
}

/// Guard a dict lookup that found nothing. In a program that models exceptions
/// this raises `KeyError(key)`; in one that does not, it traps with the same
/// message. The check is emitted either way — a missing key must never read the
/// not-found sentinel's row, and before Task 1 it did.
pub(crate) fn emit_missing_key_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    found: IntValue<'ctx>,
    key: RuntimeValue<'ctx>,
) -> Result<(), String> {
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
    let bad_bb = state.context.append_basic_block(function, "key_bad");
    let ok_bb = state.context.append_basic_block(function, "key_ok");
    state
        .builder
        .build_conditional_branch(missing, bad_bb, ok_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(bad_bb);
    if state.uses_exceptions {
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
            known_global_name: None,
            }],
        )?;
        // exception table id
        let instance_id = emit_id_index(state, instance.payload(), "key_error_instance")?;
        store_raised(state, code, instance_id)?;
        emit_raise_transfer(state, unit, instruction)?;
    } else {
        emit_trap(state, "pyib: key not found")?;
    }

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
    emit_binary_op(state, unit, instruction, &symbol)?;
    if state.uses_exceptions {
        emit_propagation_check(state, unit, instruction)?;
    }
    emit_integer_range_check(state, unit, instruction)?;
    Ok(())
}

/// Trap when integer arithmetic leaves the range a double represents exactly.
///
/// Tagged integers still use an f64 payload. Integer results at +/-2^53 trap
/// inclusively, since an inexact successor may have rounded back to that exact
/// boundary. This intentionally refuses some exact boundary results too.
/// The emitted result tag, rather than offset-specific analysis, also guards
/// integers read from containers/attributes. Floating-point results bypass it.
pub(crate) fn emit_integer_range_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    // Taken off and put straight back, the way `emit_swap` does. The round trip
    // is lossless here specifically: an arithmetic result was pushed through
    // `push_value_info`, which seeds the none and slice stacks with exactly the
    // `false` / `None` that pushing it again will seed. The alloca'd stack means
    // the load and store it costs do not survive mem2reg.
    let result = pop_value_info(state, unit)?;
    push_value_info(state, unit, result)?;
    let result = result.runtime;
    emit_checked_integer_result(state, result, instruction)
}

pub(crate) fn emit_checked_integer_result<'ctx>(state: &mut CompilerState<'ctx>,
    result: RuntimeValue<'ctx>, instruction: &PyInstruction) -> Result<(), String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function while checking integer range"))?;
    let limit = state.f64_type.const_float(crate::numeric::INTEGER_LIMIT);
    let negative_limit = state.f64_type.const_float(-crate::numeric::INTEGER_LIMIT);
    // Inclusive, and that is the whole point rather than an off-by-one. The
    // check sees the *rounded* result, and `2**53 + 1` rounds down to exactly
    // 2**53 -- so a strict `>` would miss the smallest wrong answer there is.
    // 2**53 is the last integer whose successor is still representable, which
    // makes "strictly below it" the range where integer arithmetic is sound.
    let above = state
        .builder
        .build_float_compare(
            FloatPredicate::OGE,
            result.payload(),
            limit,
            "int_above_range",
        )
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
    // Result tags encode the runtime operand decision, including values from
    // containers/attributes. Offset-specific type facts cannot prove their range.
    let is_int = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            result.tag(),
            tag_const(state, TAG_INT),
            "range_result_is_int",
        )
        .map_err(builder_error)?;
    let out_of_range = state
        .builder
        .build_and(is_int, out_of_range, "integer_out_of_range")
        .map_err(builder_error)?;

    let trap_bb = state.context.append_basic_block(function, "int_range_trap");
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

/// Guard an invalid operation before evaluating its result. A program
/// with exception support raises and transfers; otherwise it exits by name.
pub(crate) fn emit_condition_error_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
    bad: IntValue<'ctx>,
    code: u64,
    message: &str,
) -> Result<(), String> {
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no function for error check"))?;
    let raise = state.context.append_basic_block(function, "condition_error");
    let ok = state.context.append_basic_block(function, "condition_ok");
    state.builder.build_conditional_branch(bad, raise, ok).map_err(builder_error)?;
    state.builder.position_at_end(raise);
    if state.uses_exceptions {
        emit_raise_builtin(state, unit, instruction, code, message)?;
    } else {
        emit_trap(state, &format!("pyib: {message}"))?;
    }
    state.builder.position_at_end(ok);
    Ok(())
}

/// CPython 3.14 and later word every operator's zero division the same way
/// (3.12 said "integer modulo by zero" and so on); pyib follows the newest.
pub(crate) fn zero_division_message(_symbol: &str) -> &'static str {
    "division by zero"
}





/// Return from the current function with the exception still in flight so the
/// caller (or `main`) can observe it. No runtime cleanup runs: any lists/dicts
/// must stay alive for a caller that catches the exception.
#[derive(Clone, Copy, Debug)]
enum ExceptionReturn { Tagged, BooleanCallback, EntryStatus, NumericCallback, Void }

pub(crate) fn emit_exc_return<'ctx>(state: &mut CompilerState<'ctx>) -> Result<(), String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("exception return outside a function")?;
    let ty = function.get_type().get_return_type();
    // C callbacks and entry functions carry the exception in shared state;
    // their sentinel must still obey their declared LLVM return convention.
    let convention = match ty {
        None => ExceptionReturn::Void,
        Some(BasicTypeEnum::IntType(t)) if t.get_bit_width() == 1 => ExceptionReturn::BooleanCallback,
        Some(BasicTypeEnum::IntType(t)) if t.get_bit_width() == 32 => ExceptionReturn::EntryStatus,
        Some(BasicTypeEnum::FloatType(t)) if t == state.f64_type => ExceptionReturn::NumericCallback,
        Some(BasicTypeEnum::StructType(t)) if t == state.tagged_type => ExceptionReturn::Tagged,
        _ => return Err("unsupported exception return convention".into()),
    };
    match convention {
        ExceptionReturn::Void => {
            state.builder.build_return(None).map_err(builder_error)?;
            return Ok(());
        }
        ExceptionReturn::BooleanCallback => {
            state.builder.build_return(Some(&state.context.bool_type().const_zero())).map_err(builder_error)?;
            return Ok(());
        }
        ExceptionReturn::EntryStatus => {
            state.builder.build_return(Some(&state.i32_type.const_int(1, false))).map_err(builder_error)?;
            return Ok(());
        }
        ExceptionReturn::NumericCallback => {
            state.builder.build_return(Some(&state.f64_type.const_zero())).map_err(builder_error)?;
            return Ok(());
        }
        ExceptionReturn::Tagged => {}
    }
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
    unit: &UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    if !state.uses_exceptions || state.defer_propagation {
        return Ok(());
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "no current function for exception check"))?;
    let code = state
        .builder
        .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::ExcType)?, "exc_check")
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


/// Put `raised` in flight, without transferring: the instance is built if a
/// class was named, its class code is read back, and both globals are set.
///
/// `emit_raise_varargs` is this plus the stack and the transfer. The IR splits
/// them because there the transfer is the block's terminator.
pub(crate) fn emit_raise_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    raised: StackValueInfo<'ctx>,
) -> Result<(), String> {
    let instance = emit_exception_instance(state, unit, raised)?;
    let code = emit_exc_field(state, state.exc_codes_ptr, instance, "raise_code")?;
    store_raised(state, code, instance)
}

/// `raise X from Y`: record `cause` as `X.__cause__`.
pub(crate) fn emit_set_cause<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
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
pub(crate) fn emit_reraise_current<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
) -> Result<(), String> {
    let code = state
        .builder
        .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::ExcCurrent)?, "reraise_code")
        .map_err(builder_error)?
        .into_int_value();
    let instance = state
        .builder
        .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::ExcCurrentValue)?, "reraise_value")
        .map_err(builder_error)?
        .into_int_value();
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while reraising an exception".to_owned())?;
    let missing = state
        .context
        .append_basic_block(function, "reraise_missing");
    let active = state.context.append_basic_block(function, "reraise_active");
    let ready = state.context.append_basic_block(function, "reraise_ready");
    let is_missing = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            code,
            state.i32_type.const_zero(),
            "reraise_no_exception",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_missing, missing, active)
        .map_err(builder_error)?;

    state.builder.position_at_end(missing);
    let runtime_code = state.i32_type.const_int(
        state
            .exc_classes
            .builtin_code("RuntimeError")
            .expect("builtin RuntimeError"),
        false,
    );
    let message = runtime_string_value(state, string_id(state, "No active exception to reraise")?)?;
    let raised = emit_construct_exception(
        state,
        unit,
        runtime_code,
        &[StackValueInfo {
            runtime: message,
            known_tag: Some(TAG_STRING),
            known_string_id: None,
            known_argparser_id: None,
            known_global_name: None,
        }],
    )?;
    let id = emit_id_index(state, raised.payload(), "reraise_missing_instance")?;
    store_raised(state, runtime_code, id)?;
    state
        .builder
        .build_unconditional_branch(ready)
        .map_err(builder_error)?;

    state.builder.position_at_end(active);
    store_raised(state, code, instance)?;
    state
        .builder
        .build_unconditional_branch(ready)
        .map_err(builder_error)?;
    state.builder.position_at_end(ready);
    Ok(())
}

/// Clear the in-flight flag and hand the landing pad its exception instance.
/// PUSH_EXC_INFO installs handler state; cleanup pads must not overwrite it.
///
/// This is `emit_landing_pads` minus the two things SSA removes -- the `sp`
/// rewind and the pushes -- and it is what `Inst::Catch` emits.
pub(crate) fn emit_catch_current<'ctx>(
    state: &CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let instance = state
        .builder
        .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::ExcValue)?, "catch_value")
        .map_err(builder_error)?
        .into_int_value();
    store_exc_type(state, state.i32_type.const_zero())?;
    let generation = emit_exc_generation(state, instance)?;
    Ok(RuntimeValue::new(
        emit_pack_id(state, instance, generation, "catch_value_f64")?,
        tag_const(state, TAG_EXCEPTION),
    ))
}

/// Preserve the outer handler as an ordinary rooted exception value (or None).
pub(crate) fn emit_push_exception<'ctx>(
    state: &CompilerState<'ctx>,
    exception: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let code = state
        .builder
        .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::ExcCurrent)?, "previous_code")
        .map_err(builder_error)?
        .into_int_value();
    let id = state
        .builder
        .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::ExcCurrentValue)?, "previous_id")
        .map_err(builder_error)?
        .into_int_value();
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while saving exception state".to_owned())?;
    let empty = state.builder.get_insert_block().unwrap();
    let active = state
        .context
        .append_basic_block(function, "previous_exception");
    let ready = state
        .context
        .append_basic_block(function, "exception_saved");
    let present = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::NE,
            code,
            state.i32_type.const_zero(),
            "previous_present",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(present, active, ready)
        .map_err(builder_error)?;
    state.builder.position_at_end(active);
    let generation = emit_exc_generation(state, id)?;
    let packed = emit_pack_id(state, id, generation, "previous_packed")?;
    state
        .builder
        .build_unconditional_branch(ready)
        .map_err(builder_error)?;
    state.builder.position_at_end(ready);
    let value_phi = state
        .builder
        .build_phi(state.f64_type, "previous_value")
        .map_err(builder_error)?;
    value_phi.add_incoming(&[(&state.f64_type.const_zero(), empty), (&packed, active)]);
    let tag_phi = state
        .builder
        .build_phi(state.i32_type, "previous_tag")
        .map_err(builder_error)?;
    tag_phi.add_incoming(&[
        (&tag_const(state, TAG_NONE), empty),
        (&tag_const(state, TAG_EXCEPTION), active),
    ]);
    let incoming_id = emit_id_index(state, exception.payload(), "handler_id")?;
    let incoming_code = emit_exc_field(state, state.exc_codes_ptr, incoming_id, "handler_code")?;
    state
        .builder
        .build_store(emit_exec_field_ptr(state, ExecField::ExcCurrent)?, incoming_code)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(emit_exec_field_ptr(state, ExecField::ExcCurrentValue)?, incoming_id)
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(
        value_phi.as_basic_value().into_float_value(),
        tag_phi.as_basic_value().into_int_value(),
    ))
}

pub(crate) fn emit_restore_exception<'ctx>(
    state: &CompilerState<'ctx>,
    previous: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function while restoring exception state".to_owned())?;
    let empty = state
        .context
        .append_basic_block(function, "restore_no_exception");
    let active = state
        .context
        .append_basic_block(function, "restore_exception");
    let ready = state
        .context
        .append_basic_block(function, "exception_restored");
    let present = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            previous.tag(),
            tag_const(state, TAG_EXCEPTION),
            "restore_present",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(present, active, empty)
        .map_err(builder_error)?;
    state.builder.position_at_end(empty);
    state
        .builder
        .build_store(emit_exec_field_ptr(state, ExecField::ExcCurrent)?, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(emit_exec_field_ptr(state, ExecField::ExcCurrentValue)?, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(ready)
        .map_err(builder_error)?;
    state.builder.position_at_end(active);
    let id = emit_id_index(state, previous.payload(), "restore_id")?;
    let code = emit_exc_field(state, state.exc_codes_ptr, id, "restore_code")?;
    state
        .builder
        .build_store(emit_exec_field_ptr(state, ExecField::ExcCurrent)?, code)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(emit_exec_field_ptr(state, ExecField::ExcCurrentValue)?, id)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(ready)
        .map_err(builder_error)?;
    state.builder.position_at_end(ready);
    Ok(())
}

/// Hand the row of the exception a handler just finished with back to its free
/// list, and free the args tuple that was built with it.
///
/// DESIGN.md#memory's first open leak, and the mirror of `emit_new_exception_function`:
/// the exception table is the *generated module's*, so a release is emitted
/// rather than called. What is written here has to agree with `sweep_exceptions`
/// in `runtime/collect.c`, the only other writer of this free list -- a negative
/// code marks the row dead, the generation is bumped so an id issued against
/// this occupant fails its check, and the row goes on the list whose head is
/// biased by one. Order matters: bump, then push (DESIGN.md#memory invariant 2).
///
/// Emitted only at an `ExcHandled` that `escape::handled_exceptions` accepted,
/// which is where the proof lives. Two things are deliberately *not* freed:
///
/// * the **message**, because `emit_exception_message` hands back the argument
///   itself when it is already a string, so `raise ValueError(text)` stores a
///   row the caller still owns;
/// * the **cause**, which is another instance with its own life.
///
/// The args tuple is different: `emit_construct_exception` builds it here, for
/// this instance, and nothing else can name it once `.args` is refused --
/// which is condition 2 of the proof. Releasing a list is shallow, so what the
/// program put *in* the tuple is untouched.
pub(crate) fn emit_release_handled_exception<'ctx>(
    state: &mut CompilerState<'ctx>,
    previous: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "no current function to release a handled exception in".to_owned())?;
    let id = state
        .builder
        .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::ExcCurrentValue)?, "handled_value")
        .map_err(builder_error)?
        .into_int_value();
    let code = emit_exc_field(state, state.exc_codes_ptr, id, "handled_code")?;
    // Already on the free list. The analysis says this cannot happen; the check
    // is here for the same reason `pyib_str_release` has one, and it is the
    // cheap half of DESIGN.md#memory invariant 1 -- a row pushed twice would be handed
    // out twice, and two live instances sharing a row is a wrong answer rather
    // than a leak.
    let live = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::SGE,
            code,
            state.i32_type.const_zero(),
            "handled_row_live",
        )
        .map_err(builder_error)?;
    // A nested handler can catch the very same instance as its outer handler.
    // POP_EXCEPT must keep that row alive for the state it restores.
    let previous_id = emit_id_index(state, previous.payload(), "handled_previous_id")?;
    let same_id = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            id,
            previous_id,
            "handled_same_previous_id",
        )
        .map_err(builder_error)?;
    let previous_is_exception = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            previous.tag(),
            tag_const(state, TAG_EXCEPTION),
            "handled_previous_exception",
        )
        .map_err(builder_error)?;
    let retained = state
        .builder
        .build_and(same_id, previous_is_exception, "handled_retained")
        .map_err(builder_error)?;
    let disposable = state
        .builder
        .build_not(retained, "handled_disposable")
        .map_err(builder_error)?;
    let live = state
        .builder
        .build_and(live, disposable, "handled_releasable")
        .map_err(builder_error)?;
    let release_bb = state.context.append_basic_block(function, "exc_release");
    let after_bb = state.context.append_basic_block(function, "exc_released");
    state
        .builder
        .build_conditional_branch(live, release_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(release_bb);
    let args = emit_exc_value_field(state, state.exc_args_ptr, id, "handled_args")?;
    state
        .builder
        .build_call(
            state.rt.get("pyib_release_value"),
            &[args.into(), tag_const(state, TAG_TUPLE).into()],
            "",
        )
        .map_err(builder_error)?;
    let code_slot = emit_exc_field_ptr(state, state.exc_codes_ptr, id, "handled_code_slot")?;
    state
        .builder
        .build_store(code_slot, state.i32_type.const_all_ones())
        .map_err(builder_error)?;
    let gen_slot = emit_exc_field_ptr(state, state.exc_gens_ptr, id, "handled_gen_slot")?;
    let generation = state
        .builder
        .build_load(state.i32_type, gen_slot, "handled_gen")
        .map_err(builder_error)?
        .into_int_value();
    let bumped = state
        .builder
        .build_int_add(generation, state.i32_type.const_int(1, false), "handled_gen_next")
        .map_err(builder_error)?;
    let masked = state
        .builder
        .build_and(
            bumped,
            state.i32_type.const_int(ID_GEN_MASK, false),
            "handled_gen_masked",
        )
        .map_err(builder_error)?;
    state.builder.build_store(gen_slot, masked).map_err(builder_error)?;
    let head = state
        .builder
        .build_load(state.i32_type, state.exc_free_head_ptr, "handled_free_head")
        .map_err(builder_error)?
        .into_int_value();
    let link_slot = emit_exc_field_ptr(state, state.exc_links_ptr, id, "handled_link_slot")?;
    state.builder.build_store(link_slot, head).map_err(builder_error)?;
    let biased = state
        .builder
        .build_int_add(id, state.i32_type.const_int(1, false), "handled_free_next")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(state.exc_free_head_ptr, biased)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    Ok(())
}

/// The class code a name resolves to, builtin or user-defined, or `None` when
/// the name is not an exception class here.
pub(crate) fn exception_class_code(
    state: &CompilerState<'_>,
    module: &str,
    name: &str,
) -> Option<u64> {
    if let Some(builtin) = name.strip_prefix("$builtins:") {
        return state.exc_classes.builtin_code(builtin);
    }
    if name.contains(':') {
        return state.exc_classes.custom_code(name);
    }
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
    unit: &mut UnitState<'ctx>,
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


/// Whether `exc` is caught by `except cls:`.
///
/// The ordinary `except ValueError:` names a class the compiler can see, and
/// walks the class chain inline. Every other `cls` -- a tuple, or a value
/// whose kind is only known at run time -- goes to `pyib_value_exc_match`,
/// which is total: a class matches along the chain, a tuple of classes
/// matches any, and anything else (`except 42`, a list, a tuple holding a
/// non-class) is CPython's TypeError, raised in place of the exception being
/// handled. A tuple's id was once read here as a class code when its kind
/// was not settled.
///
/// The stack-shuffling half of `CHECK_EXC_MATCH` lives in the caller, because
/// the IR path has the two values already and no stack to take them off.
pub(crate) fn emit_exc_match_info<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    exc: StackValueInfo<'ctx>,
    cls: StackValueInfo<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let known = cls.known_tag.or_else(|| cls.runtime.tag().get_zero_extended_constant());
    if known == Some(TAG_EXC_CLASS) {
        return emit_exc_match_value(state, exc.runtime.payload(), cls.runtime.payload());
    }
    emit_protocol_exc_match(state, unit, exc.runtime.payload(), cls.runtime)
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
        .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::ExcType)?, "main_exc")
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
        .build_load(state.i32_type, emit_exec_field_ptr(state, ExecField::ExcValue)?, "uncaught_instance")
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

/// A C helper reports an error without aborting, so Python handlers can catch it.
pub(crate) fn emit_runtime_status_check<'ctx>(
    state: &mut CompilerState<'ctx>, unit: &UnitState<'ctx>, instruction: &PyInstruction,
    status: IntValue<'ctx>, expected: u64, code: u64, message: &str,
) -> Result<(), String> {
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or_else(|| "missing function for runtime status check".to_owned())?;
    let failed = state.builder.build_int_compare(inkwell::IntPredicate::EQ, status,
        state.i32_type.const_int(expected, false), "runtime_failed").map_err(builder_error)?;
    let bad = state.context.append_basic_block(function, "runtime_error");
    let ok = state.context.append_basic_block(function, "runtime_success");
    state.builder.build_conditional_branch(failed, bad, ok).map_err(builder_error)?;
    state.builder.position_at_end(bad);
    if state.uses_exceptions {
        emit_raise_builtin(state, unit, instruction, code, message)?;
    } else {
        emit_trap(state, message)?;
    }
    state.builder.position_at_end(ok);
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn builtin_codes_match_their_constants() {
        let table = collect_exception_classes(&HashMap::new()).expect("builtins only");
        for (name, code) in [
            ("Exception", EXC_CODE_EXCEPTION),
            ("ZeroDivisionError", EXC_CODE_ZERO_DIVISION),
            ("ArithmeticError", EXC_CODE_ARITHMETIC),
            ("LookupError", EXC_CODE_LOOKUP),
            ("EOFError", EXC_CODE_EOF),
            ("BaseException", EXC_CODE_BASE_EXCEPTION),
        ] {
            assert_eq!(table.builtin_code(name), Some(code), "{name}");
            assert_eq!(table.name(code), name);
        }
        assert_eq!(table.parents[EXC_CODE_EXCEPTION as usize], EXC_CODE_BASE_EXCEPTION);
        assert_eq!(table.parents[EXC_CODE_BASE_EXCEPTION as usize], 0);
    }
}
