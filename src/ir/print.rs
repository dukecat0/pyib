//! The IR printer.
//!
//! This is what makes a pass regression a readable diff instead of a wrong
//! number at the end of a compiled program, so it is written for a person
//! reading a `.ir` file next to the `.py` it came from -- not as a `Debug`.

use super::types::{Block, Const, Func, Inst, Program, Terminator};
use std::fmt::Write;

fn render_const(value: &Const) -> String {
    match value {
        Const::None => "None".to_owned(),
        Const::Bool(true) => "True".to_owned(),
        Const::Bool(false) => "False".to_owned(),
        Const::Int(number) => number.to_string(),
        // `{:?}` on an f64 keeps the decimal point, so a whole float prints as
        // `2.0` and stays distinguishable from the integer beside it -- the one
        // distinction the runtime cannot make and the IR can.
        Const::Float(number) => format!("{number:?}"),
        Const::Str(text) => format!("{text:?}"),
    }
}

fn render_inst(func: &Func, inst: &Inst) -> String {
    match inst {
        Inst::Const { dst, value } => format!("{dst} = const {}", render_const(value)),
        Inst::Bin { dst, op, lhs, rhs } => {
            format!("{dst} = {lhs} {} {rhs}", op.symbol())
        }
        Inst::Un { dst, op, val } => {
            let name = match op {
                super::types::UnOp::Neg => "neg",
                super::types::UnOp::Not => "not",
            };
            format!("{dst} = {name} {val}")
        }
        Inst::Cmp { dst, op, lhs, rhs } => {
            format!("{dst} = {lhs} {} {rhs}", op.symbol())
        }
        Inst::LoadLocal { dst, local } => {
            format!("{dst} = load {}", func.local_name(*local))
        }
        Inst::StoreLocal { local, val } => {
            format!("store {} = {val}", func.local_name(*local))
        }
        Inst::CallStatic { dst, func: callee, args } => {
            format!("{dst} = call {callee}({})", render_args(args))
        }
        Inst::CallBuiltin { dst, builtin, args } => {
            format!("{dst} = builtin {}({})", builtin.name(), render_args(args))
        }
    }
}

fn render_args(args: &[super::types::ValueId]) -> String {
    args.iter()
        .map(ToString::to_string)
        .collect::<Vec<_>>()
        .join(", ")
}

fn render_terminator(term: &Terminator) -> String {
    match term {
        Terminator::Jump(target) => format!("jump {target}"),
        Terminator::Branch {
            cond,
            then_block,
            else_block,
        } => format!("branch {cond} ? {then_block} : {else_block}"),
        Terminator::Return(value) => format!("return {value}"),
        Terminator::Unset => "<unset>".to_owned(),
    }
}

fn print_block(out: &mut String, func: &Func, index: usize, block: &Block) {
    let offset = func.block_offsets.get(index).copied().unwrap_or(0);
    let _ = writeln!(out, "  bb{index}:  ; offset {offset}");
    for inst in &block.insts {
        let _ = writeln!(out, "    {}", render_inst(func, inst));
    }
    let _ = writeln!(out, "    {}", render_terminator(&block.term));
}

pub fn print_func(func: &Func) -> String {
    let mut out = String::new();
    let params = func.locals[..func.param_count].join(", ");
    let _ = writeln!(out, "func {}({params}) {{", func.name);
    if func.locals.len() > func.param_count {
        let rest = func.locals[func.param_count..].join(", ");
        let _ = writeln!(out, "  ; locals: {rest}");
    }
    for (index, block) in func.blocks.iter().enumerate() {
        print_block(&mut out, func, index, block);
    }
    let _ = writeln!(out, "}}");
    out
}

pub fn print_program(program: &Program) -> String {
    program
        .funcs
        .iter()
        .map(print_func)
        .collect::<Vec<_>>()
        .join("\n")
}
