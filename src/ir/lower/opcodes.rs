use super::*;

/// Instructions with no effect on the model. `RESUME` and `PRECALL` are
/// bookkeeping, the rest are padding.
pub(super) fn is_ignorable(opname: &str) -> bool {
    matches!(
        opname,
        "CACHE" | "EXTENDED_ARG" | "NOP" | "RESUME" | "PRECALL"
    )
}

pub(super) fn is_conditional_jump(opname: &str) -> bool {
    matches!(
        opname,
        "POP_JUMP_IF_FALSE"
            | "POP_JUMP_FORWARD_IF_FALSE"
            | "POP_JUMP_BACKWARD_IF_FALSE"
            | "POP_JUMP_IF_TRUE"
            | "POP_JUMP_FORWARD_IF_TRUE"
            | "POP_JUMP_BACKWARD_IF_TRUE"
            // `x is None` folded into the branch. CPython emits these instead
            // of `IS_OP` + `POP_JUMP_IF_*` whenever the operand is the literal
            // `None`, so a program that never writes `is` still reaches them --
            // `if x is None` is the ordinary spelling.
            | "POP_JUMP_IF_NONE"
            | "POP_JUMP_IF_NOT_NONE"
    )
}

/// Whether this conditional jump tests against `None` rather than truthiness.
pub(super) fn tests_none(opname: &str) -> bool {
    matches!(opname, "POP_JUMP_IF_NONE" | "POP_JUMP_IF_NOT_NONE")
}

pub(super) fn is_unconditional_jump(opname: &str) -> bool {
    matches!(
        opname,
        "JUMP_FORWARD" | "JUMP_BACKWARD" | "JUMP_ABSOLUTE" | "JUMP_BACKWARD_NO_INTERRUPT"
    )
}

/// `FOR_ITER` ends its block: it steps the iterator and picks between the body
/// and the exit, so it is a terminator with two successors like a branch.
///
/// `SEND` is the same terminator with a deeper stack -- see `is_delegation` --
/// so it belongs here too: everything that reads this is asking "does this
/// opcode end a block with two successors", and the answer is the same.
pub(super) fn is_iteration_step(opname: &str) -> bool {
    matches!(
        opname,
        "FOR_ITER" | "FOR_ITER_LIST" | "FOR_ITER_RANGE" | "SEND"
    )
}

/// `yield from`, which 3.12 lowers to a two-instruction loop: `SEND` steps the
/// sub-iterator and either falls through to a `YIELD_VALUE` that re-yields the
/// item, or jumps to `END_SEND` carrying the sub-iterator's *result*.
///
/// So both of its edges are one deeper than a `for` loop's: the exhausted side
/// leaves a value behind where a `for` leaves nothing.
pub(super) fn is_delegation(opname: &str) -> bool {
    opname == "SEND"
}

pub(super) fn is_return(opname: &str) -> bool {
    matches!(opname, "RETURN_VALUE" | "RETURN_CONST")
}

/// The opcodes that always transfer to a handler. Terminators like the returns:
/// control never falls out of them, so whatever follows starts a block.
pub(super) fn is_raise(opname: &str) -> bool {
    matches!(opname, "RAISE_VARARGS" | "RERAISE")
}

/// Suspending a generator. A terminator because the function *returns* here:
/// what follows is where the next step resumes, which is a block of its own --
/// exactly the resume points the emitter's entry switch dispatches on.
pub(super) fn is_suspend(opname: &str) -> bool {
    opname == "YIELD_VALUE"
}

/// Forwarding throw() into a delegated generator still requires injection.
pub(super) fn trap_reason(instruction: &PyInstruction) -> Option<&'static str> {
    match instruction.opname.as_str() {
        "CLEANUP_THROW" => Some("pyib: generator.throw() is not supported"),
        _ => None,
    }
}

pub(super) fn jump_target(instruction: &PyInstruction) -> Option<usize> {
    if let Some(target) = instruction.argval.as_u64() {
        return usize::try_from(target).ok();
    }
    instruction
        .argrepr
        .split_whitespace()
        .last()
        .and_then(|value| value.parse::<usize>().ok())
}

pub(super) fn name_of(instruction: &PyInstruction) -> Option<String> {
    instruction.argval.as_str().map(str::to_owned)
}


/// Blocks in reverse postorder from the entry.
///
/// The order is what makes single-pass lowering work: every block except a loop
/// header is reached after a predecessor has fixed its parameter list, and a
/// loop header is reached by its forward edge before its back edge. Iterative
/// rather than recursive, because a long `elif` chain is a deep CFG and this
/// runs on untrusted input.
pub(super) fn reverse_postorder(successors: &[Vec<BlockId>]) -> Vec<BlockId> {
    let mut visited = vec![false; successors.len()];
    let mut postorder = Vec::new();
    if successors.is_empty() {
        return postorder;
    }
    visited[0] = true;
    let mut stack = vec![(BlockId(0), 0usize)];
    while let Some((block, next_index)) = stack.pop() {
        let index = block.0 as usize;
        if next_index < successors[index].len() {
            stack.push((block, next_index + 1));
            let successor = successors[index][next_index];
            if !visited[successor.0 as usize] {
                visited[successor.0 as usize] = true;
                stack.push((successor, 0));
            }
        } else {
            postorder.push(block);
        }
    }
    postorder.reverse();
    postorder
}


/// Move every jump target forward onto an instruction that survived the filter
/// above.
///
/// The filter drops `NOP`, and `pruning.rs` rewrites a provably-dead branch to
/// `NOP` *in place* precisely so that offsets keep meaning what they meant --
/// the emitter walks the padded stream and falls through them. This lowerer does
/// not keep them, so a jump landing on one resolved to no block at all and the
/// whole unit was refused with "jump target is not a block leader". Falling
/// through a run of `NOP`s is what the emitter does, so the settled target is
/// the first surviving instruction at or after the original.
///
/// A target past the last surviving instruction is left alone, and lowering
/// refuses it: there is no fallthrough to name.
pub(super) fn settle_jump_targets(instructions: &mut [PyInstruction]) {
    let surviving: BTreeSet<usize> = instructions
        .iter()
        .map(|instruction| instruction.offset)
        .collect();
    for instruction in instructions.iter_mut() {
        let opname = instruction.opname.as_str();
        if !is_conditional_jump(opname) && !is_unconditional_jump(opname) && !is_iteration_step(opname)
        {
            continue;
        }
        let Some(target) = jump_target(instruction) else {
            continue;
        };
        if let Some(&settled) = surviving.range(target..).next() {
            instruction.argval = JsonValue::from(settled as u64);
        }
    }
}

/// Block leaders: the entry, every jump target, whatever follows a terminator,
/// every handler target, and every offset where the covering exception entry
/// changes.
pub(crate) fn leaders(
    instructions: &[PyInstruction],
    exception_table: &[ExceptionEntry],
) -> BTreeSet<usize> {
    let mut out = BTreeSet::new();
    if let Some(first) = instructions.first() {
        out.insert(first.offset);
    }
    for (index, instruction) in instructions.iter().enumerate() {
        let opname = instruction.opname.as_str();
        let terminates = is_conditional_jump(opname)
            || is_unconditional_jump(opname)
            || is_iteration_step(opname)
            || is_return(opname)
            || is_raise(opname)
            || is_suspend(opname);
        if is_conditional_jump(opname) || is_unconditional_jump(opname) || is_iteration_step(opname)
        {
            if let Some(target) = jump_target(instruction) {
                out.insert(target);
            }
        }
        if terminates {
            if let Some(next) = instructions.get(index + 1) {
                out.insert(next.offset);
            }
        }
        // Where the covering entry changes, a block ends -- because the handler
        // a raise transfers to hangs off the *block*, so a block whose halves
        // are covered by different entries would have two of them.
        //
        // This is the whole of what "the ranges have to align with block
        // boundaries" turns out to require: not that a range *be* a block, only
        // that no block straddle a change. Measured over the tables in `tests/`
        // it splits 404 runs into 635 (DESIGN.md, *Exceptions in the IR*).
        if index > 0 {
            let previous = covering_entry(exception_table, instructions[index - 1].offset);
            if covering_entry(exception_table, instruction.offset) != previous {
                out.insert(instruction.offset);
            }
        }
    }
    // A handler is entered from the table rather than from a jump, so nothing
    // above would make it a leader -- and measured over `tests/`, no handler
    // target is *also* a jump target, so this is the only thing that does.
    for entry in exception_table {
        out.insert(entry.target);
    }
    out
}

/// The innermost exception-table entry covering `offset`: the handler a raise
/// there transfers to, and the one whose `depth` says what that handler
/// inherits.
///
/// Innermost by range width, which is how CPython orders nested `try`s: an
/// inner handler's range is contained in the outer one's, so the shorter range
/// is the nearer handler.
///
/// The emitter's `covering_entry` delegates here. Which entry covers an offset
/// is a fact about the bytecode rather than about either back end, and the two
/// paths answering it differently would put a raise in the wrong handler --
/// a difference no differential test could see, because both paths would run
/// *some* handler.
pub fn covering_entry(table: &[ExceptionEntry], offset: usize) -> Option<&ExceptionEntry> {
    table
        .iter()
        .filter(|entry| offset >= entry.start && offset < entry.end)
        .min_by_key(|entry| entry.end - entry.start)
}

/// Opcodes `lower_inst` and the terminator handling between them accept.
///
/// Kept beside them rather than derived from them, which is a real duplication:
/// `blockers` below is only a planning aid, and the check that it has not
/// drifted is empirical -- a unit with no blockers must lower, which the
/// `PYIB_EMIT_IR` report flags when it does not.
pub(super) fn is_supported_opcode(opname: &str) -> bool {
    if is_ignorable(opname)
        || is_conditional_jump(opname)
        || is_unconditional_jump(opname)
        || is_return(opname)
    {
        return true;
    }
    matches!(
        opname,
        "LOAD_CONST"
            | "LOAD_SMALL_INT"
            | "PUSH_NULL"
            | "LOAD_FAST"
            | "LOAD_NAME"
            | "LOAD_GLOBAL"
            | "STORE_FAST"
            | "STORE_NAME"
            | "STORE_GLOBAL"
            | "BINARY_OP"
            | "BINARY_ADD"
            | "BINARY_SUBTRACT"
            | "BINARY_MULTIPLY"
            | "BINARY_FLOOR_DIVIDE"
            | "BINARY_MODULO"
            | "COMPARE_OP"
            | "UNARY_NEGATIVE"
            | "UNARY_NOT"
            | "POP_TOP"
            | "DELETE_NAME"
            | "DELETE_GLOBAL"
            | "DELETE_FAST"
            | "YIELD_VALUE"
            | "CLEANUP_THROW"
            | "CALL_INTRINSIC_1"
            | "RETURN_GENERATOR"
            | "BEFORE_WITH"
            | "BEFORE_ASYNC_WITH"
            | "WITH_EXCEPT_START"
            | "WITH_EXCEPT_EXIT"
            | "PUSH_EXC_INFO"
            | "POP_EXCEPT"
            | "CHECK_EXC_MATCH"
            | "LOAD_ASSERTION_ERROR"
            | "LOAD_FAST_AND_CLEAR"
            | "LIST_APPEND"
            | "RAISE_VARARGS"
            | "RERAISE"
            | "KW_NAMES"
            | "COPY"
            | "SWAP"
            | "UNPACK_SEQUENCE"
            | "UNPACK_EX"
            | "CALL"
            | "CALL_FUNCTION"
            | "CALL_METHOD"
            | "MAKE_FUNCTION"
            | "SOURCE_MAKE_GENERATOR"
            | "LOAD_ATTR"
            | "LOAD_METHOD"
            | "STORE_ATTR"
            | "DELETE_ATTR"
            | "GET_ITER"
            | "GET_YIELD_FROM_ITER"
            | "GET_AWAITABLE"
            | "GET_AITER"
            | "GET_ANEXT"
            | "END_ASYNC_FOR"
            | "END_FOR"
            | "FOR_ITER"
            | "SEND"
            | "END_SEND"
            | "BUILD_LIST"
            | "BUILD_TUPLE"
            | "BUILD_MAP"
            | "BUILD_SET"
            | "MAP_ADD"
            | "SET_ADD"
            | "SET_UPDATE"
            | "LIST_EXTEND"
            | "BINARY_SUBSCR"
            | "BUILD_SLICE"
            | "CALL_FUNCTION_EX"
            | "DICT_MERGE"
            | "DICT_UPDATE"
            | "STORE_SUBSCR"
            | "DELETE_SUBSCR"
            | "BUILD_CONST_KEY_MAP"
            | "LOAD_BUILD_CLASS"
            | "IS_OP"
            | "CONTAINS_OP"
            | "FORMAT_VALUE"
            | "BUILD_STRING"
            | "IMPORT_NAME"
            | "IMPORT_FROM"
            | "BINARY_SLICE"
            | "STORE_SLICE"
            | "MAKE_CELL"
            | "COPY_FREE_VARS"
            | "LOAD_DEREF"
            | "STORE_DEREF"
            | "LOAD_CLOSURE"
            | "LOAD_SUPER_ATTR"
    )
}


pub(super) fn const_from(instruction: &PyInstruction) -> Option<Const> {
    match &instruction.argval {
        JsonValue::Null => Some(Const::None),
        JsonValue::Bool(flag) => Some(Const::Bool(*flag)),
        JsonValue::Number(number) => {
            if number.is_f64() {
                number.as_f64().map(Const::Float)
            } else {
                let decimal = number.to_string();
                Some(match crate::numeric::small_integer(&decimal) {
                    Some(value) => Const::Int(value),
                    None => Const::BigInt(decimal),
                })
            }
        }
        // Just the function's name, not the whole repr. `dis` renders a code
        // object as `<code object f at 0x7f..., file "...", line 1>`, and the
        // address changes between runs -- keeping it would make the printed IR
        // differ every time, which is exactly what a golden file cannot have.
        JsonValue::String(text) if text.starts_with("<code object ") => {
            let rest = &text["<code object ".len()..];
            let name = rest.split(" at ").next().unwrap_or(rest);
            Some(Const::CodeObject(name.to_owned()))
        }
        JsonValue::String(text) => Some(Const::Str(text.clone())),
        // A complex constant, tagged by the bridge -- see `normalize` there.
        // Its `repr` would otherwise arrive as an ordinary string and `0j`
        // would load as the text `"0j"`.
        JsonValue::Object(_) if crate::numeric::bigint_decimal(&instruction.argval).is_some() => {
            crate::numeric::bigint_decimal(&instruction.argval).map(|decimal| Const::BigInt(decimal.to_owned()))
        }
        // `...`, tagged by the bridge. It loads as the text CPython prints for
        // it; the lowering also remembers which values it is, for indexing.
        JsonValue::Object(map) if map.len() == 1 && map.contains_key("__pyib_ellipsis__") => {
            Some(Const::Str("Ellipsis".to_owned()))
        }
        JsonValue::Object(map) if map.len() == 1 => match map.get("__pyib_complex__") {
            Some(JsonValue::Array(parts)) if parts.len() == 2 => {
                let (re, im) = match (parts[0].as_f64(), parts[1].as_f64()) {
                    (Some(re), Some(im)) => (re, im),
                    _ => return None,
                };
                Some(Const::Complex(re, im))
            }
            _ => None,
        },
        JsonValue::Object(_) => None,
        // Nests: a tuple constant may hold tuples.
        JsonValue::Array(items) => items
            .iter()
            .map(|item| {
                const_from(&PyInstruction {
                    opname: "LOAD_CONST".to_owned(),
                    arg: None,
                    argval: item.clone(),
                    argrepr: String::new(),
                    offset: 0,
                })
            })
            .collect::<Option<Vec<_>>>()
            .map(Const::Tuple),
    }
}

fn emit_bytes_const(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: BlockId,
    octets: &[JsonValue],
) -> Result<ValueId, LowerError> {
    let mut items = Vec::with_capacity(octets.len());
    for octet in octets {
        let Some(octet) = octet.as_i64() else {
            return Err(lowering.refuse(Some(instruction), "malformed bytes constant"));
        };
        let item = lowering.func.new_value();
        lowering
            .func
            .block_mut(block)
            .insts
            .push(Inst::Const { dst: item, value: Const::Int(octet) });
        items.push(item);
    }
    let list = lowering.func.new_value();
    lowering
        .func
        .block_mut(block)
        .insts
        .push(Inst::BuildSeq { dst: list, items, tuple: false });
    let dst = lowering.func.new_value();
    lowering.func.block_mut(block).insts.push(Inst::CallBuiltin {
        dst,
        builtin: Builtin::Bytes,
        args: vec![list],
        key: None,
        reverse: None,
        sep: None,
        end: None,
    });
    Ok(dst)
}

pub(super) fn lower_const(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: BlockId,
) -> Result<ValueId, LowerError> {
    // `b"..."`: its byte values, built into a bytes object the way
    // `bytes([...])` builds one (the bridge tags it; see `normalize`).
    if let Some(JsonValue::Array(octets)) = instruction.argval.get("__pyib_bytes__") {
        return emit_bytes_const(lowering, instruction, block, octets);
    }
    crate::numeric::validate_json_constants(&instruction.argval)
        .map_err(|message| lowering.refuse(Some(instruction), message))?;
    // A tuple constant holding one or more `b"..."` literals (e.g. default
    // tuple `(b'', b'', 3, b'\n')` in `difflib.diff_bytes`).
    if let JsonValue::Array(items) = &instruction.argval {
        if items.iter().any(|item| item.get("__pyib_bytes__").is_some()) {
            let mut vals = Vec::with_capacity(items.len());
            for item in items {
                if let Some(JsonValue::Array(octets)) = item.get("__pyib_bytes__") {
                    vals.push(emit_bytes_const(lowering, instruction, block, octets)?);
                } else {
                    let mut sub = instruction.clone();
                    sub.argval = item.clone();
                    vals.push(lower_const(lowering, &sub, block)?);
                }
            }
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::BuildSeq { dst, items: vals, tuple: true });
            return Ok(dst);
        }
    }
    let Some(value) = const_from(instruction) else {
        // Named rather than lumped together: a code object is a nested `def`,
        // which is the single most common thing standing between a module body
        // and the IR, and it wants a different fix from a tuple constant.
        let what = match &instruction.argval {
            JsonValue::String(text) if text.starts_with("<code object ") => {
                "a code object constant (a nested def) is not lowered to IR yet"
            }
            _ => "unsupported constant",
        };
        return Err(lowering.refuse(Some(instruction), what));
    };
    let dst = lowering.func.new_value();
    let is_ellipsis = |value: &JsonValue| {
        value.as_object().is_some_and(|map| map.len() == 1 && map.contains_key("__pyib_ellipsis__"))
    };
    if is_ellipsis(&instruction.argval) {
        lowering.ellipsis_values.insert(dst);
    } else if let (JsonValue::Array(items), Const::Tuple(elements)) = (&instruction.argval, &value) {
        if items.iter().any(is_ellipsis) {
            let marked = items
                .iter()
                .zip(elements)
                .map(|(item, element)| match is_ellipsis(item) {
                    true => Const::Str(ELLIPSIS_MARK.to_owned()),
                    false => element.clone(),
                })
                .collect();
            lowering.ellipsis_tuples.insert(dst, marked);
        }
    }
    lowering
        .func
        .block_mut(block)
        .insts
        .push(Inst::Const { dst, value });
    Ok(dst)
}

