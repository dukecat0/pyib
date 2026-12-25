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
        Const::NotImplemented => "NotImplemented".to_owned(),
        Const::Bool(true) => "True".to_owned(),
        Const::Bool(false) => "False".to_owned(),
        Const::Int(number) => number.to_string(),
        Const::BigInt(decimal) => decimal.clone(),
        // `{:?}` on an f64 keeps the decimal point, so a whole float prints as
        // `2.0` and stays distinguishable from the integer beside it -- the one
        // distinction the runtime cannot make and the IR can.
        Const::Float(number) => format!("{number:?}"),
        Const::Str(text) => format!("{text:?}"),
        Const::CodeObject(name) => format!("<code {name}>"),
        Const::Complex(re, im) => format!("({re}+{im}j)"),
        Const::Tuple(items) => format!(
            "({})",
            items.iter().map(render_const).collect::<Vec<_>>().join(", ")
        ),
    }
}

fn render_inst(func: &Func, inst: &Inst) -> String {
    match inst {
        Inst::Const { dst, value } => format!("{dst} = const {}", render_const(value)),
        Inst::SentValue { dst } => format!("{dst} = sent"),
        Inst::SetSent { val } => format!("set sent {val}"),
        // The offset is deliberately not printed: it is codegen's business, and
        // every block already carries the offset it starts at.
        Inst::Bin { dst, op, lhs, rhs, .. } => {
            format!("{dst} = {lhs} {} {rhs}", op.symbol())
        }
        Inst::Un { dst, op, val } => {
            let name = match op {
                super::types::UnOp::Neg => "neg",
                super::types::UnOp::Not => "not",
                super::types::UnOp::Invert => "invert",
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
        Inst::CheckBound { val, name } => format!("check bound {val} ({name})"),
        Inst::GetAttr { dst, obj, name } => format!("{dst} = {obj}.{name}"),
        Inst::GetIter { dst, iterable } => format!("{dst} = getiter {iterable}"),
        Inst::Subscript { dst, container, index } => format!("{dst} = {container}[{index}]"),
        Inst::IndexTuple { dst, container, items, slices } => {
            let axes: Vec<String> = slices
                .iter()
                .zip(items.chunks(3))
                .map(|(slice, parts)| match slice {
                    true => format!("{}:{}:{}", parts[0], parts[1], parts[2]),
                    false => parts[0].to_string(),
                })
                .collect();
            format!("{dst} = {container}[{}]", axes.join(", "))
        }
        Inst::Slice { dst, container, start, end, step, start_none, end_none, step_none } => {
            let bound = |value: &super::types::ValueId, omitted: &bool| match omitted {
                true => String::new(),
                false => value.to_string(),
            };
            // The step only shows when there is one, so an ordinary `xs[a:b]`
            // reads the way it always did.
            let stride = match step_none {
                true => String::new(),
                false => format!(":{step}"),
            };
            format!(
                "{dst} = {container}[{}:{}{stride}]",
                bound(start, start_none),
                bound(end, end_none)
            )
        }
        Inst::SetSubscript { container, index, value } => {
            format!("{container}[{index}] = {value}")
        }
        Inst::SetSlice { container, start, end, value, start_none, end_none } => {
            let bound = |value: &super::types::ValueId, omitted: &bool| match omitted {
                true => String::new(),
                false => value.to_string(),
            };
            format!(
                "{container}[{}:{}] = {value}",
                bound(start, start_none),
                bound(end, end_none)
            )
        }
        Inst::BuildSeq { dst, items, tuple } => {
            let (open, close) = if *tuple { ("(", ")") } else { ("[", "]") };
            format!("{dst} = {open}{}{close}", render_args(items))
        }
        Inst::BuildConstKeyMap { dst, keys, values } => {
            format!("{dst} = map {keys} -> ({})", render_args(values))
        }
        Inst::BuildSet { dst, items } => {
            let items = items
                .iter()
                .map(|item| item.to_string())
                .collect::<Vec<_>>()
                .join(", ");
            format!("{dst} = set{{{items}}}")
        }
        Inst::SetAdd { set, value } => format!("setadd {set}, {value}"),
        Inst::SetUpdate { set, source } => format!("setupdate {set}, {source}"),
        Inst::BuildMap { dst, pairs } => {
            let shown = pairs
                .iter()
                .map(|(k, v)| format!("{k}: {v}"))
                .collect::<Vec<_>>()
                .join(", ");
            format!("{dst} = {{{shown}}}")
        }
        Inst::ListExtend { list, source } => format!("extend {list} with {source}"),
        Inst::ListAppend { list, value } => format!("append {value} to {list}"),
        Inst::MakeRange { dst, start, end, step } => {
            format!("{dst} = range({start}, {end}, {step})")
        }
        Inst::SetAttr { obj, name, val } => format!("{obj}.{name} = {val}"),
        Inst::MakeFunction { dst, func, defaults, kwdefaults } => {
            let base = match defaults {
            Some(value) => format!("{dst} = makefunction {func} defaults={value}"),
            None => format!("{dst} = makefunction {func}"),
            };
            match kwdefaults { Some(value) => format!("{base} kwdefaults={value}"), None => base }
        },
        Inst::MakeClosure { dst, func, cells } => {
            format!("{dst} = makeclosure {func} over {cells}")
        }
        Inst::BindClosure { dst } => format!("{dst} = bindclosure"),
        Inst::StoreGlobal { name, val } => format!("store global {name} = {val}"),
        Inst::CallSuper { dst, obj, name, args, class: None, .. } => {
            let args = args.iter().map(ToString::to_string).collect::<Vec<_>>().join(", ");
            format!("{dst} = super({obj}).{name}({args})")
        }
        Inst::CallSuper { dst, obj, name, args, kwnames, class: Some(class) } => {
            let rest = render_call_args(args, kwnames);
            let sep = if rest.is_empty() { "" } else { ", " };
            format!("{dst} = {class}.{name}({obj}{sep}{rest})")
        }
        Inst::CallMethod { dst, obj, name, args, kwnames, generator } => {
            let built = if *generator { "generator " } else { "" };
            format!(
                "{dst} = {built}{obj}.{name}({})",
                render_call_args(args, kwnames)
            )
        }
        Inst::Construct { dst, class, args, kwnames } => {
            format!("{dst} = new {class}({})", render_call_args(args, kwnames))
        }
        Inst::ClassRef { dst, name } => format!("{dst} = class {name}"),
        Inst::InitSubclass { class, args, kwnames } => format!(
            "init_subclass {class}({})",
            render_call_args(args, kwnames)
        ),
        Inst::FunctionRef { dst, func } => format!("{dst} = function {func}"),
        Inst::CallValue { dst, callee, args, kwnames } => {
            format!("{dst} = call {callee}({})", render_call_args(args, kwnames))
        }
        Inst::CallStatic { dst, func: callee, args, kwnames } => {
            format!("{dst} = call {callee}({})", render_call_args(args, kwnames))
        }
        Inst::MakeGenerator { dst, func: callee, args, kwnames } => {
            format!("{dst} = generator {callee}({})", render_call_args(args, kwnames))
        }
        Inst::CallBuiltin { dst, builtin, args, key, reverse, sep, end } => {
            if let (None, None) = (sep, end) {
            } else {
                return format!(
                    "{dst} = builtin {}({}sep={} end={})",
                    builtin.name(),
                    render_args(args),
                    sep.map(|value| format!("%{value}")).unwrap_or_else(|| "None".to_owned()),
                    end.map(|value| format!("%{value}")).unwrap_or_else(|| "None".to_owned()),
                );
            }
            match (key, reverse) {
            (None, None) => format!("{dst} = builtin {}({})", builtin.name(), render_args(args)),
            // The printed form is what a golden-file test diffs, so the two
            // keyword shapes read the way the source wrote them.
            _ => format!(
                "{dst} = builtin {}({}key={} reverse={})",
                builtin.name(),
                render_args(args),
                key.map(|value| format!("%{value}")).unwrap_or_else(|| "None".to_owned()),
                reverse.map(|value| format!("%{value}")).unwrap_or_else(|| "False".to_owned()),
            ),
        }
        },
        Inst::ModuleMember { dst, qualified, .. } => format!("{dst} = member {qualified}"),
        Inst::CallStdlib { dst, member, args, .. } => {
            format!("{dst} = stdlib {member}({})", render_args(args))
        }
        Inst::Import { dst, module, .. } => format!("{dst} = import {module}"),
        Inst::ImportFrom { dst, name, .. } => format!("{dst} = import from {name}"),
        Inst::FormatValue { dst, val, spec, conversion } => {
            format!("{dst} = format {val} spec={spec:?} conversion={conversion}")
        }
        Inst::BuildString { dst, parts } => {
            format!("{dst} = concat {}", render_args(parts))
        }
        Inst::CallStar { dst, callee, sequence } => {
            let name = match callee {
                super::types::StarCallee::Stdlib(member) => member,
                super::types::StarCallee::Static(func) => func,
            };
            format!("{dst} = call {name}(*{sequence})")
        }
        Inst::ContextExit { dst, manager } => format!("{dst} = exit {manager}"),
        Inst::Catch { dst } => format!("{dst} = catch"),
        Inst::ExcClass { dst, name } => format!("{dst} = exception {name}"),
        Inst::MakeExc { dst, cls, args } => {
            format!("{dst} = raise-value {cls}({})", render_args(args))
        }
        Inst::SetCause { exc, cause } => format!("{exc}.__cause__ = {cause}"),
        Inst::Raise { exc } => format!("raise {exc}"),
        Inst::Reraise => "reraise".to_owned(),
        Inst::ExcPush { dst, exc } => format!("{dst} = push_exc {exc}"),
        Inst::ExcMatches { dst, exc, cls } => format!("{dst} = {exc} matches {cls}"),
        Inst::ExcHandled { previous } => format!("handled {previous}"),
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
            exhausted,
        } => {
            // The element is shown as the body's extra argument, which is where
            // a reader expects it even though no edge carries it. Same for the
            // result on the exhausted side, when there is one.
            let mut shown = body_args.clone();
            shown.push(*element);
            let mut done = exit_args.clone();
            done.extend(exhausted);
            format!(
                "{} {iter} -> {} : {}",
                if exhausted.is_some() { "sendto" } else { "foriter" },
                render_edge(body, &shown),
                render_edge(exit, &done)
            )
        }
        Terminator::StepGen {
            gen,
            item,
            body,
            body_args,
            exit,
            exit_args,
            exhausted,
        } => {
            let mut shown = body_args.clone();
            shown.push(*item);
            let mut done = exit_args.clone();
            done.extend(exhausted);
            format!(
                "stepgen {gen} -> {} : {}",
                render_edge(body, &shown),
                render_edge(exit, &done)
            )
        }
        Terminator::Return(value) => format!("return {value}"),
        Terminator::Yield { value, resume, resume_args } => {
            format!("yield {value} -> {}", render_edge(resume, resume_args))
        }
        // No arguments, ever -- that is what tells a reader `degen` has run.
        Terminator::Suspend { value, resume } => format!("suspend {value} -> {resume}"),
        Terminator::Trap(reason) => format!("trap {reason:?}"),
        Terminator::Propagate => "propagate".to_owned(),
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
    // The handler goes on the header, not among the instructions: it is the
    // block's own property, and a reader wants to know where a raise lands
    // *before* reading the calls that could take it.
    let handler = match &block.handler {
        Some(handler) => format!(
            "  handler {}",
            render_edge(&handler.block, &handler.args)
        ),
        None => String::new(),
    };
    let _ = writeln!(out, "  bb{index}{params}:  ; offset {offset}{handler}");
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
/// the binary -- the report wants the annotated form.
#[allow(dead_code)]
pub fn print_func(func: &Func) -> String {
    print_inner(func, None)
}

/// The whole `PYIB_EMIT_IR` report: every unit, tagged, and a line per unit the
/// IR refused.
///
/// Derived from the `Program` the compile itself used, which is the point -- the
/// report exists to make the lattice checkable against a real program, and a
/// report assembled from a second lowering was checking a different program.
/// What becomes of each allocation, for the report. See DESIGN.md#memory, *Layer 0*.
///
/// Counts first, then a line per allocation that outlives something -- the ones
/// that die with their region need no explanation and there are many of them.
/// `grows` is called out separately because it is the only one a user's memory
/// use can see: an allocation inside a loop that the loop does not reclaim is
/// growth proportional to the iteration count.
fn escape_summary(
    name: &str,
    func: &super::types::Func,
    tags: &TagInfo,
    receivers: &super::escape::Receivers,
) -> String {
    let sites = super::escape::analyse(func, tags, receivers);
    if sites.is_empty() {
        return String::new();
    }
    let mut out = String::new();
    let growing = sites.iter().filter(|site| site.grows()).count();
    let escaping = sites
        .iter()
        .filter(|site| site.escapes_frame.is_some())
        .count();
    let _ = writeln!(
        out,
        "; {name} allocates {} ({} escape the frame, {} grow with a loop)",
        sites.len(),
        escaping,
        growing
    );
    for site in &sites {
        let Some(reason) = site.escapes_loop.as_ref().or(site.escapes_frame.as_ref()) else {
            continue;
        };
        let _ = writeln!(
            out,
            ";   {} {} in {}: {reason}{}",
            site.value,
            site.what,
            site.block,
            if site.grows() { "  [grows]" } else { "" }
        );
    }
    out.push('\n');
    out
}

pub fn report(program: &super::program::Program) -> String {
    use super::program::Lowered;

    let mut out = String::new();
    for (name, lowered) in program.units() {
        match lowered {
            Lowered::Ok { func, tags, degen, stale_blockers } => {
                // A unit that lowers but whose blocker scan says otherwise means
                // `blockers` has drifted from the lowerer. It is a planning aid,
                // so this reports rather than fails.
                if !stale_blockers.is_empty() {
                    let stale: Vec<&str> = stale_blockers.iter().map(String::as_str).collect();
                    let _ = writeln!(
                        out,
                        "; {name} LOWERED DESPITE BLOCKERS: {}",
                        stale.join(" ")
                    );
                }
                out.push_str(&print_func_tagged(func, tags));
                out.push_str(&escape_summary(name, func, tags, program.receivers()));
                // Where a resume lands, which is the one thing about a
                // post-`degen` body that is not visible in the blocks: the
                // suspensions name their resume block, but the *index* the
                // frame records is this list's position.
                if let Some(degen) = degen {
                    let blocks: Vec<String> = degen
                        .resume_blocks
                        .iter()
                        .map(ToString::to_string)
                        .collect();
                    let _ = writeln!(out, "; resumes at: {}", blocks.join(", "));
                }
                out.push('\n');
            }
            // One line and no blockers: there is nothing here to unblock.
            Lowered::Skipped { reason } => {
                let _ = writeln!(out, "; {name} not emitted by either path: {reason}\n");
            }
            Lowered::Refused { reason, blockers } => {
                // Both the refusal and the full blocker set: the first is what a
                // reader wants, the set is what planning wants, and they answer
                // different questions.
                let blockers: Vec<&str> = blockers.iter().map(String::as_str).collect();
                let _ = writeln!(out, "; {name} not lowered: {reason}");
                let _ = writeln!(out, "; {name} blockers: {}\n", blockers.join(" "));
            }
        }
    }
    out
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
