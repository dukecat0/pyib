//! The IR printer.
//!
//! This is what makes a pass regression a readable diff instead of a wrong
//! number at the end of a compiled program, so it is written for a person
//! reading a `.ir` file next to the `.py` it came from -- not as a `Debug`.

use super::tags::TagInfo;
use super::types::{Block, Const, Func, Inst, Terminator};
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
        Const::CodeObject(name) => format!("<code {name}>"),
        Const::Tuple(items) => format!(
            "({})",
            items.iter().map(render_const).collect::<Vec<_>>().join(", ")
        ),
    }
}

fn render_inst(func: &Func, inst: &Inst) -> String {
    match inst {
        Inst::Const { dst, value } => format!("{dst} = const {}", render_const(value)),
        // The offset is deliberately not printed: it is codegen's business, and
        // every block already carries the offset it starts at.
        Inst::Bin { dst, op, lhs, rhs, .. } => {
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
        Inst::LoadGlobal { dst, name } => format!("{dst} = load global {name}"),
        Inst::GetAttr { dst, obj, name } => format!("{dst} = {obj}.{name}"),
        Inst::GetIter { dst, iterable } => format!("{dst} = getiter {iterable}"),
        Inst::Subscript { dst, container, index } => format!("{dst} = {container}[{index}]"),
        Inst::SetSubscript { container, index, value } => {
            format!("{container}[{index}] = {value}")
        }
        Inst::BuildSeq { dst, items, tuple } => {
            let (open, close) = if *tuple { ("(", ")") } else { ("[", "]") };
            format!("{dst} = {open}{}{close}", render_args(items))
        }
        Inst::BuildConstKeyMap { dst, keys, values } => {
            format!("{dst} = map {keys} -> ({})", render_args(values))
        }
        Inst::BuildMap { dst, pairs } => {
            let shown = pairs
                .iter()
                .map(|(k, v)| format!("{k}: {v}"))
                .collect::<Vec<_>>()
                .join(", ");
            format!("{dst} = {{{shown}}}")
        }
        Inst::ListExtend { list, source } => format!("extend {list} with {source}"),
        Inst::MakeRange { dst, start, end, step } => {
            format!("{dst} = range({start}, {end}, {step})")
        }
        Inst::SetAttr { obj, name, val } => format!("{obj}.{name} = {val}"),
        Inst::MakeFunction { dst, code } => format!("{dst} = makefunction {code}"),
        Inst::StoreGlobal { name, val } => format!("store global {name} = {val}"),
        Inst::CallMethod { dst, obj, name, args, kwnames } => {
            format!("{dst} = {obj}.{name}({})", render_call_args(args, kwnames))
        }
        Inst::Construct { dst, class, args, kwnames } => {
            format!("{dst} = new {class}({})", render_call_args(args, kwnames))
        }
        Inst::CallStatic { dst, func: callee, args, kwnames } => {
            format!("{dst} = call {callee}({})", render_call_args(args, kwnames))
        }
        Inst::CallBuiltin { dst, builtin, args } => {
            format!("{dst} = builtin {}({})", builtin.name(), render_args(args))
        }
    }
}

/// Call arguments, with the trailing ones named where `KW_NAMES` named them:
/// `f(%1, n=%2)`. The names sit on the *last* `kwnames.len()` arguments, which
/// is the shape CPython leaves on the stack.
fn render_call_args(args: &[super::types::ValueId], kwnames: &[String]) -> String {
    let first_named = args.len().saturating_sub(kwnames.len());
    args.iter()
        .enumerate()
        .map(|(index, arg)| match index.checked_sub(first_named) {
            Some(named) if named < kwnames.len() => format!("{}={arg}", kwnames[named]),
            _ => arg.to_string(),
        })
        .collect::<Vec<_>>()
        .join(", ")
}

fn render_args(args: &[super::types::ValueId]) -> String {
    args.iter()
        .map(ToString::to_string)
        .collect::<Vec<_>>()
        .join(", ")
}

/// `bb2` when the edge carries nothing, `bb2(%3, %4)` when it does -- so a
/// parameterless CFG reads exactly as it did before block parameters existed.
fn render_edge(target: &super::types::BlockId, args: &[super::types::ValueId]) -> String {
    if args.is_empty() {
        return target.to_string();
    }
    format!("{target}({})", render_args(args))
}

fn render_terminator(term: &Terminator) -> String {
    match term {
        Terminator::Jump { target, args } => format!("jump {}", render_edge(target, args)),
        Terminator::Branch {
            cond,
            then_block,
            then_args,
            else_block,
            else_args,
        } => format!(
            "branch {cond} ? {} : {}",
            render_edge(then_block, then_args),
            render_edge(else_block, else_args)
        ),
        Terminator::ForIter {
            iter,
            element,
            body,
            body_args,
            exit,
            exit_args,
        } => {
            // The element is shown as the body's extra argument, which is where
            // a reader expects it even though no edge carries it.
            let mut shown = body_args.clone();
            shown.push(*element);
            format!(
                "foriter {iter} -> {} : {}",
                render_edge(body, &shown),
                render_edge(exit, exit_args)
            )
        }
        Terminator::Return(value) => format!("return {value}"),
        Terminator::Unset => "<unset>".to_owned(),
    }
}

fn print_block(
    out: &mut String,
    func: &Func,
    index: usize,
    block: &Block,
    tags: Option<&TagInfo>,
) {
    let offset = func.block_offsets.get(index).copied().unwrap_or(0);
    let params = if block.params.is_empty() {
        String::new()
    } else {
        format!("({})", render_args(&block.params))
    };
    let _ = writeln!(out, "  bb{index}{params}:  ; offset {offset}");
    for inst in &block.insts {
        let rendered = render_inst(func, inst);
        // The inferred tag as a trailing comment on the line that defines the
        // value, which is where a reader looks for it.
        match (tags, inst.defined_value()) {
            (Some(tags), Some(dst)) => {
                let _ = writeln!(out, "    {rendered:<44} ; {:?}", tags.tag(dst));
            }
            _ => {
                let _ = writeln!(out, "    {rendered}");
            }
        }
    }
    let _ = writeln!(out, "    {}", render_terminator(&block.term));
}

/// `allow(dead_code)`: the tests print without tags, so this has no caller in
/// the binary -- `write_ir_report` wants the annotated form.
#[allow(dead_code)]
pub fn print_func(func: &Func) -> String {
    print_inner(func, None)
}

/// The same, with each value's inferred tag beside the instruction that defines
/// it. What makes the lattice inspectable on a real program rather than only in
/// its own tests.
pub fn print_func_tagged(func: &Func, tags: &TagInfo) -> String {
    print_inner(func, Some(tags))
}

fn print_inner(func: &Func, tags: Option<&TagInfo>) -> String {
    let mut out = String::new();
    let params = func.locals[..func.param_count].join(", ");
    let _ = writeln!(out, "func {}({params}) {{", func.name);
    if func.locals.len() > func.param_count {
        let rest = func.locals[func.param_count..].join(", ");
        let _ = writeln!(out, "  ; locals: {rest}");
    }
    for (index, block) in func.blocks.iter().enumerate() {
        print_block(&mut out, func, index, block, tags);
    }
    let _ = writeln!(out, "}}");
    out
}
