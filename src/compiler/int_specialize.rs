use super::*;
use crate::ir;
use crate::ir::types::{BinOp, CmpOp};
use std::collections::HashMap as StdHashMap;

// A native-integer variant of a function whose every value is provably a
// Python `int`.
//
// Why this exists, in one measurement. `fib(40)`:
//
//   | C, `long`     | 171.7 ms |  the native-integer floor
//   | Codon         | 209.8 ms |
//   | C, `double`   | 295.7 ms |  the double-representation floor
//   | pyib          | 296.1 ms |
//
// pyib is *within noise of hand-written C in the same representation*. Every
// tag the emitter carries -- the runtime tag parameter, the result-tag
// `select`, the string-concat branch on every `+`, the 2^53 range checks --
// together costs approximately nothing, because none of it is on the critical
// path. The whole 1.72x is `fadd`'s four-cycle latency against `add`'s one, in
// a recursion whose additions form a dependency chain.
//
// So the only lever is to stop using a double for arithmetic that is provably
// integral, and the only way to do that without paying for a conversion at
// every operation is to keep the value in an `i64` *across the call boundary*.
// That means a second function with a second signature.
//
// **This handles a deliberately small subset of the IR.** It is not a second
// emitter: it supports constants, locals, integer arithmetic, comparisons,
// branches, and calls to other functions in the subset -- and refuses
// everything else, in which case the function simply has no variant and is
// compiled exactly as before. A restricted pass that bails is far safer than a
// parallel emitter that has to keep up with the real one.
//
// What is deliberately outside the subset, and why:
//
//   * `//` and `%` -- supported, but only in a program with no exceptions:
//     Python's floor semantics are reproduced with `sdiv`/`srem` plus a sign
//     adjustment, and a zero divisor traps exactly as the tagged path does.
//     Where the tagged path would *raise* ZeroDivisionError (the program uses
//     exceptions) division is excluded, because the raise needs the exception
//     state this subset does not touch. `/` is out by construction: its result
//     is a float, never an int.
//   * anything that allocates, calls a builtin, or touches a global -- all of
//     it reaches the runtime, whose ABI is `double` throughout.
//   * any block with an exception handler.

/// A function that can be compiled against `i64`.
pub(crate) struct IntVariant<'ctx> {
    pub(crate) function: FunctionValue<'ctx>,
    /// Parameter count, so a call site can check arity before converting.
    pub(crate) params: usize,
}

/// A callee name as the unit table keys it.
///
/// `CallStatic::func` is bare (`fib_recursive`) where a unit is qualified
/// (`__main__:fib_recursive`), and a name that already carries a `:` came from
/// a module reference and is qualified already. Getting this wrong is silent:
/// every callee simply looks ineligible and no variant is ever built.
fn qualify(unit: &str, callee: &str) -> String {
    if callee.contains(':') {
        return callee.to_owned();
    }
    match unit.split_once(':') {
        Some((module, _)) => format!("{module}:{callee}"),
        None => callee.to_owned(),
    }
}

/// Whether every value this function computes is provably a Python `int`, and
/// every instruction is one the subset below can emit.
///
/// Called before anything is declared, because a variant that cannot be emitted
/// must not be declared: an internal function with no body fails module
/// verification.
fn eligible(
    unit: &str,
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
    callable: &BTreeSet<String>,
    uses_exceptions: bool,
) -> bool {
    // The same exclusions `specialize.rs`'s `refinable` draws, and for the same
    // reasons: a module body is the program, a method is reached by runtime
    // dispatch on its receiver, a generator's arguments go into a frame rather
    // than across a call, and `*args` arrives packed by the caller.
    if func.is_module_body || func.is_generator || func.vararg.is_some() {
        return false;
    }
    if func.param_count == 0 {
        // Nothing to pass as an integer, so nothing to gain.
        return false;
    }

    let is_int = |value: ir::ValueId| tags.tag(value) == ir::tags::Tag::Int;

    for block in &func.blocks {
        // A handler means a raise can land here, and the subset has no
        // exception state.
        if block.handler.is_some() {
            return false;
        }
        for param in &block.params {
            if !is_int(*param) {
                return false;
            }
        }
        for inst in &block.insts {
            let ok = match inst {
                ir::Inst::Const { dst, value } => {
                    matches!(value, ir::Const::Int(_)) && is_int(*dst)
                }
                ir::Inst::LoadLocal { dst, .. } => is_int(*dst),
                ir::Inst::StoreLocal { val, .. } => is_int(*val),
                ir::Inst::Bin { dst, op, lhs, rhs, .. } => {
                    // `//` and `%` divide, and a zero divisor raises in the
                    // tagged path when the program uses exceptions -- a raise
                    // an i64 variant has no state to reproduce, so division is
                    // only eligible where the tagged path would trap. `/` needs
                    // no clause: its result is a float, so `is_int(*dst)` below
                    // excludes it.
                    let divides = matches!(op, BinOp::FloorDiv | BinOp::Mod);
                    (!divides || !uses_exceptions)
                        && matches!(
                            op,
                            BinOp::Add | BinOp::Sub | BinOp::Mul | BinOp::FloorDiv | BinOp::Mod
                        )
                        && is_int(*dst)
                        && is_int(*lhs)
                        && is_int(*rhs)
                }
                // A comparison's result is an `i1` here rather than a tagged
                // bool, so it may only feed a `Branch` -- checked below.
                ir::Inst::Cmp { op, lhs, rhs, .. } => {
                    matches!(
                        op,
                        CmpOp::Eq
                            | CmpOp::Ne
                            | CmpOp::Lt
                            | CmpOp::Le
                            | CmpOp::Gt
                            | CmpOp::Ge
                    ) && is_int(*lhs)
                        && is_int(*rhs)
                }
                ir::Inst::CallStatic { dst, func: callee, args, kwnames } => {
                    kwnames.is_empty()
                        && callable.contains(&qualify(unit, callee))
                        && is_int(*dst)
                        && args.iter().all(|arg| is_int(*arg))
                }
                _ => false,
            };
            if !ok {
                return false;
            }
        }
        match &block.term {
            ir::Terminator::Return(value) => {
                if !is_int(*value) {
                    return false;
                }
            }
            ir::Terminator::Jump { args, .. } => {
                if !args.iter().all(|arg| is_int(*arg)) {
                    return false;
                }
            }
            ir::Terminator::Branch { cond, then_args, else_args, .. } => {
                // The condition is the one value that is not an int: it is a
                // comparison's `i1`. Require it to be defined by a `Cmp` in
                // this same block, which is what keeps `i1`s from having to
                // cross an edge.
                let from_cmp = block.insts.iter().any(
                    |inst| matches!(inst, ir::Inst::Cmp { dst, .. } if dst == cond),
                );
                if !from_cmp
                    || !then_args.iter().all(|arg| is_int(*arg))
                    || !else_args.iter().all(|arg| is_int(*arg))
                {
                    return false;
                }
            }
            _ => return false,
        }
    }
    true
}

/// Which units get a variant, as a fixpoint.
///
/// A fixpoint because eligibility is mutually recursive: `fib` is eligible only
/// if the call it makes to itself is to an eligible function. Starting with
/// every candidate and removing the ones that fail converges, where starting
/// empty and adding would never admit a recursive function at all.
pub(crate) fn plan(program: &ir::Program, uses_exceptions: bool) -> BTreeSet<String> {
    let mut callable: BTreeSet<String> = program
        .units()
        .filter_map(|(name, lowered)| match lowered {
            ir::program::Lowered::Ok { .. } => Some(name.to_owned()),
            _ => None,
        })
        .collect();

    loop {
        let mut removed = false;
        for name in callable.clone() {
            let (Some(func), Some(tags)) = (program.func(&name), program.tags(&name)) else {
                callable.remove(&name);
                removed = true;
                continue;
            };
            if !eligible(&name, func, tags, &callable, uses_exceptions) {
                callable.remove(&name);
                removed = true;
            }
        }
        if !removed {
            break;
        }
    }
    callable
}

/// Declare the variants, so a body can call one that has not been emitted yet.
pub(crate) fn declare<'ctx>(
    context: &'ctx Context,
    module: &Module<'ctx>,
    program: &ir::Program,
    names: &BTreeSet<String>,
) -> StdHashMap<String, IntVariant<'ctx>> {
    let i64_type = context.i64_type();
    let mut declared = StdHashMap::new();
    for name in names {
        let Some(func) = program.func(name) else {
            continue;
        };
        let params: Vec<inkwell::types::BasicMetadataTypeEnum> =
            (0..func.param_count).map(|_| i64_type.into()).collect();
        let function = module.add_function(
            &format!("py_fn_{}_i64", sanitize_ident(name)),
            i64_type.fn_type(&params, false),
            None,
        );
        function.set_linkage(Linkage::Internal);
        declared.insert(
            name.clone(),
            IntVariant { function, params: func.param_count },
        );
    }
    declared
}

/// Emit one variant's body.
pub(crate) fn emit<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    func: &ir::Func,
    integer_ops: &HashSet<usize>,
) -> Result<(), String> {
    let variant = state
        .int_functions
        .get(name)
        .ok_or_else(|| format!("no i64 variant declared for {name}"))?
        .function;
    let i64_type = state.context.i64_type();

    // The entry block first: LLVM takes a function's *first* block as its
    // entry, and an entry block may have no predecessors. Appending the IR's
    // blocks ahead of it made block 0 the entry and the back edge of any loop
    // its predecessor, which fails verification with "Entry block to function
    // must not have predecessors".
    let entry = state.context.append_basic_block(variant, "i64_entry");
    let blocks: Vec<BasicBlock<'ctx>> = (0..func.blocks.len())
        .map(|index| {
            state
                .context
                .append_basic_block(variant, &format!("i64_bb{index}"))
        })
        .collect();
    state.builder.position_at_end(entry);

    // Locals are allocas, as on the tagged path, so mem2reg can promote them.
    let slots: Vec<PointerValue<'ctx>> = (0..func.locals.len())
        .map(|index| {
            state
                .builder
                .build_alloca(i64_type, &format!("i64_local{index}"))
                .map_err(builder_error)
        })
        .collect::<Result<_, _>>()?;
    for slot in &slots {
        state
            .builder
            .build_store(*slot, i64_type.const_zero())
            .map_err(builder_error)?;
    }
    for index in 0..func.param_count {
        let param = variant
            .get_nth_param(index as u32)
            .ok_or_else(|| format!("{name} is missing i64 parameter {index}"))?
            .into_int_value();
        state
            .builder
            .build_store(slots[index], param)
            .map_err(builder_error)?;
    }
    state
        .builder
        .build_unconditional_branch(blocks[0])
        .map_err(builder_error)?;

    // A phi per block parameter, filled in from each edge afterwards.
    let mut phis: Vec<Vec<inkwell::values::PhiValue<'ctx>>> = Vec::new();
    for (index, block) in func.blocks.iter().enumerate() {
        state.builder.position_at_end(blocks[index]);
        let mut row = Vec::new();
        for param in &block.params {
            row.push(
                state
                    .builder
                    .build_phi(i64_type, &format!("i64_phi{}", param.0))
                    .map_err(builder_error)?,
            );
        }
        phis.push(row);
    }

    let mut values: StdHashMap<ir::ValueId, IntValue<'ctx>> = StdHashMap::new();
    let mut conditions: StdHashMap<ir::ValueId, IntValue<'ctx>> = StdHashMap::new();
    for (index, block) in func.blocks.iter().enumerate() {
        for (slot, param) in block.params.iter().enumerate() {
            values.insert(*param, phis[index][slot].as_basic_value().into_int_value());
        }
    }

    for (index, block) in func.blocks.iter().enumerate() {
        state.builder.position_at_end(blocks[index]);
        // Past the phis, which were appended first.
        for inst in &block.insts {
            match inst {
                ir::Inst::Const { dst, value } => {
                    let ir::Const::Int(number) = value else {
                        return Err(format!("{name}: non-int constant in an i64 variant"));
                    };
                    values.insert(*dst, i64_type.const_int(*number as u64, true));
                }
                ir::Inst::LoadLocal { dst, local } => {
                    let loaded = state
                        .builder
                        .build_load(i64_type, slots[local.0 as usize], "i64_load")
                        .map_err(builder_error)?
                        .into_int_value();
                    values.insert(*dst, loaded);
                }
                ir::Inst::StoreLocal { local, val } => {
                    let value = lookup_int(&values, *val, name)?;
                    state
                        .builder
                        .build_store(slots[local.0 as usize], value)
                        .map_err(builder_error)?;
                }
                ir::Inst::Bin { dst, op, lhs, rhs, offset } => {
                    let left = lookup_int(&values, *lhs, name)?;
                    let right = lookup_int(&values, *rhs, name)?;
                    let out = match op {
                        BinOp::Add => state.builder.build_int_add(left, right, "i64_add"),
                        BinOp::Sub => state.builder.build_int_sub(left, right, "i64_sub"),
                        BinOp::Mul => state.builder.build_int_mul(left, right, "i64_mul"),
                        // Python's floor division and modulo. `sdiv`/`srem`
                        // truncate toward zero; Python floors, so when the
                        // operands' signs differ and the remainder is nonzero,
                        // the result is bumped by one. A zero divisor traps
                        // with the tagged path's message -- the one correct
                        // answer, because a variant containing division is only
                        // built when the program has no exceptions.
                        BinOp::FloorDiv | BinOp::Mod => {
                            emit_zero_divisor_trap_i64(state, variant, right, *op)?;
                            let truncated = match op {
                                BinOp::FloorDiv => state
                                    .builder
                                    .build_int_signed_div(left, right, "i64_sdiv"),
                                _ => state
                                    .builder
                                    .build_int_signed_rem(left, right, "i64_srem"),
                            }
                            .map_err(builder_error)?;
                            let remainder = state
                                .builder
                                .build_int_signed_rem(left, right, "i64_srem")
                                .map_err(builder_error)?;
                            let nonzero = state
                                .builder
                                .build_int_compare(
                                    inkwell::IntPredicate::NE,
                                    remainder,
                                    i64_type.const_zero(),
                                    "i64_mod_nonzero",
                                )
                                .map_err(builder_error)?;
                            let rem_negative = state
                                .builder
                                .build_int_compare(
                                    inkwell::IntPredicate::SLT,
                                    remainder,
                                    i64_type.const_zero(),
                                    "i64_mod_rem_neg",
                                )
                                .map_err(builder_error)?;
                            let rhs_negative = state
                                .builder
                                .build_int_compare(
                                    inkwell::IntPredicate::SLT,
                                    right,
                                    i64_type.const_zero(),
                                    "i64_mod_rhs_neg",
                                )
                                .map_err(builder_error)?;
                            let signs_differ = state
                                .builder
                                .build_xor(rem_negative, rhs_negative, "i64_mod_signs_differ")
                                .map_err(builder_error)?;
                            let adjust = state
                                .builder
                                .build_and(nonzero, signs_differ, "i64_mod_adjust")
                                .map_err(builder_error)?;
                            match op {
                                // `a // b`: one less than the truncated
                                // quotient when it rounded the wrong way.
                                BinOp::FloorDiv => {
                                    let one_down = state
                                        .builder
                                        .build_int_sub(
                                            truncated,
                                            i64_type.const_int(1, false),
                                            "i64_floor_adj",
                                        )
                                        .map_err(builder_error)?;
                                    state
                                        .builder
                                        .build_select(adjust, one_down, truncated, "i64_floor")
                                        .map(|value| value.into_int_value())
                                }
                                // `a % b`: the remainder takes the divisor's
                                // sign, so add the divisor back when it is
                                // wrong.
                                _ => {
                                    let bumped = state
                                        .builder
                                        .build_int_add(remainder, right, "i64_mod_adj")
                                        .map_err(builder_error)?;
                                    state
                                        .builder
                                        .build_select(adjust, bumped, remainder, "i64_mod")
                                        .map(|value| value.into_int_value())
                                }
                            }
                        }
                        other => {
                            return Err(format!("{name}: {other:?} is not in the i64 subset"))
                        }
                    }
                    .map_err(builder_error)?;
                    // The 2^53 boundary does **not** move to 2^63 just because
                    // the value now fits one. pyib traps where a double stops
                    // representing every integer exactly, and
                    // `tests/fuzz_int_overflow.py` pins that behaviour; letting
                    // an i64 variant run further would be a behaviour change
                    // disguised as an optimisation.
                    if integer_ops.contains(offset) {
                        emit_range_trap(state, variant, out)?;
                    }
                    values.insert(*dst, out);
                }
                ir::Inst::Cmp { dst, op, lhs, rhs } => {
                    let left = lookup_int(&values, *lhs, name)?;
                    let right = lookup_int(&values, *rhs, name)?;
                    let predicate = match op {
                        CmpOp::Eq => inkwell::IntPredicate::EQ,
                        CmpOp::Ne => inkwell::IntPredicate::NE,
                        CmpOp::Lt => inkwell::IntPredicate::SLT,
                        CmpOp::Le => inkwell::IntPredicate::SLE,
                        CmpOp::Gt => inkwell::IntPredicate::SGT,
                        CmpOp::Ge => inkwell::IntPredicate::SGE,
                        other => {
                            return Err(format!("{name}: {other:?} is not in the i64 subset"))
                        }
                    };
                    let out = state
                        .builder
                        .build_int_compare(predicate, left, right, "i64_cmp")
                        .map_err(builder_error)?;
                    conditions.insert(*dst, out);
                }
                ir::Inst::CallStatic { dst, func: callee, args, .. } => {
                    let target = state
                        .int_functions
                        .get(&qualify(name, callee))
                        .ok_or_else(|| format!("{name}: no i64 variant for '{callee}'"))?
                        .function;
                    let arguments: Vec<inkwell::values::BasicMetadataValueEnum> = args
                        .iter()
                        .map(|arg| lookup_int(&values, *arg, name).map(Into::into))
                        .collect::<Result<_, _>>()?;
                    let out = state
                        .builder
                        .build_call(target, &arguments, "i64_call")
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| format!("{name}: i64 call returned void"))?
                        .into_int_value();
                    values.insert(*dst, out);
                }
                other => return Err(format!("{name}: {other:?} is not in the i64 subset")),
            }
        }

        match &block.term {
            ir::Terminator::Return(value) => {
                let out = lookup_int(&values, *value, name)?;
                state.builder.build_return(Some(&out)).map_err(builder_error)?;
            }
            ir::Terminator::Jump { target, .. } => {
                state
                    .builder
                    .build_unconditional_branch(blocks[target.0 as usize])
                    .map_err(builder_error)?;
            }
            ir::Terminator::Branch { cond, then_block, else_block, .. } => {
                let condition = conditions
                    .get(cond)
                    .copied()
                    .ok_or_else(|| format!("{name}: branch condition is not a comparison"))?;
                state
                    .builder
                    .build_conditional_branch(
                        condition,
                        blocks[then_block.0 as usize],
                        blocks[else_block.0 as usize],
                    )
                    .map_err(builder_error)?;
            }
            other => return Err(format!("{name}: {other:?} is not in the i64 subset")),
        }
    }

    // Wire the phis, now that every block's values exist.
    for (index, block) in func.blocks.iter().enumerate() {
        let edges: Vec<(ir::BlockId, &Vec<ir::ValueId>)> = match &block.term {
            ir::Terminator::Jump { target, args } => vec![(*target, args)],
            ir::Terminator::Branch { then_block, then_args, else_block, else_args, .. } => {
                vec![(*then_block, then_args), (*else_block, else_args)]
            }
            _ => Vec::new(),
        };
        for (target, args) in edges {
            for (slot, arg) in args.iter().enumerate() {
                let value = lookup_int(&values, *arg, name)?;
                phis[target.0 as usize][slot].add_incoming(&[(&value, blocks[index])]);
            }
        }
    }
    Ok(())
}

fn lookup_int<'ctx>(
    values: &StdHashMap<ir::ValueId, IntValue<'ctx>>,
    id: ir::ValueId,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    values
        .get(&id)
        .copied()
        .ok_or_else(|| format!("{name}: i64 value {id} was never defined"))
}

/// Trap on a zero divisor, matching the tagged path's behaviour without
/// exceptions (`emit_zero_division_trap`): the same check and the same message,
/// because a variant containing division is only built when the program has no
/// exceptions -- see `eligible`.
fn emit_zero_divisor_trap_i64<'ctx>(
    state: &mut CompilerState<'ctx>,
    function: FunctionValue<'ctx>,
    divisor: IntValue<'ctx>,
    op: BinOp,
) -> Result<(), String> {
    let i64_type = state.context.i64_type();
    let is_zero = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            divisor,
            i64_type.const_zero(),
            "i64_div_zero",
        )
        .map_err(builder_error)?;
    let trap_bb = state.context.append_basic_block(function, "i64_div_zero_trap");
    let ok_bb = state.context.append_basic_block(function, "i64_div_zero_ok");
    state
        .builder
        .build_conditional_branch(is_zero, trap_bb, ok_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(trap_bb);
    let symbol = match op {
        BinOp::Mod => "%",
        _ => "//",
    };
    emit_trap(state, &format!("pyib: {}", zero_division_message(symbol)))?;
    state.builder.position_at_end(ok_bb);
    Ok(())
}

/// Trap when an integer leaves the range a double represents exactly.
///
/// The same boundary and the same message as `emit_integer_range_check` on the
/// tagged path -- see the note at the call site for why it does not widen.
fn emit_range_trap<'ctx>(
    state: &mut CompilerState<'ctx>,
    function: FunctionValue<'ctx>,
    value: IntValue<'ctx>,
) -> Result<(), String> {
    let i64_type = state.context.i64_type();
    let limit = i64_type.const_int(1 << 53, false);
    let negative_limit = state
        .builder
        .build_int_neg(limit, "i64_range_low")
        .map_err(builder_error)?;
    let above = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGT, value, limit, "i64_above")
        .map_err(builder_error)?;
    let below = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SLT, value, negative_limit, "i64_below")
        .map_err(builder_error)?;
    let out_of_range = state
        .builder
        .build_or(above, below, "i64_out_of_range")
        .map_err(builder_error)?;
    let trap_bb = state.context.append_basic_block(function, "i64_range_trap");
    let ok_bb = state.context.append_basic_block(function, "i64_range_ok");
    state
        .builder
        .build_conditional_branch(out_of_range, trap_bb, ok_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(trap_bb);
    emit_trap(
        state,
        "pyib: integer arithmetic exceeded 2**53, where a float stops representing every integer exactly",
    )?;
    state.builder.position_at_end(ok_bb);
    Ok(())
}
