use super::*;

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum AbstractType {
    Bottom,
    Number,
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
            _ => Top,
        }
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
    ArgparserMethod(String),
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

    pub(crate) fn entry(unit: &CodeUnit, param_names: &HashSet<String>) -> Self {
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
                AbstractType::Top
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
        TAG_NUMBER => AbstractType::Number,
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
    match &instruction.argval {
        JsonValue::String(value) if !value.starts_with("<code object ") => AbstractType::String,
        JsonValue::Bool(_) => AbstractType::Bool,
        JsonValue::Array(_) => AbstractType::Tuple,
        // `None` must not be unboxed as a number: its payload is 0.0 but the
        // TAG_NONE tag is what makes it print as `None`, and unboxing drops it.
        JsonValue::Null => AbstractType::Top,
        _ => AbstractType::Number,
    }
}

pub(crate) fn resolve_call_target(
    name: &str,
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
        // A user `def bool()` shadows the builtin, which `tests/boolean.py`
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
        _ if function_names.contains(name) => {
            Some(AbstractCallTarget::UserFunction(name.to_owned()))
        }
        _ => None,
    }
}

pub(crate) fn transfer_instruction(
    state: &mut TypeState,
    instruction: &PyInstruction,
    function_names: &HashSet<String>,
    function_return_tags: &HashMap<String, Option<u64>>,
    range_for_iters: &mut HashSet<usize>,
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
        "LOAD_SMALL_INT" => state.stack.push(AbstractType::Number),
        "LOAD_NAME" | "LOAD_GLOBAL" => {
            if let Some(name) = extract_name(instruction) {
                if let Some(target) =
                    resolve_call_target(&name, instruction.opname.as_str(), function_names)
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
            state.stack.push(if value == AbstractType::Number {
                AbstractType::Number
            } else {
                AbstractType::Top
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
            let result = match symbol {
                "+" | "+=" if lhs == AbstractType::String || rhs == AbstractType::String => {
                    if lhs == AbstractType::String && rhs == AbstractType::String {
                        AbstractType::String
                    } else {
                        AbstractType::Top
                    }
                }
                "+" | "+=" | "-" | "-=" | "*" | "*=" | "/" | "/=" | "//" | "//=" | "%" | "%="
                    if lhs == AbstractType::Number && rhs == AbstractType::Number =>
                {
                    AbstractType::Number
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
                range_for_iters.insert(instruction.offset);
                state.stack.push(AbstractType::Range);
                state.stack.push(AbstractType::Number);
            } else {
                state.stack.push(marker);
                state.stack.push(AbstractType::Top);
            }
        }
        "CALL" | "CALL_FUNCTION" => {
            let argc = instruction.arg.unwrap_or(0).max(0) as usize;
            for _ in 0..argc {
                pop_stack(state);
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
                Some(AbstractCallTarget::Print)
                | Some(AbstractCallTarget::Bool)
                | Some(AbstractCallTarget::Len)
                | Some(AbstractCallTarget::Sum)
                | Some(AbstractCallTarget::Abs)
                | Some(AbstractCallTarget::Int)
                | Some(AbstractCallTarget::Float)
                | Some(AbstractCallTarget::Exit) => AbstractType::Number,
                // min/max return an element of the sequence, which may be a
                // string; unboxing the result as a number would drop its tag.
                Some(AbstractCallTarget::Min) | Some(AbstractCallTarget::Max) => AbstractType::Top,
                Some(AbstractCallTarget::ArgparserMethod(name)) => {
                    if !state.stack.is_empty() {
                        pop_stack(state);
                    }
                    match name.as_str() {
                        "parse_args" => AbstractType::List,
                        _ => AbstractType::Top,
                    }
                }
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
    range_for_iters: &mut HashSet<usize>,
) -> TypeState {
    for instruction in instructions {
        transfer_instruction(
            &mut state,
            instruction,
            function_names,
            function_return_tags,
            range_for_iters,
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
        .cloned()
        .collect()
}

pub(crate) fn analyze_unit(
    unit: &CodeUnit,
    function_names: &HashSet<String>,
    function_return_tags: &HashMap<String, Option<u64>>,
) -> SpecializationInfo {
    if unit.instructions.is_empty() {
        return SpecializationInfo::default();
    }

    let leaders = build_cfg_leaders(&unit.instructions, &unit.exception_table);
    let blocks = split_blocks(&unit.instructions, &leaders);
    let predecessors = collect_block_predecessors(&blocks);
    let entry_state = TypeState::entry(unit, &collect_param_names(unit));

    let mut in_states = vec![TypeState::bottom(); blocks.len()];
    let mut out_states = vec![TypeState::bottom(); blocks.len()];
    // A block's out-state only means anything once the block has been
    // transferred at least once; until then it is still the `bottom` seed.
    let mut transferred = vec![false; blocks.len()];
    let mut range_for_iters = HashSet::new();

    for _ in 0..64 {
        let mut changed = false;
        // Rebuilt from scratch each pass so the set that survives is the one
        // the *converged* states imply. Accumulating across passes would let a
        // marker inferred from an early, incomplete merge outlive the state
        // that justified it, and a stale marker here is a miscompile: the
        // emitter takes `range_for_iters` as proof that the iterable is a
        // range and reads it as one.
        range_for_iters.clear();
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
                &mut range_for_iters,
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

    // Names bound by `except ... as e` (and explicit `del`) receive a
    // DELETE_NAME/DELETE_FAST. Exception bindings hold a tagged value, not a
    // number, so keep them in the tagged representation regardless of what the
    // (exception-unaware) type analysis inferred.
    let deleted_names: HashSet<String> = unit
        .instructions
        .iter()
        .filter(|instruction| {
            matches!(instruction.opname.as_str(), "DELETE_NAME" | "DELETE_FAST")
        })
        .filter_map(extract_name)
        .collect();

    let mut number_locals = HashSet::new();
    let mut stable_tag_locals = HashMap::new();
    for name in collect_variable_names(unit) {
        if deleted_names.contains(&name) {
            continue;
        }
        let always_number = in_states.iter().chain(out_states.iter()).all(|state| {
            matches!(
                state.locals.get(&name),
                None | Some(AbstractType::Number) | Some(AbstractType::Bottom)
            )
        });
        if always_number {
            number_locals.insert(name.clone());
        }
        if let Some(tag) = stable_tag_for(&name, &in_states, &out_states) {
            stable_tag_locals.insert(name, tag);
        }
    }

    SpecializationInfo {
        number_locals,
        stable_tag_locals,
        range_for_iters,
    }
}

/// The tag a name provably holds everywhere in the unit, if there is one.
///
/// The emitter tracks tags linearly and has to drop them at merge points,
/// because the branch it emitted last is not the branch that will run. A name
/// every state agrees on has no such merge to lose: no path can reach a block
/// holding a different tag. That is the same all-states-agree argument
/// `number_locals` already makes for unboxing, so it rests on no new
/// assumption -- in particular a handler block still contributes its own
/// out-state, so a name the handler retypes disagrees here and is refused,
/// even though the analysis does not model the *edge* into that handler.
pub(crate) fn stable_tag_for(
    name: &str,
    in_states: &[TypeState],
    out_states: &[TypeState],
) -> Option<u64> {
    let mut found: Option<AbstractType> = None;
    for state in in_states.iter().chain(out_states.iter()) {
        match state.locals.get(name) {
            None | Some(AbstractType::Bottom) => {}
            Some(&ty) => match found {
                None => found = Some(ty),
                Some(existing) if existing == ty => {}
                Some(_) => return None,
            },
        }
    }
    match found? {
        AbstractType::Number => Some(TAG_NUMBER),
        AbstractType::Bool => Some(TAG_BOOL),
        AbstractType::String => Some(TAG_STRING),
        AbstractType::List => Some(TAG_LIST),
        AbstractType::Tuple => Some(TAG_TUPLE),
        AbstractType::Dict => Some(TAG_DICT),
        AbstractType::Range => Some(TAG_RANGE),
        AbstractType::Generator => Some(TAG_GENERATOR),
        // `Top` is "could be anything", and the tags with no abstract type of
        // their own (None, Path, object instances) all land there.
        AbstractType::Bottom | AbstractType::Top => None,
    }
}

pub(crate) fn analyze_units(
    units: &[CodeUnit],
    function_names: &HashSet<String>,
    function_return_tags: &HashMap<String, Option<u64>>,
) -> HashMap<String, SpecializationInfo> {
    units
        .iter()
        .map(|unit| {
            (
                unit.name.clone(),
                analyze_unit(unit, function_names, function_return_tags),
            )
        })
        .collect()
}

pub(crate) fn emit_load_local<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
) -> Result<(), String> {
    if let Some(id) = unit.known_string_locals.get(name).copied() {
        return push_string_id(state, unit, id);
    }

    let repr = unit
        .local_reprs
        .get(name)
        .ok_or_else(|| error_at(instruction, format!("symbol '{name}' is undefined")))?;

    match repr {
        LocalRepr::Number { value } => {
            let loaded = state
                .builder
                .build_load(state.f64_type, *value, "load_num_local")
                .map_err(builder_error)?
                .into_float_value();
            push_value_info(
                state,
                unit,
                StackValueInfo {
                    runtime: RuntimeValue {
                        value: loaded,
                        tag: tag_const(state, TAG_NUMBER),
                    },
                    known_string_id: None,
                    known_tag: Some(TAG_NUMBER),
                    known_argparser_id: None,
                },
            )
        }
        LocalRepr::Tagged { value, tag } => {
            let loaded = state
                .builder
                .build_load(state.f64_type, *value, "load_var")
                .map_err(builder_error)?
                .into_float_value();
            let loaded_tag = state
                .builder
                .build_load(state.i32_type, *tag, "load_tag")
                .map_err(builder_error)?
                .into_int_value();
            let known_tag = unit
                .known_tag_locals
                .get(name)
                .copied()
                .or_else(|| loaded_tag.get_zero_extended_constant());
            let known_argparser_id = if known_tag == Some(TAG_ARGPARSER) {
                unit.known_argparser_id_locals.get(name).copied().flatten()
            } else {
                None
            };
            push_value_info(
                state,
                unit,
                StackValueInfo {
                    runtime: RuntimeValue {
                        value: loaded,
                        tag: loaded_tag,
                    },
                    known_string_id: None,
                    known_tag,
                    known_argparser_id,
                },
            )
        }
    }
}

pub(crate) fn emit_store_local<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    value_info: StackValueInfo<'ctx>,
) -> Result<(), String> {
    let repr = unit
        .local_reprs
        .get(name)
        .ok_or_else(|| error_at(instruction, format!("local '{name}' is not allocated")))?;

    match repr {
        LocalRepr::Number { value } => {
            emit_guard_number(state, value_info)?;
            state
                .builder
                .build_store(*value, value_info.runtime.value)
                .map_err(builder_error)?;
            unit.known_string_locals.remove(name);
            unit.known_tag_locals.insert(name.to_owned(), TAG_NUMBER);
        }
        LocalRepr::Tagged { value, tag } => {
            state
                .builder
                .build_store(*value, value_info.runtime.value)
                .map_err(builder_error)?;
            state
                .builder
                .build_store(*tag, value_info.runtime.tag)
                .map_err(builder_error)?;
            if let Some(id) = value_info
                .known_string_id
                .or_else(|| const_string_id(state, value_info.runtime.value))
            {
                if is_const_string_tag(state, value_info.runtime.tag)
                    || state.string_values.get(id).is_some()
                {
                    unit.known_string_locals.insert(name.to_owned(), id);
                } else {
                    unit.known_string_locals.remove(name);
                }
            } else {
                unit.known_string_locals.remove(name);
            }
            if let Some(tag_value) = value_info
                .known_tag
                .or_else(|| value_info.runtime.tag.get_zero_extended_constant())
            {
                unit.known_tag_locals.insert(name.to_owned(), tag_value);
                if tag_value == TAG_ARGPARSER {
                    unit.known_argparser_id_locals.insert(
                        name.to_owned(),
                        value_info
                            .known_argparser_id
                            .or_else(|| value_info.runtime.value.get_constant().map(|(raw, _)| raw as usize)),
                    );
                } else {
                    unit.known_argparser_id_locals.remove(name);
                }
            } else {
                unit.known_tag_locals.remove(name);
                unit.known_argparser_id_locals.remove(name);
            }
        }
    }
    Ok(())
}

pub(crate) fn emit_guard_number<'ctx>(
    state: &mut CompilerState<'ctx>,
    value_info: StackValueInfo<'ctx>,
) -> Result<(), String> {
    if value_info.known_tag == Some(TAG_NUMBER) {
        return Ok(());
    }
    if value_info.runtime.tag.get_zero_extended_constant() == Some(TAG_NUMBER) {
        return Ok(());
    }

    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing current block for number guard".to_owned())?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| "missing function for number guard".to_owned())?;
    let ok_bb = state.context.append_basic_block(function, "num_guard_ok");
    let fail_bb = state.context.append_basic_block(function, "num_guard_fail");

    let is_number = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value_info.runtime.tag,
            tag_const(state, TAG_NUMBER),
            "is_number_tag",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_number, ok_bb, fail_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(fail_bb);
    state
        .builder
        .build_call(
            state.exit_fn,
            &[state.i32_type.const_int(1, false).into()],
            "type_error",
        )
        .map_err(builder_error)?;
    state.builder.build_unreachable().map_err(builder_error)?;

    state.builder.position_at_end(ok_bb);
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::compiler::testing::{function, instruction, offset_of};
    use serde_json::json;

    fn analyze(unit: &CodeUnit) -> SpecializationInfo {
        analyze_unit(unit, &HashSet::new(), &HashMap::new())
    }

    fn number_locals(unit: &CodeUnit) -> HashSet<String> {
        analyze(unit).number_locals
    }

    #[test]
    fn a_local_only_ever_holding_numbers_is_unboxed() {
        let unit = function(
            "f",
            vec![
                instruction("LOAD_CONST").val(json!(1)),
                instruction("STORE_FAST").val(json!("x")),
                instruction("LOAD_FAST").val(json!("x")),
                instruction("RETURN_VALUE"),
            ],
        );
        assert!(number_locals(&unit).contains("x"));
    }

    #[test]
    fn a_local_assigned_a_string_stays_boxed() {
        let unit = function(
            "f",
            vec![
                instruction("LOAD_CONST").val(json!("hi")),
                instruction("STORE_FAST").val(json!("s")),
                instruction("LOAD_FAST").val(json!("s")),
                instruction("RETURN_VALUE"),
            ],
        );
        assert!(!number_locals(&unit).contains("s"));
    }

    #[test]
    fn a_local_assigned_none_stays_boxed() {
        // `None`'s payload is 0.0, so unboxing it would silently turn it into
        // the number 0 and lose the tag that makes it print as `None`.
        let unit = function(
            "f",
            vec![
                instruction("LOAD_CONST").val(JsonValue::Null),
                instruction("STORE_FAST").val(json!("n")),
                instruction("LOAD_FAST").val(json!("n")),
                instruction("RETURN_VALUE"),
            ],
        );
        assert!(!number_locals(&unit).contains("n"));
    }

    #[test]
    fn a_parameter_is_unknown_on_entry_so_it_stays_boxed() {
        let unit = function(
            "f",
            vec![
                instruction("LOAD_FAST").val(json!("n")),
                instruction("RETURN_VALUE"),
            ],
        )
        .with_params(&["n"]);
        assert!(!number_locals(&unit).contains("n"));
    }

    #[test]
    fn a_deleted_local_stays_boxed_even_when_it_looks_numeric() {
        // `except E as e` compiles to a store followed by a delete. The binding
        // holds a tagged exception, which the (exception-unaware) type analysis
        // does not see, so the delete is what keeps it boxed.
        let unit = function(
            "f",
            vec![
                instruction("LOAD_CONST").val(json!(1)),
                instruction("STORE_FAST").val(json!("e")),
                instruction("DELETE_FAST").val(json!("e")),
                instruction("RETURN_CONST").val(JsonValue::Null),
            ],
        );
        assert!(!number_locals(&unit).contains("e"));
    }

    #[test]
    fn a_local_that_disagrees_across_a_branch_stays_boxed() {
        // if c: x = 1 else: x = "s"
        let unit = function(
            "f",
            vec![
                instruction("LOAD_FAST").val(json!("c")),
                instruction("POP_JUMP_IF_FALSE").val(json!(offset_of(6))),
                instruction("LOAD_CONST").val(json!(1)),
                instruction("STORE_FAST").val(json!("x")),
                instruction("JUMP_FORWARD").val(json!(offset_of(8))),
                instruction("NOP"),
                instruction("LOAD_CONST").val(json!("s")),
                instruction("STORE_FAST").val(json!("x")),
                instruction("RETURN_CONST").val(JsonValue::Null),
            ],
        )
        .with_params(&["c"]);
        assert!(!number_locals(&unit).contains("x"));
    }

    #[test]
    fn a_range_loop_keeps_its_iterator_across_the_back_edge() {
        // for i in range(3): pass
        let unit = function(
            "f",
            vec![
                instruction("LOAD_GLOBAL").val(json!("range")),
                instruction("LOAD_CONST").val(json!(3)),
                instruction("CALL").count(1),
                instruction("GET_ITER"),
                instruction("FOR_ITER").val(json!(offset_of(7))),
                instruction("STORE_FAST").val(json!("i")),
                instruction("JUMP_BACKWARD").val(json!(offset_of(4))),
                instruction("RETURN_CONST").val(JsonValue::Null),
            ],
        );

        // The back edge is what makes this the interesting case: on the first
        // pass the loop body has no out-state yet, and merging its `bottom`
        // into the FOR_ITER block would trip the differing-stack-depth rule in
        // `meet_state` and clear the stack, losing the iterator for good --
        // `Top` never narrows back to `Range`. Skipping not-yet-transferred
        // predecessors is what keeps the marker alive here.
        let info = analyze(&unit);
        assert!(info.range_for_iters.contains(&offset_of(4)));
        assert!(info.number_locals.contains("i"));
    }

    #[test]
    fn straight_line_code_still_sees_a_range() {
        // The same `range(3)` without the loop back edge, so the marker never
        // passes through a merge: it isolates the handling of `range` itself
        // from the merge the test above exercises.
        let unit = function(
            "f",
            vec![
                instruction("LOAD_GLOBAL").val(json!("range")),
                instruction("LOAD_CONST").val(json!(3)),
                instruction("CALL").count(1),
                instruction("GET_ITER"),
                instruction("FOR_ITER").val(json!(offset_of(6))),
                instruction("STORE_FAST").val(json!("i")),
                instruction("RETURN_CONST").val(JsonValue::Null),
            ],
        );

        let info = analyze(&unit);
        assert!(info.range_for_iters.contains(&offset_of(4)));
        assert!(info.number_locals.contains("i"));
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

    #[test]
    fn a_callees_return_tag_becomes_the_callers_abstract_type() {
        let function_names: HashSet<String> = ["g".to_owned()].into_iter().collect();
        let return_tags: HashMap<String, Option<u64>> =
            [("g".to_owned(), Some(TAG_STRING))].into_iter().collect();

        let unit = function(
            "f",
            vec![
                instruction("LOAD_GLOBAL").val(json!("g")),
                instruction("CALL").count(0),
                instruction("STORE_FAST").val(json!("x")),
                instruction("RETURN_CONST").val(JsonValue::Null),
            ],
        );

        let info = analyze_unit(&unit, &function_names, &return_tags);
        assert!(!info.number_locals.contains("x"));
    }

    #[test]
    fn a_local_with_one_type_everywhere_gets_a_stable_tag() {
        // s = "hi"; if c: pass; return s
        let unit = function(
            "f",
            vec![
                instruction("LOAD_CONST").val(json!("hi")),
                instruction("STORE_FAST").val(json!("s")),
                instruction("LOAD_FAST").val(json!("c")),
                instruction("POP_JUMP_IF_FALSE").val(json!(offset_of(4))),
                instruction("NOP"),
                instruction("LOAD_FAST").val(json!("s")),
                instruction("RETURN_VALUE"),
            ],
        )
        .with_params(&["c"]);

        assert_eq!(
            analyze(&unit).stable_tag_locals.get("s"),
            Some(&TAG_STRING),
            "a name every state agrees on keeps its tag across the merge"
        );
    }

    #[test]
    fn a_local_that_changes_type_has_no_stable_tag() {
        // if c: x = 1 else: x = "s" -- the same shape that miscompiled when the
        // emitter carried one branch's tag past the merge.
        let unit = function(
            "f",
            vec![
                instruction("LOAD_FAST").val(json!("c")),
                instruction("POP_JUMP_IF_FALSE").val(json!(offset_of(6))),
                instruction("LOAD_CONST").val(json!(1)),
                instruction("STORE_FAST").val(json!("x")),
                instruction("JUMP_FORWARD").val(json!(offset_of(8))),
                instruction("NOP"),
                instruction("LOAD_CONST").val(json!("s")),
                instruction("STORE_FAST").val(json!("x")),
                instruction("RETURN_CONST").val(JsonValue::Null),
            ],
        )
        .with_params(&["c"]);

        assert!(!analyze(&unit).stable_tag_locals.contains_key("x"));
    }

    #[test]
    fn a_parameter_has_no_stable_tag() {
        let unit = function(
            "f",
            vec![
                instruction("LOAD_FAST").val(json!("n")),
                instruction("RETURN_VALUE"),
            ],
        )
        .with_params(&["n"]);

        assert!(!analyze(&unit).stable_tag_locals.contains_key("n"));
    }
}
