//! Bytecode → IR.
//!
//! This lowers the *subset* it can prove it understands and refuses everything
//! else by name. Refusing is the point: a unit that does not lower keeps taking
//! the existing emitter path, so the pipeline can move over one construct at a
//! time with the suite green throughout.
//!
//! The subset is bounded by one rule -- **the operand stack must be empty at
//! every block boundary**. CPython leaves it that way between statements, so
//! `if`/`while`, arithmetic, calls and returns all qualify, while `for` (which
//! carries its iterator across the back edge), comprehensions, generators and
//! `try` do not. That rule is what lets this skip block parameters entirely for
//! now: with nothing live across an edge there is nothing to pass. Block params
//! are the next thing to add here, and the IR already has room for them.

use crate::compiler::CodeUnit;
use crate::python_bridge::PyInstruction;
use serde_json::Value as JsonValue;
use std::collections::{BTreeSet, HashMap, HashSet};

use super::types::{BinOp, Builtin, CmpOp, Const, Func, Inst, Terminator, UnOp, ValueId};

/// Why a unit did not lower. Always names the construct, so the message is
/// usable as a diagnostic rather than only as a fallback signal.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct LowerError {
    pub unit: String,
    pub offset: Option<usize>,
    pub message: String,
}

impl std::fmt::Display for LowerError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self.offset {
            Some(offset) => write!(f, "{} at offset {offset}: {}", self.unit, self.message),
            None => write!(f, "{}: {}", self.unit, self.message),
        }
    }
}

/// Instructions with no effect on the model. `RESUME` and `PRECALL` are
/// bookkeeping, the rest are padding.
fn is_ignorable(opname: &str) -> bool {
    matches!(
        opname,
        "CACHE" | "EXTENDED_ARG" | "NOP" | "RESUME" | "PRECALL"
    )
}

fn is_conditional_jump(opname: &str) -> bool {
    matches!(
        opname,
        "POP_JUMP_IF_FALSE"
            | "POP_JUMP_FORWARD_IF_FALSE"
            | "POP_JUMP_BACKWARD_IF_FALSE"
            | "POP_JUMP_IF_TRUE"
            | "POP_JUMP_FORWARD_IF_TRUE"
            | "POP_JUMP_BACKWARD_IF_TRUE"
    )
}

fn is_unconditional_jump(opname: &str) -> bool {
    matches!(
        opname,
        "JUMP_FORWARD" | "JUMP_BACKWARD" | "JUMP_ABSOLUTE" | "JUMP_BACKWARD_NO_INTERRUPT"
    )
}

fn is_return(opname: &str) -> bool {
    matches!(opname, "RETURN_VALUE" | "RETURN_CONST")
}

fn jump_target(instruction: &PyInstruction) -> Option<usize> {
    if let Some(target) = instruction.argval.as_u64() {
        return usize::try_from(target).ok();
    }
    instruction
        .argrepr
        .split_whitespace()
        .last()
        .and_then(|value| value.parse::<usize>().ok())
}

fn name_of(instruction: &PyInstruction) -> Option<String> {
    instruction.argval.as_str().map(str::to_owned)
}

/// A pending callee, mirroring the emitter's `call_targets`.
///
/// `PUSH_NULL` marks that a call is coming before the callable is known, and in
/// 3.12 a `LOAD_GLOBAL` with the NULL bit does both at once -- so a resolving
/// load *replaces* an unresolved marker rather than pushing a second one.
#[derive(Clone, PartialEq, Eq, Debug)]
enum Callee {
    Unresolved,
    Static(String),
    Builtin(Builtin),
}

struct Lowering<'a> {
    unit: &'a CodeUnit,
    functions: &'a HashSet<String>,
    func: Func,
    /// Values live on the operand stack within the current block.
    stack: Vec<ValueId>,
    callees: Vec<Callee>,
}

impl<'a> Lowering<'a> {
    fn refuse(&self, instruction: Option<&PyInstruction>, message: impl Into<String>) -> LowerError {
        LowerError {
            unit: self.unit.name.clone(),
            offset: instruction.map(|i| i.offset),
            message: message.into(),
        }
    }

    fn push(&mut self, value: ValueId) {
        self.stack.push(value);
    }

    fn pop(&mut self, instruction: &PyInstruction) -> Result<ValueId, LowerError> {
        self.stack
            .pop()
            .ok_or_else(|| self.refuse(Some(instruction), "operand stack underflowed"))
    }
}

/// Block leaders: the entry, every jump target, and whatever follows a
/// terminator.
fn leaders(instructions: &[PyInstruction]) -> BTreeSet<usize> {
    let mut out = BTreeSet::new();
    if let Some(first) = instructions.first() {
        out.insert(first.offset);
    }
    for (index, instruction) in instructions.iter().enumerate() {
        let opname = instruction.opname.as_str();
        let terminates =
            is_conditional_jump(opname) || is_unconditional_jump(opname) || is_return(opname);
        if is_conditional_jump(opname) || is_unconditional_jump(opname) {
            if let Some(target) = jump_target(instruction) {
                out.insert(target);
            }
        }
        if terminates {
            if let Some(next) = instructions.get(index + 1) {
                out.insert(next.offset);
            }
        }
    }
    out
}

pub fn lower_unit(unit: &CodeUnit, functions: &HashSet<String>) -> Result<Func, LowerError> {
    let refuse_unit = |message: &str| LowerError {
        unit: unit.name.clone(),
        offset: None,
        message: message.to_owned(),
    };

    if unit.is_generator {
        return Err(refuse_unit("generators are not lowered to IR yet"));
    }
    if !unit.exception_table.is_empty() {
        return Err(refuse_unit("exception handlers are not lowered to IR yet"));
    }
    if unit.vararg_name.is_some() {
        return Err(refuse_unit("*args is not lowered to IR yet"));
    }

    let instructions: Vec<PyInstruction> = unit
        .instructions
        .iter()
        .filter(|instruction| !is_ignorable(&instruction.opname))
        .cloned()
        .collect();
    if instructions.is_empty() {
        return Err(refuse_unit("no instructions"));
    }

    let mut func = Func::new(unit.name.clone());
    // Parameters first, so `LocalId` 0..param_count are exactly the parameters
    // and codegen can bind them positionally.
    for name in unit.varnames.iter().take(unit.arg_count) {
        func.local(name);
    }
    func.param_count = unit.arg_count;

    // One IR block per bytecode block, created up front so a jump can name a
    // block that has not been lowered yet.
    let heads = leaders(&instructions);
    let mut offset_to_block = HashMap::new();
    for offset in &heads {
        let id = func.new_block(*offset);
        offset_to_block.insert(*offset, id);
    }

    let mut lowering = Lowering {
        unit,
        functions,
        func,
        stack: Vec::new(),
        callees: Vec::new(),
    };

    // Split into runs, each starting at a leader.
    let mut runs: Vec<Vec<PyInstruction>> = Vec::new();
    for instruction in &instructions {
        if heads.contains(&instruction.offset) && !runs.is_empty() {
            runs.push(Vec::new());
        } else if runs.is_empty() {
            runs.push(Vec::new());
        }
        runs.last_mut().expect("a run exists").push(instruction.clone());
    }

    for (index, run) in runs.iter().enumerate() {
        let block = *offset_to_block
            .get(&run[0].offset)
            .expect("every run starts at a leader");
        // Each block starts with an empty stack. That is the subset's rule, and
        // the terminator below is where it is checked rather than assumed.
        lowering.stack.clear();
        lowering.callees.clear();
        lower_block(&mut lowering, run, block, &offset_to_block, runs.get(index + 1))?;
    }

    Ok(lowering.func)
}

fn lower_block(
    lowering: &mut Lowering<'_>,
    run: &[PyInstruction],
    block: super::types::BlockId,
    offset_to_block: &HashMap<usize, super::types::BlockId>,
    next_run: Option<&Vec<PyInstruction>>,
) -> Result<(), LowerError> {
    for (index, instruction) in run.iter().enumerate() {
        let opname = instruction.opname.as_str();
        let is_last = index + 1 == run.len();

        if is_conditional_jump(opname) || is_unconditional_jump(opname) || is_return(opname) {
            if !is_last {
                return Err(lowering.refuse(Some(instruction), "a terminator mid-block"));
            }
            lower_terminator(lowering, instruction, block, offset_to_block, next_run)?;
            return Ok(());
        }

        lower_inst(lowering, instruction, block)?;
    }

    // Fell off the end of the run: control continues into the next block.
    let Some(next) = next_run else {
        return Err(lowering.refuse(run.last(), "the last block does not end in a terminator"));
    };
    if !lowering.stack.is_empty() {
        return Err(lowering.refuse(
            run.last(),
            "values are live across a block boundary, which needs block parameters",
        ));
    }
    let target = *offset_to_block
        .get(&next[0].offset)
        .expect("every run starts at a leader");
    lowering.func.block_mut(block).term = Terminator::Jump(target);
    Ok(())
}

fn lower_terminator(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: super::types::BlockId,
    offset_to_block: &HashMap<usize, super::types::BlockId>,
    next_run: Option<&Vec<PyInstruction>>,
) -> Result<(), LowerError> {
    let opname = instruction.opname.as_str();

    if opname == "RETURN_VALUE" {
        let value = lowering.pop(instruction)?;
        lowering.func.block_mut(block).term = Terminator::Return(value);
        return Ok(());
    }
    if opname == "RETURN_CONST" {
        let value = lower_const(lowering, instruction, block)?;
        lowering.func.block_mut(block).term = Terminator::Return(value);
        return Ok(());
    }

    let Some(target_offset) = jump_target(instruction) else {
        return Err(lowering.refuse(Some(instruction), "unresolvable jump target"));
    };
    let Some(&target) = offset_to_block.get(&target_offset) else {
        return Err(lowering.refuse(Some(instruction), "jump target is not a block leader"));
    };

    if is_unconditional_jump(opname) {
        if !lowering.stack.is_empty() {
            return Err(lowering.refuse(
                Some(instruction),
                "values are live across a jump, which needs block parameters",
            ));
        }
        lowering.func.block_mut(block).term = Terminator::Jump(target);
        return Ok(());
    }

    // Conditional: the condition is consumed here, and nothing may be left.
    let cond = lowering.pop(instruction)?;
    if !lowering.stack.is_empty() {
        return Err(lowering.refuse(
            Some(instruction),
            "values are live across a branch, which needs block parameters",
        ));
    }
    let Some(next) = next_run else {
        return Err(lowering.refuse(Some(instruction), "a conditional jump ends the unit"));
    };
    let fallthrough = *offset_to_block
        .get(&next[0].offset)
        .expect("every run starts at a leader");

    // `IF_TRUE` jumps when true, `IF_FALSE` when false; the IR has one shape, so
    // the two arms swap rather than the condition being negated.
    let jumps_when_true = opname.contains("IF_TRUE");
    lowering.func.block_mut(block).term = if jumps_when_true {
        Terminator::Branch {
            cond,
            then_block: target,
            else_block: fallthrough,
        }
    } else {
        Terminator::Branch {
            cond,
            then_block: fallthrough,
            else_block: target,
        }
    };
    Ok(())
}

fn const_from(instruction: &PyInstruction) -> Option<Const> {
    match &instruction.argval {
        JsonValue::Null => Some(Const::None),
        JsonValue::Bool(flag) => Some(Const::Bool(*flag)),
        JsonValue::Number(number) => {
            if number.is_f64() {
                number.as_f64().map(Const::Float)
            } else {
                number.as_i64().map(Const::Int)
            }
        }
        JsonValue::String(text) if !text.starts_with("<code object ") => {
            Some(Const::Str(text.clone()))
        }
        _ => None,
    }
}

fn lower_const(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: super::types::BlockId,
) -> Result<ValueId, LowerError> {
    let Some(value) = const_from(instruction) else {
        // Named rather than lumped together: a code object is a nested `def`,
        // which is the single most common thing standing between a module body
        // and the IR, and it wants a different fix from a tuple constant.
        let what = match &instruction.argval {
            JsonValue::String(text) if text.starts_with("<code object ") => {
                "a code object constant (a nested def) is not lowered to IR yet"
            }
            JsonValue::Array(_) => "a tuple constant is not lowered to IR yet",
            _ => "unsupported constant",
        };
        return Err(lowering.refuse(Some(instruction), what));
    };
    let dst = lowering.func.new_value();
    lowering
        .func
        .block_mut(block)
        .insts
        .push(Inst::Const { dst, value });
    Ok(dst)
}

fn lower_inst(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: super::types::BlockId,
) -> Result<(), LowerError> {
    match instruction.opname.as_str() {
        "LOAD_CONST" => {
            let value = lower_const(lowering, instruction, block)?;
            lowering.push(value);
        }
        "LOAD_SMALL_INT" => {
            let Some(number) = instruction.arg else {
                return Err(lowering.refuse(Some(instruction), "LOAD_SMALL_INT has no operand"));
            };
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Const {
                dst,
                value: Const::Int(number),
            });
            lowering.push(dst);
        }
        "PUSH_NULL" => lowering.callees.push(Callee::Unresolved),
        "LOAD_FAST" | "LOAD_NAME" | "LOAD_GLOBAL" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "load without a name"));
            };
            // A name that resolves to something callable becomes a pending
            // callee rather than a value: pyib has no first-class functions in
            // this subset, so it can never be anything else.
            let callee = if lowering.functions.contains(&name) {
                Some(Callee::Static(name.clone()))
            } else {
                Builtin::from_name(&name).map(Callee::Builtin)
            };
            if let Some(callee) = callee {
                // Replace the marker `PUSH_NULL` (or the NULL bit on this very
                // instruction) left behind, rather than stacking a second one.
                if matches!(lowering.callees.last(), Some(Callee::Unresolved)) {
                    lowering.callees.pop();
                }
                lowering.callees.push(callee);
                return Ok(());
            }
            // `LOAD_FAST` is the only load that certainly names a local.
            // `LOAD_NAME` / `LOAD_GLOBAL` reaching here is a module global or a
            // builtin outside the modelled set, and treating either as a local
            // would read a fresh empty slot instead -- silently, and with a
            // plausible zero. The IR has no global yet, so this refuses.
            if instruction.opname != "LOAD_FAST" {
                return Err(lowering.refuse(
                    Some(instruction),
                    format!("'{name}' is a module global or an unmodelled builtin"),
                ));
            }
            let local = lowering.func.local(&name);
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::LoadLocal { dst, local });
            lowering.push(dst);
        }
        "STORE_FAST" | "STORE_NAME" | "STORE_GLOBAL" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "store without a name"));
            };
            // Same asymmetry as the loads: a `STORE_NAME` at module level binds
            // a global that other units read, and writing it to a local slot
            // would lose the binding rather than fail.
            if instruction.opname != "STORE_FAST" {
                return Err(lowering.refuse(
                    Some(instruction),
                    format!("'{name}' is a module global, which the IR has no form for yet"),
                ));
            }
            let val = lowering.pop(instruction)?;
            let local = lowering.func.local(&name);
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::StoreLocal { local, val });
        }
        "BINARY_OP" | "BINARY_ADD" | "BINARY_SUBTRACT" | "BINARY_MULTIPLY"
        | "BINARY_FLOOR_DIVIDE" | "BINARY_MODULO" => {
            let symbol = match instruction.opname.as_str() {
                "BINARY_OP" => instruction.argrepr.clone(),
                "BINARY_ADD" => "+".to_owned(),
                "BINARY_SUBTRACT" => "-".to_owned(),
                "BINARY_MULTIPLY" => "*".to_owned(),
                "BINARY_FLOOR_DIVIDE" => "//".to_owned(),
                _ => "%".to_owned(),
            };
            let Some(op) = BinOp::from_symbol(&symbol) else {
                return Err(lowering.refuse(
                    Some(instruction),
                    format!("binary operator '{}' is not lowered yet", symbol.trim()),
                ));
            };
            let rhs = lowering.pop(instruction)?;
            let lhs = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::Bin { dst, op, lhs, rhs });
            lowering.push(dst);
        }
        "COMPARE_OP" => {
            let Some(op) = CmpOp::from_symbol(&instruction.argrepr) else {
                return Err(lowering.refuse(
                    Some(instruction),
                    format!(
                        "comparison '{}' is not lowered yet",
                        instruction.argrepr.trim()
                    ),
                ));
            };
            let rhs = lowering.pop(instruction)?;
            let lhs = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::Cmp { dst, op, lhs, rhs });
            lowering.push(dst);
        }
        "UNARY_NEGATIVE" | "UNARY_NOT" => {
            let op = if instruction.opname == "UNARY_NEGATIVE" {
                UnOp::Neg
            } else {
                UnOp::Not
            };
            let val = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::Un { dst, op, val });
            lowering.push(dst);
        }
        "POP_TOP" => {
            lowering.pop(instruction)?;
        }
        "CALL" | "CALL_FUNCTION" | "CALL_METHOD" => {
            let argc = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            if lowering.stack.len() < argc {
                return Err(lowering.refuse(Some(instruction), "call has too few arguments"));
            }
            let args = lowering.stack.split_off(lowering.stack.len() - argc);
            let Some(callee) = lowering.callees.pop() else {
                return Err(lowering.refuse(Some(instruction), "call with no resolved callee"));
            };
            let dst = lowering.func.new_value();
            let inst = match callee {
                Callee::Static(name) => Inst::CallStatic { dst, func: name, args },
                Callee::Builtin(builtin) => Inst::CallBuiltin { dst, builtin, args },
                Callee::Unresolved => {
                    return Err(lowering.refuse(
                        Some(instruction),
                        "the callee is a value, which needs an indirect call",
                    ));
                }
            };
            lowering.func.block_mut(block).insts.push(inst);
            lowering.push(dst);
        }
        other => {
            return Err(lowering.refuse(
                Some(instruction),
                format!("'{other}' is not lowered to IR yet"),
            ));
        }
    }
    Ok(())
}
