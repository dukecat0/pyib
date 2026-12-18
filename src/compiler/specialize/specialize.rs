use super::*;

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum AbstractType {
    Bottom,
    /// Numeric, but of unknown kind -- what an `int` and a `float` meet at.
    ///
    /// This used to mean "a number", with `Integer` refining it, because there
    /// was one number tag and the refinement bought only the 2^53 check. The
    /// two have their own tags now and print differently, so a name holding an
    /// int on one path and a float on another has no single tag: this is that
    /// state. It stays unboxable -- both kinds keep a `double` payload -- but
    /// `stable_tag_locals` can no longer name its tag.
    Number,
    /// Provably a Python `float`.
    Float,
    /// Provably a Python `int`.
    Integer,
    Bool,
    String,
    List,
    Tuple,
    Dict,
    Range,
    /// A generator. Tracked so a generator stored in a variable still carries
    /// TAG_GENERATOR at the loop that drives it -- without it the tag is lost
    /// at the block boundary and the loop reads the generator id as a list.
    Generator,
    Top,
}

impl AbstractType {
    pub(crate) fn meet(self, other: Self) -> Self {
        use AbstractType::*;
        match (self, other) {
            (Bottom, value) | (value, Bottom) => value,
            (Top, _) | (_, Top) => Top,
            (left, right) if left == right => left,
            // An int meeting a float is still numeric, and worth saying so:
            // both keep a `double` payload, so the name is still unboxable and
            // arithmetic on it still skips the string dispatch. What it is not
            // is *typed* -- see `stable_tag_for`, which answers `None` here.
            //
            // `Bool` is deliberately not part of this. Python calls it an int,
            // but pyib gives it its own runtime tag, and that tag is what makes
            // it print as `True` rather than `1`.
            (Integer, Float) | (Float, Integer) => Number,
            (Number, Float) | (Float, Number) => Number,
            (Number, Integer) | (Integer, Number) => Number,
            _ => Top,
        }
    }

    /// Whether this is numeric at all, whichever kind of number it is.
    pub(crate) fn is_number(self) -> bool {
        matches!(
            self,
            AbstractType::Number | AbstractType::Float | AbstractType::Integer
        )
    }
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub(crate) enum AbstractCallTarget {
    Print,
    Range,
    Len,
    Bool,
    Sum,
    Min,
    Max,
    Abs,
    Int,
    Float,
    Str,
    List,
    Tuple,
    Reversed,
    Exit,
    Format,
    ListMethod(String),
    StringMethod(String),
    UserFunction(String),
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub(crate) struct TypeState {
    pub(crate) locals: HashMap<String, AbstractType>,
    pub(crate) stack: Vec<AbstractType>,
    pub(crate) call_targets: Vec<AbstractCallTarget>,
}

impl TypeState {
    pub(crate) fn bottom() -> Self {
        Self {
            locals: HashMap::new(),
            stack: Vec::new(),
            call_targets: Vec::new(),
        }
    }

    pub(crate) fn entry(
        unit: &CodeUnit,
        param_names: &HashSet<String>,
        parameter_types: Option<&Vec<AbstractType>>,
    ) -> Self {
        let mut locals = HashMap::new();
        for name in collect_variable_names(unit) {
            // A parameter arrives holding anything; every other name holds
            // nothing yet. `Bottom` is what "nothing yet" means, and `meet`
            // already treats it as the identity, so a name assigned on only
            // one branch still merges to that branch's type. Seeding `Number`
            // instead would claim a type the code has not justified -- the
            // name would read as Number before its first store and as its real
            // type after, which is indistinguishable from a name that genuinely
            // changes type.
            let ty = if param_names.contains(&name) {
                // What every call site was seen to pass, where the call graph
                // was complete enough to say. `Top` otherwise, which is what
                // this always used to be -- and what makes every operation on
                // a parameter a runtime dispatch.
                parameter_types
                    .and_then(|types| {
                        unit.varnames
                            .iter()
                            .position(|varname| *varname == name)
                            .and_then(|index| types.get(index))
                            .copied()
                    })
                    .unwrap_or(AbstractType::Top)
            } else {
                AbstractType::Bottom
            };
            locals.insert(name, ty);
        }
        Self {
            locals,
            stack: Vec::new(),
            call_targets: Vec::new(),
        }
    }

    pub(crate) fn merge(predecessors: impl Iterator<Item = Self>) -> Self {
        let mut merged = Self::bottom();
        let mut first = true;
        for state in predecessors {
            if first {
                merged = state;
                first = false;
            } else {
                merged = merged.meet_state(&state);
            }
        }
        merged
    }

    pub(crate) fn meet_state(&self, other: &Self) -> Self {
        let mut locals = HashMap::new();
        let names: HashSet<String> = self
            .locals
            .keys()
            .chain(other.locals.keys())
            .cloned()
            .collect();
        for name in names {
            let left = self
                .locals
                .get(&name)
                .copied()
                .unwrap_or(AbstractType::Bottom);
            let right = other
                .locals
                .get(&name)
                .copied()
                .unwrap_or(AbstractType::Bottom);
            locals.insert(name, left.meet(right));
        }

        let stack = if self.stack.len() == other.stack.len() {
            self.stack
                .iter()
                .zip(other.stack.iter())
                .map(|(left, right)| left.meet(*right))
                .collect()
        } else {
            Vec::new()
        };

        Self {
            locals,
            stack,
            call_targets: Vec::new(),
        }
    }
}

pub(crate) fn return_tag_to_abstract(tag: u64) -> AbstractType {
    match tag {
        TAG_FLOAT => AbstractType::Float,
        TAG_INT => AbstractType::Integer,
        TAG_BOOL => AbstractType::Bool,
        TAG_STRING => AbstractType::String,
        TAG_LIST => AbstractType::List,
        TAG_TUPLE => AbstractType::Tuple,
        TAG_DICT => AbstractType::Dict,
        TAG_RANGE => AbstractType::Range,
        TAG_GENERATOR => AbstractType::Generator,
        _ => AbstractType::Top,
    }
}

pub(crate) fn abstract_const_type(instruction: &PyInstruction) -> AbstractType {
    if crate::numeric::bigint_decimal(&instruction.argval).is_some() {
        return AbstractType::Top;
    }
    match &instruction.argval {
        JsonValue::String(value) if !value.starts_with("<code object ") => AbstractType::String,
        JsonValue::Bool(_) => AbstractType::Bool,
        JsonValue::Array(_) => AbstractType::Tuple,
        // `None` must not be unboxed as a number: its payload is 0.0 but the
        // TAG_NONE tag is what makes it print as `None`, and unboxing drops it.
        JsonValue::Null => AbstractType::Top,
        // The one place int and float are still told apart. `dis` hands the
        // constant over as Python wrote it and the JSON bridge keeps the
        // distinction, so `1` arrives as an integer and `1.0` as a float. That
        // is what lets the 2^53 check fire only where CPython would have been
        // exact and pyib is not.
        JsonValue::Number(number) if !number.is_f64() => AbstractType::Integer,
        _ => AbstractType::Float,
    }
}

pub(crate) fn resolve_call_target(
    name: &str,
    module: &str,
    opname: &str,
    function_names: &HashSet<String>,
) -> Option<AbstractCallTarget> {
    if opname == "LOAD_FAST" {
        return None;
    }
    match name {
        "print" => Some(AbstractCallTarget::Print),
        "range" => Some(AbstractCallTarget::Range),
        "len" => Some(AbstractCallTarget::Len),
        // A user `def bool()` shadows the builtin, which `tests/cases/boolean.py`
        // relies on. The other builtins here do not yield that way; they
        // predate any test that shadows them.
        "bool" if !function_names.contains(name) => Some(AbstractCallTarget::Bool),
        "sum" => Some(AbstractCallTarget::Sum),
        "min" => Some(AbstractCallTarget::Min),
        "max" => Some(AbstractCallTarget::Max),
        "abs" => Some(AbstractCallTarget::Abs),
        "int" => Some(AbstractCallTarget::Int),
        "float" => Some(AbstractCallTarget::Float),
        "str" => Some(AbstractCallTarget::Str),
        "list" => Some(AbstractCallTarget::List),
        "tuple" => Some(AbstractCallTarget::Tuple),
        "reversed" => Some(AbstractCallTarget::Reversed),
        "exit" | "quit" => Some(AbstractCallTarget::Exit),
        // Qualified before the lookup, because `function_names` holds
        // `module:qualname` and the instruction carries the bare name. Without
        // this the arm never fired at all -- no call was ever recognised as a
        // user function, so `function_return_tags` never reached a caller and
        // `infer_parameter_types` saw no call sites.
        //
        // Deliberately only the same-module spelling, not the alias map: an
        // imported function resolves elsewhere and is simply not recognised
        // here, which costs a specialisation and claims nothing. That matters
        // because `infer_parameter_types` counts the calls it recognises
        // against every mention of the name, so an unrecognised one makes it
        // give up rather than guess.
        _ => {
            let qualified = format!("{module}:{name}");
            function_names
                .contains(&qualified)
                .then(|| AbstractCallTarget::UserFunction(qualified))
        }
    }
}

/// Operations that can take two in-range integers out of range.
///
/// This marks the checked +, - and * family, not every operation that can
/// promote. // and % use their own exact, normalizing helper (legacy wide
/// operands and i64::MIN / -1 preclude claiming an inline integer result).
/// Keep them out of `integer_ops`, which also drives the legacy 53-bit check.
pub(crate) fn is_magnitude_growing_op(symbol: &str) -> bool {
    matches!(symbol.trim(), "+" | "+=" | "-" | "-=" | "*" | "*=")
}

pub(crate) fn transfer_instruction(
    state: &mut TypeState,
    instruction: &PyInstruction,
    function_names: &HashSet<String>,
    function_return_tags: &HashMap<String, Option<u64>>,
    integer_ops: &mut HashSet<usize>,
    call_arguments: &mut Vec<(String, Vec<AbstractType>)>,
    module: &str,
) {
    let pop_stack =
        |state: &mut TypeState| -> AbstractType { state.stack.pop().unwrap_or(AbstractType::Top) };

    match instruction.opname.as_str() {
        "CACHE" | "EXTENDED_ARG" | "NOP" | "RESUME" | "PUSH_NULL" | "PRECALL" | "END_FOR"
        | "FORMAT_VALUE" => {}
        "LOAD_CONST" => {
            if instruction.argval.as_array().is_some() {
                state.stack.push(AbstractType::List);
            } else {
                state.stack.push(abstract_const_type(instruction));
            }
        }
        "LOAD_SMALL_INT" => state.stack.push(AbstractType::Integer),
        "LOAD_NAME" | "LOAD_GLOBAL" => {
            if let Some(name) = extract_name(instruction) {
                if let Some(target) =
                    resolve_call_target(
                        &name,
                        module,
                        instruction.opname.as_str(),
                        function_names,
                    )
                {
                    state.call_targets.push(target);
                } else {
                    state
                        .stack
                        .push(*state.locals.get(&name).unwrap_or(&AbstractType::Top));
                }
            } else {
                state.stack.push(AbstractType::Top);
            }
        }
        "LOAD_FAST" => {
            if let Some(name) = extract_name(instruction) {
                state
                    .stack
                    .push(*state.locals.get(&name).unwrap_or(&AbstractType::Top));
            } else {
                state.stack.push(AbstractType::Top);
            }
        }
        "STORE_NAME" | "STORE_FAST" | "STORE_GLOBAL" => {
            if let Some(name) = extract_name(instruction) {
                let value = pop_stack(state);
                state.locals.insert(name, value);
            } else {
                let _ = pop_stack(state);
            }
        }
        "UNARY_NEGATIVE" => {
            let value = pop_stack(state);
            // Negating the legacy inline i64 minimum promotes to a heap int.
            state.stack.push(match value {
                AbstractType::Integer => AbstractType::Top,
                AbstractType::Float => AbstractType::Float,
                AbstractType::Number => AbstractType::Top,
                _ => AbstractType::Top,
            });
        }
        "BINARY_OP"
        | "BINARY_ADD"
        | "BINARY_SUBTRACT"
        | "BINARY_MULTIPLY"
        | "BINARY_FLOOR_DIVIDE"
        | "BINARY_MODULO" => {
            let rhs = pop_stack(state);
            let lhs = pop_stack(state);
            let symbol = if instruction.opname == "BINARY_OP" {
                instruction.argrepr.as_str()
            } else {
                match instruction.opname.as_str() {
                    "BINARY_ADD" => "+",
                    "BINARY_SUBTRACT" => "-",
                    "BINARY_MULTIPLY" => "*",
                    "BINARY_FLOOR_DIVIDE" => "//",
                    "BINARY_MODULO" => "%",
                    _ => "",
                }
            };
            // `Bottom` is "no value yet", not "any value", so it propagates
            // rather than widening. That distinction is what lets
            // `infer_parameter_types` start optimistically: on the first pass a
            // recursive function's parameters are `Bottom`, and `row + 1` has
            // to stay `Bottom` so the self-call contributes nothing to the meet
            // instead of contributing `Top` and poisoning it forever.
            if lhs == AbstractType::Bottom || rhs == AbstractType::Bottom {
                state.stack.push(AbstractType::Bottom);
                return;
            }
            let both_integers = lhs == AbstractType::Integer && rhs == AbstractType::Integer;
            // Only +, - and * use this legacy marker. Division/remainder
            // normalize exact results themselves and must not get a posttrap.
            if both_integers && is_magnitude_growing_op(symbol) {
                integer_ops.insert(instruction.offset);
            }
            let result = match symbol {
                "+" | "+=" if lhs == AbstractType::String || rhs == AbstractType::String => {
                    if lhs == AbstractType::String && rhs == AbstractType::String {
                        AbstractType::String
                    } else {
                        AbstractType::Top
                    }
                }
                // True division is the one arm that leaves the integers behind:
                // `3 / 2` is 1.5, and even `4 / 2` is a float in Python.
                "/" | "/=" if lhs.is_number() && rhs.is_number() => AbstractType::Float,
                // `int ** int` is an int only when the exponent is
                // non-negative, so two integers leave the kind unknown. It is
                // deliberately not magnitude-growing either: `pyib_pow_value`
                // keeps the 2^53 trap itself, so the range check has nothing
                // to add.
                "**" | "**=" if lhs.is_number() && rhs.is_number() => {
                    if lhs == AbstractType::Float || rhs == AbstractType::Float {
                        AbstractType::Float
                    } else {
                        AbstractType::Number
                    }
                }
                // Integer means an unboxed f64-safe payload, not a heap
                // BigInt handle. Promotion must keep the result fully tagged.
                "+" | "+=" | "-" | "-=" | "*" | "*=" if both_integers => AbstractType::Top,
                "%" | "%=" if lhs == AbstractType::String => AbstractType::String,
                "//" | "//=" | "%" | "%=" => {
                    let inline_numeric = |ty| matches!(ty,
                        AbstractType::Integer | AbstractType::Bool |
                        AbstractType::Float | AbstractType::Number);
                    if inline_numeric(lhs) && inline_numeric(rhs)
                        && (lhs == AbstractType::Float || rhs == AbstractType::Float) {
                        AbstractType::Float
                    } else {
                        AbstractType::Top
                    }
                }
                // A float anywhere gives a float; a number of unknown kind
                // leaves the result unknown too.
                "+" | "+=" | "-" | "-=" | "*" | "*="
                    if lhs.is_number() && rhs.is_number() =>
                {
                    if is_magnitude_growing_op(symbol)
                        && lhs != AbstractType::Float && rhs != AbstractType::Float {
                        AbstractType::Top
                    } else if lhs == AbstractType::Number || rhs == AbstractType::Number {
                        AbstractType::Number
                    } else {
                        AbstractType::Float
                    }
                }
                _ => AbstractType::Top,
            };
            state.stack.push(result);
        }
        "COMPARE_OP" | "CONTAINS_OP" => {
            pop_stack(state);
            pop_stack(state);
            state.stack.push(AbstractType::Bool);
        }
        "UNARY_NOT" => {
            pop_stack(state);
            state.stack.push(AbstractType::Bool);
        }
        "COPY" => {
            let depth = instruction.arg.unwrap_or(0).max(0) as usize;
            let len = state.stack.len();
            let copied = if depth >= 1 && depth <= len {
                state.stack[len - depth]
            } else {
                AbstractType::Top
            };
            state.stack.push(copied);
        }
        "BUILD_STRING" => {
            let count = instruction.arg.unwrap_or(0).max(0) as usize;
            for _ in 0..count {
                pop_stack(state);
            }
            state.stack.push(AbstractType::String);
        }
        "BUILD_SLICE" => {
            let argc = instruction.arg.unwrap_or(0).max(0) as usize;
            for _ in 0..argc {
                pop_stack(state);
            }
            state.stack.push(AbstractType::List);
        }
        "BINARY_SLICE" => {
            pop_stack(state);
            pop_stack(state);
            // A tuple slice stays a tuple, so the result follows the source.
            let source = pop_stack(state);
            state.stack.push(match source {
                AbstractType::Tuple => AbstractType::Tuple,
                AbstractType::List => AbstractType::List,
                _ => AbstractType::Top,
            });
        }
        // The comprehension pair. `LOAD_FAST_AND_CLEAR` reads a local without
        // committing to its type -- the value is stored straight back after
        // the loop and never used -- and `LIST_APPEND` consumes the element,
        // leaving the list where it was.
        "LOAD_FAST_AND_CLEAR" => state.stack.push(AbstractType::Top),
        "LIST_APPEND" => {
            pop_stack(state);
        }
        "BUILD_LIST" | "LIST_EXTEND" => {
            if instruction.opname == "BUILD_LIST" {
                let count = instruction.arg.unwrap_or(0).max(0) as usize;
                for _ in 0..count {
                    pop_stack(state);
                }
            } else {
                pop_stack(state);
                pop_stack(state);
            }
            state.stack.push(AbstractType::List);
        }
        "BUILD_TUPLE" => {
            let count = instruction.arg.unwrap_or(0).max(0) as usize;
            for _ in 0..count {
                pop_stack(state);
            }
            state.stack.push(AbstractType::Tuple);
        }
        "UNPACK_SEQUENCE" => {
            let count = instruction.arg.unwrap_or(0).max(0) as usize;
            pop_stack(state);
            for _ in 0..count {
                state.stack.push(AbstractType::Top);
            }
        }
        // UNPACK_EX packs two counts into its operand: targets before the star
        // in the low byte, targets after it in the next. It pushes one value per
        // fixed target plus the star's list.
        "UNPACK_EX" => {
            let arg = instruction.arg.unwrap_or(0).max(0) as usize;
            pop_stack(state);
            for _ in 0..(arg >> 8) {
                state.stack.push(AbstractType::Top);
            }
            state.stack.push(AbstractType::List);
            for _ in 0..(arg & 0xFF) {
                state.stack.push(AbstractType::Top);
            }
        }
        "SWAP" => {
            let depth = instruction.arg.unwrap_or(0).max(0) as usize;
            let len = state.stack.len();
            if depth >= 2 && depth <= len {
                state.stack.swap(len - 1, len - depth);
            }
        }
        "BUILD_MAP" | "BUILD_CONST_KEY_MAP" => {
            let count = instruction.arg.unwrap_or(0).max(0) as usize;
            for _ in 0..count {
                pop_stack(state);
            }
            if instruction.opname == "BUILD_CONST_KEY_MAP" {
                pop_stack(state);
            }
            state.stack.push(AbstractType::Dict);
        }
        "BINARY_SUBSCR" => {
            pop_stack(state);
            pop_stack(state);
            state.stack.push(AbstractType::Top);
        }
        "STORE_SUBSCR" => {
            pop_stack(state);
            pop_stack(state);
            pop_stack(state);
        }
        // `xs[a:b] = v`: value, container, start, end, and nothing back.
        "STORE_SLICE" => {
            pop_stack(state);
            pop_stack(state);
            pop_stack(state);
            pop_stack(state);
        }
        "LOAD_ATTR" => {
            if let Some(name) = extract_name(instruction) {
                if matches!(
                    name.as_str(),
                    "append" | "pop" | "count" | "index" | "sort" | "reverse"
                ) {
                    state
                        .call_targets
                        .push(AbstractCallTarget::ListMethod(name.to_owned()));
                } else if is_string_method(&name) {
                    state
                        .call_targets
                        .push(AbstractCallTarget::StringMethod(name.to_owned()));
                } else if name == "format" {
                    state.call_targets.push(AbstractCallTarget::Format);
                }
            }
        }
        "SOURCE_MAKE_GENERATOR" => {
            for _ in 0..instruction.arg.unwrap_or(0).max(0) {
                pop_stack(state);
            }
            state.stack.push(AbstractType::Generator);
        }
        "GET_ITER" | "GET_YIELD_FROM_ITER" => {
            let iterable = pop_stack(state);
            state.stack.push(iterable);
        }
        // `yield from`: the value being sent is replaced by whatever the
        // sub-iterator produced -- an item on the edge that falls through to
        // `YIELD_VALUE`, the sub-iterator's result on the edge that jumps to
        // `END_SEND`. Both leave the same depth with the same unknown type, so
        // one transfer covers both.
        "SEND" => {
            pop_stack(state);
            state.stack.push(AbstractType::Top);
        }
        // `del STACK[-2]`: drops the exhausted sub-iterator from under its result.
        "END_SEND" => {
            let result = pop_stack(state);
            pop_stack(state);
            state.stack.push(result);
        }
        "FOR_ITER" => {
            let marker = pop_stack(state);
            if marker == AbstractType::Range {
                state.stack.push(AbstractType::Range);
                // `range` yields ints, which is what makes the ordinary
                // `for i in range(n): total = total + i` accumulator checkable.
                state.stack.push(AbstractType::Integer);
            } else {
                state.stack.push(marker);
                state.stack.push(AbstractType::Top);
            }
        }
        "CALL" | "CALL_FUNCTION" => {
            let argc = instruction.arg.unwrap_or(0).max(0) as usize;
            // Popped into a vector rather than discarded: these are the
            // argument types a callee's parameters could be seeded with, and
            // this is the only place in the compiler that sees them. Reversed
            // because the stack yields the last argument first.
            let mut argument_types: Vec<AbstractType> = Vec::with_capacity(argc);
            for _ in 0..argc {
                argument_types.push(pop_stack(state));
            }
            argument_types.reverse();
            if let Some(AbstractCallTarget::UserFunction(callee)) = state.call_targets.last() {
                call_arguments.push((callee.clone(), argument_types));
            }
            let result = match state.call_targets.pop() {
                Some(AbstractCallTarget::Range) => AbstractType::Range,
                Some(AbstractCallTarget::Format) => {
                    pop_stack(state);
                    AbstractType::String
                }
                Some(AbstractCallTarget::ListMethod(method)) => {
                    if !state.stack.is_empty() {
                        pop_stack(state);
                    }
                    match method.as_str() {
                        "pop" => AbstractType::Top,
                        _ => AbstractType::Number,
                    }
                }
                Some(AbstractCallTarget::StringMethod(method)) => {
                    if !state.stack.is_empty() {
                        pop_stack(state);
                    }
                    match method.as_str() {
                        "startswith" | "endswith" => AbstractType::Bool,
                        "split" => AbstractType::List,
                        _ => AbstractType::String,
                    }
                }
                // A function whose returns disagree has no single tag, so the
                // result must stay boxed.
                Some(AbstractCallTarget::UserFunction(name)) => function_return_tags
                    .get(&name)
                    .copied()
                    .flatten()
                    .map(return_tag_to_abstract)
                    .unwrap_or(AbstractType::Top),
                Some(AbstractCallTarget::Str) => AbstractType::Top,
                Some(AbstractCallTarget::List) => AbstractType::List,
                Some(AbstractCallTarget::Tuple) => AbstractType::Tuple,
                Some(AbstractCallTarget::Reversed) => AbstractType::List,
                // Both return a Python int for any argument they accept.
                // `abs` follows its operand, which has already been popped,
                // so it stays the wider `Number`.
                Some(AbstractCallTarget::Len) | Some(AbstractCallTarget::Int) => {
                    AbstractType::Integer
                }
                Some(AbstractCallTarget::Print)
                | Some(AbstractCallTarget::Bool)
                | Some(AbstractCallTarget::Abs)
                | Some(AbstractCallTarget::Float)
                | Some(AbstractCallTarget::Exit) => AbstractType::Number,
                // A promoted sum carries a handle, not an unboxed number.
                Some(AbstractCallTarget::Sum) => AbstractType::Top,
                // min/max return an element of the sequence, which may be a
                // string; unboxing the result as a number would drop its tag.
                Some(AbstractCallTarget::Min) | Some(AbstractCallTarget::Max) => AbstractType::Top,
                None => AbstractType::Top,
            };
            state.stack.push(result);
        }
        "POP_TOP" | "MAKE_FUNCTION" => {
            pop_stack(state);
            if instruction.opname == "MAKE_FUNCTION" {
                // Each set flag bit pushed one more operand below the code
                // object (defaults, kwdefaults, annotations, closure).
                let flags = instruction.arg.unwrap_or(0);
                for mask in [0x01, 0x02, 0x04, 0x08] {
                    if flags & mask != 0 {
                        pop_stack(state);
                    }
                }
                state.stack.push(AbstractType::Number);
            }
        }
        // Sets pending keyword names for the next CALL; no stack effect.
        "KW_NAMES" => {}
        // Consumes the level and fromlist constants, leaves the module.
        "IMPORT_NAME" => {
            pop_stack(state);
            pop_stack(state);
            state.stack.push(AbstractType::Top);
        }
        // Leaves a member without consuming the module.
        "IMPORT_FROM" => state.stack.push(AbstractType::Top),
        // `obj.name = value` consumes both.
        "STORE_ATTR" => {
            pop_stack(state);
            pop_stack(state);
        }
        // Pushes a callable in CPython; pyib resolves classes at compile time
        // and the matching CALL discards its operands, so nothing is pushed.
        "LOAD_BUILD_CLASS" => {}
        "RETURN_VALUE" | "RETURN_CONST" => {
            pop_stack(state);
        }
        "POP_JUMP_IF_FALSE"
        | "POP_JUMP_FORWARD_IF_FALSE"
        | "POP_JUMP_BACKWARD_IF_FALSE"
        | "POP_JUMP_IF_TRUE"
        | "POP_JUMP_FORWARD_IF_TRUE"
        | "POP_JUMP_BACKWARD_IF_TRUE"
        | "POP_JUMP_IF_NONE"
        | "POP_JUMP_IF_NOT_NONE" => {
            pop_stack(state);
        }
        "IS_OP" => {
            pop_stack(state);
            pop_stack(state);
            state.stack.push(AbstractType::Bool);
        }
        _ => {}
    }
}

pub(crate) fn transfer_block(
    instructions: &[PyInstruction],
    mut state: TypeState,
    function_names: &HashSet<String>,
    function_return_tags: &HashMap<String, Option<u64>>,
    integer_ops: &mut HashSet<usize>,
    call_arguments: &mut Vec<(String, Vec<AbstractType>)>,
    module: &str,
) -> TypeState {
    for instruction in instructions {
        transfer_instruction(
            &mut state,
            instruction,
            function_names,
            function_return_tags,
            integer_ops,
            call_arguments,
            module,
        );
    }
    state
}

pub(crate) fn collect_block_predecessors(blocks: &[Vec<PyInstruction>]) -> Vec<Vec<usize>> {
    let mut offset_to_index = HashMap::new();
    for (index, block) in blocks.iter().enumerate() {
        if let Some(first) = block.first() {
            offset_to_index.insert(first.offset, index);
        }
    }

    let mut predecessors = vec![Vec::new(); blocks.len()];
    for (index, block) in blocks.iter().enumerate() {
        let Some(last) = block.last() else {
            continue;
        };
        match last.opname.as_str() {
            "POP_JUMP_IF_FALSE"
            | "POP_JUMP_FORWARD_IF_FALSE"
            | "POP_JUMP_BACKWARD_IF_FALSE"
            | "POP_JUMP_IF_TRUE"
            | "POP_JUMP_FORWARD_IF_TRUE"
            | "POP_JUMP_BACKWARD_IF_TRUE" => {
                if let Ok(target) = jump_target(last) {
                    if let Some(&target_index) = offset_to_index.get(&target) {
                        predecessors[target_index].push(index);
                    }
                }
                if index + 1 < blocks.len() {
                    predecessors[index + 1].push(index);
                }
            }
            "FOR_ITER" | "SEND" => {
                if let Ok(target) = jump_target(last) {
                    if let Some(&target_index) = offset_to_index.get(&target) {
                        predecessors[target_index].push(index);
                    }
                }
                if index + 1 < blocks.len() {
                    predecessors[index + 1].push(index);
                }
            }
            "JUMP_FORWARD" | "JUMP_BACKWARD" | "JUMP_ABSOLUTE" | "JUMP_BACKWARD_NO_INTERRUPT" => {
                if let Ok(target) = jump_target(last) {
                    if let Some(&target_index) = offset_to_index.get(&target) {
                        predecessors[target_index].push(index);
                    }
                }
            }
            "RETURN_VALUE" | "RETURN_CONST" => {}
            _ => {
                if index + 1 < blocks.len() {
                    predecessors[index + 1].push(index);
                }
            }
        }
    }
    predecessors
}

pub(crate) fn collect_param_names(unit: &CodeUnit) -> HashSet<String> {
    // The `*args` parameter counts too: it arrives as a tuple, and seeding it
    // like an ordinary local would let the specializer unbox it and drop
    // TAG_TUPLE.
    unit.varnames
        .iter()
        .take(unit.arg_count)
        .chain(unit.vararg_name.iter())
        .chain(unit.kwarg_name.iter())
        .cloned()
        .collect()
}

pub(crate) fn analyze_unit(
    unit: &CodeUnit,
    function_names: &HashSet<String>,
    function_return_tags: &HashMap<String, Option<u64>>,
    parameter_types: &HashMap<String, Vec<AbstractType>>,
) -> SpecializationInfo {
    if unit.instructions.is_empty() {
        return SpecializationInfo::default();
    }

    let leaders = build_cfg_leaders(&unit.instructions, &unit.exception_table);
    let blocks = split_blocks(&unit.instructions, &leaders);
    let predecessors = collect_block_predecessors(&blocks);
    let entry_state = TypeState::entry(
        unit,
        &collect_param_names(unit),
        parameter_types.get(&unit.name),
    );

    let mut in_states = vec![TypeState::bottom(); blocks.len()];
    let mut out_states = vec![TypeState::bottom(); blocks.len()];
    // A block's out-state only means anything once the block has been
    // transferred at least once; until then it is still the `bottom` seed.
    let mut transferred = vec![false; blocks.len()];
    let mut integer_ops = HashSet::new();
    let mut call_arguments = Vec::new();

    for _ in 0..64 {
        let mut changed = false;
        // Rebuilt from scratch each pass so the set that survives is the one
        // the *converged* states imply. A marker left over from an early pass
        // would put a trap on an operation the converged states say is not
        // integer arithmetic at all, killing a program that is perfectly
        // correct.
        integer_ops.clear();
        // Cleared for the third reason the two above are: what survives has to
        // be what the *converged* states imply. Left to accumulate, one call
        // site would be recorded once per pass, and `infer_parameter_types`
        // counts these against the number of times the callee is named -- so a
        // duplicate would look like a caller nobody can see and give up.
        call_arguments.clear();
        for (index, block) in blocks.iter().enumerate() {
            // Predecessors that have not been transferred yet contribute
            // nothing, and meeting against their `bottom` is a loss rather
            // than a widening: a bottom stack is empty, and `meet_state`
            // clears the stack whenever the two depths disagree. A loop header
            // merged with its not-yet-visited back edge would therefore drop
            // the iterator the entry edge just pushed, and `Top` never narrows
            // back to `Range` on a later pass.
            let ready: Vec<TypeState> = predecessors[index]
                .iter()
                .filter(|&&pred| transferred[pred])
                .map(|&pred| out_states[pred].clone())
                .collect();

            let merged = if index == 0 {
                entry_state.clone()
            } else if ready.is_empty() {
                TypeState::bottom()
            } else {
                TypeState::merge(ready.into_iter())
            };

            if merged != in_states[index] {
                changed = true;
            }
            in_states[index] = merged.clone();

            let new_out = transfer_block(
                block,
                merged,
                function_names,
                function_return_tags,
                &mut integer_ops,
                &mut call_arguments,
                &unit.module,
            );
            if new_out != out_states[index] {
                changed = true;
            }
            out_states[index] = new_out;
            transferred[index] = true;
        }
        if !changed {
            break;
        }
    }

    SpecializationInfo {
        call_arguments,
        integer_ops,
    }
}

pub(crate) fn analyze_units(
    units: &[CodeUnit],
    function_names: &HashSet<String>,
    function_return_tags: &HashMap<String, Option<u64>>,
    parameter_types: &HashMap<String, Vec<AbstractType>>,
) -> HashMap<String, SpecializationInfo> {
    units
        .iter()
        .map(|unit| {
            (
                unit.name.clone(),
                analyze_unit(unit, function_names, function_return_tags, parameter_types),
            )
        })
        .collect()
}




#[cfg(test)]
mod tests {
    use super::*;
    use crate::compiler::testing::{function, instruction, offset_of};
    use serde_json::json;

    fn analyze(unit: &CodeUnit) -> SpecializationInfo {
        analyze_unit(unit, &HashSet::new(), &HashMap::new(), &HashMap::new())
    }

    #[test]
    fn division_abstract_facts_keep_possible_promotion_tagged() {
        use AbstractType::*;
        for symbol in ["//", "%", "//=", "%="] {
            for left in [Integer, Bool, Number] {
                for right in [Integer, Bool, Number] {
                    let mut state = TypeState::bottom();
                    state.stack = vec![left, right];
                    let mut integer_ops = HashSet::new();
                    transfer_instruction(&mut state, &instruction("BINARY_OP").repr(symbol),
                        &HashSet::new(), &HashMap::new(), &mut integer_ops,
                        &mut Vec::new(), "__main__");
                    assert_eq!(state.stack, vec![Top], "{left:?} {symbol} {right:?}");
                    assert!(integer_ops.is_empty(), "no legacy 53-bit postcheck for {symbol}");
                }
            }
            for (left, right) in [(Float, Integer), (Number, Float), (Float, Bool)] {
                let mut state = TypeState::bottom();
                state.stack = vec![left, right];
                transfer_instruction(&mut state, &instruction("BINARY_OP").repr(symbol),
                    &HashSet::new(), &HashMap::new(), &mut HashSet::new(),
                    &mut Vec::new(), "__main__");
                assert_eq!(state.stack, vec![Float]);
            }
        }
    }









    #[test]
    fn meet_keeps_agreeing_types_and_widens_the_rest() {
        use AbstractType::*;
        assert_eq!(Number.meet(Number), Number);
        assert_eq!(Number.meet(Bottom), Number);
        assert_eq!(Bottom.meet(String), String);
        assert_eq!(Number.meet(String), Top);
        assert_eq!(Number.meet(Top), Top);
    }

    #[test]
    fn meeting_stacks_of_different_depths_gives_up_on_the_stack() {
        let mut left = TypeState::bottom();
        left.stack = vec![AbstractType::Number];
        let mut right = TypeState::bottom();
        right.stack = vec![AbstractType::Number, AbstractType::Number];

        assert!(left.meet_state(&right).stack.is_empty());
    }

    /// The integer facts the 2^53 check rests on.
    ///
    /// The check is only sound because `integer_ops` marks nothing it cannot
    /// prove: a float operand means the double *is* CPython's answer, so a
    /// marker there would trap a correct program. Both directions matter, and
    /// the negative ones are the ones that would go unnoticed.
    fn integer_ops_of(instructions: Vec<PyInstruction>) -> HashSet<usize> {
        analyze(&function("f", instructions)).integer_ops
    }

    #[test]
    fn promoting_arithmetic_never_claims_a_raw_numeric_result() {
        for symbol in ["+", "-", "*", "+=", "-=", "*="] {
            for ty in [AbstractType::Integer, AbstractType::Number] {
                let mut state = TypeState::bottom();
                state.stack = vec![ty, ty];
                transfer_instruction(&mut state, &instruction("BINARY_OP").repr(symbol),
                    &HashSet::new(), &HashMap::new(), &mut HashSet::new(),
                    &mut Vec::new(), "__main__");
                assert_eq!(state.stack, vec![AbstractType::Top], "{symbol}: {ty:?}");
            }
            for left in [TAG_INT, TAG_BOOL, TAG_BIGINT] {
                for right in [TAG_INT, TAG_BOOL, TAG_BIGINT] {
                    assert_eq!(infer_binary_result_tag(symbol, Some(left), Some(right)), None);
                }
            }
        }
    }

    #[test]
    fn bigint_literals_are_not_unboxed_as_float() {
        let value = instruction("LOAD_CONST")
            .val(json!({"__pyib_bigint__": "9007199254740993"}));
        assert_eq!(abstract_const_type(&value), AbstractType::Top);
    }

    #[test]
    fn two_int_literals_added_are_checked() {
        let ops = integer_ops_of(vec![
            instruction("LOAD_CONST").val(json!(2)),
            instruction("LOAD_CONST").val(json!(3)),
            instruction("BINARY_OP").repr("+"),
            instruction("RETURN_VALUE"),
        ]);
        assert!(ops.contains(&offset_of(2)));
    }

    #[test]
    fn a_float_operand_is_not_checked() {
        // `2 * 1.5` is float arithmetic in Python, so the double result is
        // already the right answer and a trap would be a false one.
        for constant in [json!(1.5), json!(1.0)] {
            let ops = integer_ops_of(vec![
                instruction("LOAD_CONST").val(json!(2)),
                instruction("LOAD_CONST").val(constant.clone()),
                instruction("BINARY_OP").repr("*"),
                instruction("RETURN_VALUE"),
            ]);
            assert!(
                ops.is_empty(),
                "{constant} is a float literal, so this is float arithmetic"
            );
        }
    }

    #[test]
    fn an_unknown_operand_is_not_checked() {
        // A parameter could hold either, and unprovable means unchecked.
        let unit = function(
            "f",
            vec![
                instruction("LOAD_FAST").val(json!("n")),
                instruction("LOAD_CONST").val(json!(2)),
                instruction("BINARY_OP").repr("*"),
                instruction("RETURN_VALUE"),
            ],
        )
        .with_params(&["n"]);
        assert!(analyze(&unit).integer_ops.is_empty());
    }

    #[test]
    fn only_magnitude_growing_operators_are_checked() {
        // `//` and `%` cannot carry two in-range integers out of range, and `/`
        // is true division, whose result is a float.
        for symbol in ["//", "%", "/"] {
            let ops = integer_ops_of(vec![
                instruction("LOAD_CONST").val(json!(9)),
                instruction("LOAD_CONST").val(json!(2)),
                instruction("BINARY_OP").repr(symbol),
                instruction("RETURN_VALUE"),
            ]);
            assert!(ops.is_empty(), "{symbol} cannot grow a magnitude");
        }
    }

    #[test]
    fn potentially_promoting_accumulator_stays_tagged_through_a_range_loop() {
        // total = 0; for i in range(...): total = total + i
        // Both operands reach the add as integers -- the accumulator through a
        // store and a merge, the loop variable out of `range` -- which is the
        // shape that matters most and the one linear tracking cannot see.
        let unit = function(
            "f",
            vec![
                instruction("LOAD_CONST").val(json!(0)),
                instruction("STORE_FAST").val(json!("total")),
                instruction("LOAD_GLOBAL").val(json!("range")),
                instruction("LOAD_CONST").val(json!(10)),
                instruction("CALL").count(1),
                instruction("GET_ITER"),
                // Targets the instruction *after* the loop, not the back edge.
                instruction("FOR_ITER").val(json!(offset_of(13))),
                instruction("STORE_FAST").val(json!("i")),
                instruction("LOAD_FAST").val(json!("total")),
                instruction("LOAD_FAST").val(json!("i")),
                instruction("BINARY_OP").repr("+"),
                instruction("STORE_FAST").val(json!("total")),
                instruction("JUMP_BACKWARD").val(json!(offset_of(6))),
                instruction("RETURN_CONST").val(JsonValue::Null),
            ],
        );
        // The back edge may carry BigInt, so the converged state is Top.
        // Arithmetic checks its actual runtime tags instead of trusting an
        // offset-specific small-integer fact.
        assert!(analyze(&unit).integer_ops.is_empty());
    }

    #[test]
    fn a_float_reaching_the_accumulator_disarms_the_check() {
        // The same loop, but `total` starts as a float, so `total + i` is float
        // arithmetic on every iteration and must not be checked. The merge is
        // what has to carry this: linearly, `total` looks integral by the time
        // the back edge is taken.
        let unit = function(
            "f",
            vec![
                instruction("LOAD_CONST").val(json!(0.0)),
                instruction("STORE_FAST").val(json!("total")),
                instruction("LOAD_GLOBAL").val(json!("range")),
                instruction("LOAD_CONST").val(json!(10)),
                instruction("CALL").count(1),
                instruction("GET_ITER"),
                // Targets the instruction *after* the loop, not the back edge.
                instruction("FOR_ITER").val(json!(offset_of(13))),
                instruction("STORE_FAST").val(json!("i")),
                instruction("LOAD_FAST").val(json!("total")),
                instruction("LOAD_FAST").val(json!("i")),
                instruction("BINARY_OP").repr("+"),
                instruction("STORE_FAST").val(json!("total")),
                instruction("JUMP_BACKWARD").val(json!(offset_of(6))),
                instruction("RETURN_CONST").val(JsonValue::Null),
            ],
        );
        assert!(analyze(&unit).integer_ops.is_empty());
    }






}

// ---------------------------------------------------------------------------
// Interprocedural parameter types
// ---------------------------------------------------------------------------

/// The type each parameter of each user function is called with, or `Top`.
///
/// A parameter is seeded `Top` on its own, because a function body cannot know
/// what it will be handed -- and `Top` is what forces every operation on it
/// through the runtime dispatch. That is the whole of what makes
/// `benchmark_n_queens` slow: `solve(row, size, cols, ...)` does arithmetic on
/// parameters, so nothing in it is statically typed and every `+` decides its
/// result tag at runtime. Measured on the optimised binary, `solve` emitted
/// *zero* static integer comparisons.
///
/// This is the interprocedural answer: look at the call sites. `solve` is
/// called from `main` with `(0, size, cols, diag_down, diag_up)` and from
/// itself with `(row + 1, ...)`, and every one of those agrees, so `row` is an
/// int and `cols` is a list -- facts the body can be compiled against.
///
/// **Soundness rests on the call graph being complete**, and it is complete for
/// exactly one reason: a function used as a value is now a compile error (see
/// `emit_load`). A function cannot be stored, passed or aliased, so a direct
/// call is the only way to reach one, and the calls below are all of them.
/// `reference_count` re-checks that per function rather than trusting it: if a
/// name is mentioned anywhere the analysis did not record a call for -- a star
/// call, a shape it does not model, a reference in dead code -- the function
/// keeps `Top` and nothing is claimed.
///
/// Deliberately *not* the versioning the literature describes (Chevalier-Boisvert
/// and Feeley, arXiv:1511.02956, which eliminates 94.3% of type tests by
/// cloning a function per argument-type context). This unifies all call sites
/// into one body instead, so it is weaker on a function called with genuinely
/// different types -- and it costs no code growth at all, which the cloning
/// version does. Cloning is the next step if measurement says the unification
/// is losing something; it needs this pass either way.
pub(crate) fn infer_parameter_types(
    units: &[CodeUnit],
    function_names: &HashSet<String>,
    function_return_tags: &HashMap<String, Option<u64>>,
    symbols: &crate::ir::Symbols,
) -> HashMap<String, Vec<AbstractType>> {
    // Which functions may be refined at all. Everything excluded here is a
    // shape whose callers the analysis below cannot enumerate.
    let refinable: HashSet<String> = units
        .iter()
        .filter(|unit| {
            !unit.is_module_body
                // A method is reached by runtime dispatch on the receiver's
                // class, which is not a `CALL` the abstract interpreter models.
                && !unit.name.contains('.')
                // A generator's arguments are written into its frame when it is
                // *built*, not passed at the step call.
                && !unit.is_generator
                // `*args` / `**kwargs` arrive packed by the call site, and a star
                // call is not modelled below either.
                && unit.vararg_name.is_none()
                && unit.kwarg_name.is_none()
        })
        .map(|unit| unit.name.clone())
        .collect();

    // Every mention of a function name anywhere, so a call the analysis did not
    // record can be detected rather than assumed absent.
    let mut references: HashMap<String, usize> = HashMap::new();
    for unit in units {
        for instruction in &unit.instructions {
            if !matches!(
                instruction.opname.as_str(),
                "LOAD_NAME" | "LOAD_GLOBAL" | "LOAD_FAST"
            ) {
                continue;
            }
            let Some(name) = extract_name(instruction) else {
                continue;
            };
            let resolved = symbols.resolve(&unit.module, &name);
            if function_names.contains(&resolved) {
                *references.entry(resolved).or_default() += 1;
            }
        }
    }

    let arity: HashMap<String, usize> = units
        .iter()
        .map(|unit| (unit.name.clone(), unit.arg_count))
        .collect();

    // Optimistic: start from "no call seen" and let the meet lower each
    // parameter toward `Top`. A recursive call is why this has to iterate --
    // `solve(row + 1, ...)` cannot be typed until `row` is, and `row` cannot be
    // typed until that call is seen. Monotone toward `Top`, so it terminates.
    // Seeded `Bottom` -- "no call seen yet" -- rather than absent, which
    // `TypeState::entry` reads as `Top`. Optimism is what makes recursion
    // work: `solve` is called from `main` with real types and from itself with
    // types derived from its own parameters, so the self-call has to contribute
    // nothing until the parameters mean something.
    let mut inferred: HashMap<String, Vec<AbstractType>> = refinable
        .iter()
        .map(|name| {
            (
                name.clone(),
                vec![AbstractType::Bottom; arity.get(name).copied().unwrap_or(0)],
            )
        })
        .collect();
    for _ in 0..16 {
        let mut observed: HashMap<String, Vec<AbstractType>> = HashMap::new();
        let mut counted: HashMap<String, usize> = HashMap::new();

        for unit in units {
            let info = analyze_unit(unit, function_names, function_return_tags, &inferred);
            for (callee, arguments) in info.call_arguments {
                *counted.entry(callee.clone()).or_default() += 1;
                let Some(expected) = arity.get(&callee).copied() else {
                    continue;
                };
                // A call whose shape does not match the declaration -- a
                // default filled in, a keyword argument reordered -- is one
                // whose argument list this cannot read positionally.
                let arguments = if arguments.len() == expected {
                    arguments
                } else {
                    vec![AbstractType::Top; expected]
                };
                match observed.get_mut(&callee) {
                    None => {
                        observed.insert(callee, arguments);
                    }
                    Some(current) => {
                        for (slot, seen) in current.iter_mut().zip(arguments) {
                            *slot = slot.meet(seen);
                        }
                    }
                }
            }
        }

        let mut next: HashMap<String, Vec<AbstractType>> = HashMap::new();
        for name in &refinable {
            let Some(types) = observed.get(name) else {
                continue;
            };
            // Every mention of the name has to be one of the calls just
            // counted. Anything else is a caller this did not see, and one
            // unseen caller is enough to make the whole inference a lie.
            if counted.get(name).copied().unwrap_or(0) != references.get(name).copied().unwrap_or(0)
            {
                continue;
            }
            next.insert(name.clone(), types.clone());
        }

        if next == inferred {
            break;
        }
        inferred = next;
    }

    // A parameter still `Bottom` at the fixpoint belongs to a function nothing
    // reachable calls. Nothing may be compiled against that, so it widens to
    // the `Top` it would have been without this pass.
    for types in inferred.values_mut() {
        for slot in types.iter_mut() {
            if *slot == AbstractType::Bottom {
                *slot = AbstractType::Top;
            }
        }
    }
    inferred
}
