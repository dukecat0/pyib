use super::*;

/// Resolve `source.name`, where `source` is a module a `LOAD_ATTR` reached
/// through a module reference.
///
/// The same order `emit_load_attr` resolves in, and it has to be the same: a
/// submodule first (`os.path`, `pkg.sub`), then a member of a *local* module
/// through the alias map, then a member of a builtin one from the registry. A
/// member the two paths would answer differently is a program that compiles two
/// ways.
pub(super) fn lower_module_member(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: BlockId,
    source: &str,
    name: &str,
) -> Result<(), LowerError> {
    // `pkg.sub.thing`: `import pkg.sub` binds only `pkg`, so the submodule is
    // reached by attribute access. Leave a fresh marker and let the next load
    // resolve the member, which is how `os.path.join` chains too.
    let nested = format!("{source}.{name}");
    if lowering.last_callee() == Some(&Callee::BuildClass)
        && matches!(nested.as_str(), "threading.local" | "_thread._local")
    {
        let dst = lowering.func.new_value();
        lowering.func.block_mut(block).insts.push(Inst::Const { dst, value: Const::Int(0) });
        lowering.push(dst);
        return Ok(());
    }
    if lowering.symbols.is_module(&nested) {
        lowering.push_callee(Callee::ModuleRef(nested));
        return Ok(());
    }

    // Through `resolve`, not a bare qualification: the member may be one the
    // module imported rather than defined, and reading `pkg.f` where `pkg` did
    // `from .impl import f` has to follow that alias.
    // A member that *is* the callable consumes the `PUSH_NULL` marker under the
    // module reference, the way any resolving load does. Leaving it stranded
    // made the enclosing call pop it instead of its own callee, so
    // `print(os.getenv("HOME"))` refused for an indirect call it does not have.
    // A member that is only a *value* leaves the marker alone -- the call it
    // heads is genuinely indirect, and that is what the refusal is for.
    //
    // Only for a plain attribute load. A method-form load (`LOAD_METHOD`, or
    // `LOAD_ATTR` with bit 0 set) supplies its own NULL slot, so a marker
    // under it belongs to an enclosing call: `nn.ReLU()(x)` is
    // `PUSH_NULL; LOAD nn; LOAD_METHOD ReLU; CALL 0; LOAD x; CALL 1`, and
    // taking the marker there left the outer call without its callee.
    let method_form = instruction.opname == "LOAD_METHOD"
        || instruction.arg.is_some_and(|arg| arg & 1 == 1);
    let take_marker = |lowering: &mut Lowering<'_>| {
        if !method_form && lowering.last_callee() == Some(&Callee::Unresolved) {
            lowering.callees.pop();
        }
    };

    let qualified = lowering.symbols.resolve(source, name);
    let bare = qualified.rsplit(':').next().unwrap_or(name).to_owned();
    if lowering.functions.contains(&bare) && lowering.symbols.names_unit(&qualified) {
        take_marker(lowering);
        lowering.push_callee(Callee::Static(qualified));
        return Ok(());
    }
    if lowering.symbols.is_class(&qualified) && !lowering.symbols.is_module_global(&qualified) {
        let in_call = method_form || lowering.pending_call_here();
        if !in_call {
            let dst = lowering.func.new_value();
            if lowering.symbols.is_exception_class(source, name) {
                lowering.func.block_mut(block).insts.push(Inst::ExcClass {
                    dst,
                    name: qualified,
                });
            } else {
                lowering.func.block_mut(block).insts.push(Inst::ClassRef {
                    dst,
                    name: qualified,
                });
            }
            lowering.push(dst);
            return Ok(());
        }
        take_marker(lowering);
        lowering.push_callee(Callee::Class(qualified));
        return Ok(());
    }
    if lowering.symbols.is_module_global(&qualified) {
        let dst = lowering.func.new_value();
        lowering
            .func
            .block_mut(block)
            .insts
            .push(Inst::LoadGlobal { dst, name: qualified.clone() });
        if lowering.symbols.is_class(&qualified) {
            lowering.func.block_mut(block).insts.push(Inst::CheckBound { val: dst, name: qualified });
        }
        lowering.push(dst);
        if method_form {
            lowering.push_callee(Callee::Unresolved);
        }
        return Ok(());
    }
    match lowering.symbols.builtin_member(&nested) {
        // A callable resolves at its load site, exactly as `print` does.
        Some(MemberShape::Callable(_)) => {
            let in_call = method_form || lowering.pending_call_here();
            let identity = match nested.as_str() {
                "collections.OrderedDict" => Some(crate::ir::builtin_types::BuiltinType::OrderedDict),
                "collections.defaultdict" => Some(crate::ir::builtin_types::BuiltinType::DefaultDict),
                "collections.Counter" => Some(crate::ir::builtin_types::BuiltinType::Counter),
                _ => None,
            };
            if let (false, Some(ty)) = (in_call, identity) {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::ClassRef { dst, name: ty.reference() });
                lowering.push(dst);
                return Ok(());
            }
            take_marker(lowering);
            lowering.push_callee(Callee::Stdlib(nested));
            Ok(())
        }
        Some(MemberShape::Value(tag)) => {
            // 3.13+ normalizes LOAD_ATTR/PUSH_NULL into the method bit.
            // A callable value still needs its own indirect-call marker.
            if instruction.opname == "LOAD_METHOD" || instruction.arg.is_some_and(|arg| arg & 1 == 1) {
                lowering.push_callee(Callee::Unresolved);
            }
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::ModuleMember {
                dst,
                qualified: nested,
                tag,
            });
            lowering.push(dst);
            Ok(())
        }
        // Everything the registry does not carry, including a member of a
        // module pyib could not build. The emitter reports the same thing, and
        // reports it better -- it knows whether the module exists.
        None => Err(lowering.refuse(
            Some(instruction),
            format!("module '{source}' has no member '{name}' this can resolve"),
        )),
    }
}


/// The table entry a handler block at `offset` is the target of.
///
/// Two entries can name one target -- a `try` and its own cleanup often do --
/// and the pad they share is the same either way, because no target in any table
/// measured is named at two depths.
pub(super) fn handler_entry(unit: &CodeUnit, offset: usize) -> Option<&ExceptionEntry> {
    unit.exception_table.iter().find(|entry| entry.target == offset)
}

/// Record where a raise in `block` lands, with the operand-stack values the
/// entry's `depth` says the handler inherits.
///
/// Called at every raising instruction rather than only the first, so that the
/// second one can be *checked*: `PUSH_EXC_INFO` replaces the bottom slot a
/// `depth 1` cleanup entry inherits, and a block whose two halves handed over
/// different values would need splitting there. Measured over `tests/` it never
/// happens -- every `PUSH_EXC_INFO` sits at the top of a handler block, before
/// anything that can raise -- so this refuses rather than splits, and the
/// refusal is the signal that a program finally needs it.
pub(super) fn set_handler(
    lowering: &mut Lowering<'_>,
    block: BlockId,
    entry: &ExceptionEntry,
    stack: &[ValueId],
    offset_to_block: &HashMap<usize, BlockId>,
    at: Option<&PyInstruction>,
) -> Result<(), LowerError> {
    // `entry.depth` counts *CPython's* stack slots, and this stack is shallower
    // wherever a call is pending: the `NULL` marker and the callable ride the
    // callee stack here rather than the value stack. An inlined comprehension
    // inside a call is the shape that reaches it -- `print([f(n) for n in ns])`
    // has a `depth 4` entry over an IR stack two deep, with the `print` pending
    // on the callee stack for the other two. `cpython_slots` recovers the count
    // CPython would have had.
    let pending: usize = lowering
        .callees
        .iter()
        .map(|pending| pending.callee.cpython_slots())
        .sum();
    // The model is genuinely too short: even counting the pending callees there
    // is nothing to hand the handler. Keep refusing -- this is what the refusal
    // is for, and nothing here can change it.
    if stack.len() + pending < entry.depth {
        return Err(lowering.refuse(
            at,
            "a handler's depth counts stack slots the IR does not have \
             (a comprehension inside a call)",
        ));
    }
    let Some(target) = offset_to_block.get(&entry.target).copied() else {
        return Err(lowering.refuse(at, "an exception handler target is not a block leader"));
    };
    // Map CPython's depth onto this stack. Each pending callee recorded its
    // height at push, so the number of CPython slots below IR index `k` is
    // exact -- including the case where a callee sits *above* some values
    // (`[x, f(y)]` pushes a value, then NULL and `f`). `None` means `depth`
    // landed inside a pending callee's own slots, which no `k` can own.
    let Some(k) = ir_index_for_depth(stack.len(), &lowering.callees, entry.depth) else {
        return Err(lowering.refuse(
            at,
            "a handler's depth falls inside a pending call's own stack slots",
        ));
    };
    let args = stack[..k].to_vec();
    // The calls pending beneath the handler's depth go to the handler with
    // the values (`lower_raise` does the same for an explicit raise).
    let inherited: Vec<PendingCallee> =
        lowering.callees.iter().filter(|callee| callee.value_height < k).cloned().collect();
    match &lowering.entry_callees[target.0 as usize] {
        Some(existing) if existing != &inherited => {
            return Err(lowering.refuse(at, "a handler is entered with two different pending calls"));
        }
        Some(_) => {}
        None => lowering.entry_callees[target.0 as usize] = Some(inherited),
    }
    match &lowering.func.block(block).handler {
        Some(existing) if existing.args != args => {
            Err(lowering.refuse(at, "the values this block hands its handler change mid-block"))
        }
        Some(_) => Ok(()),
        None => {
            // The handler's parameter list is fixed by whichever covered block
            // reaches it first; every one computes the same `k`, so the rest
            // agree. `entry_params` is what `lower_block` reads when it lowers
            // the handler block, so it has to be seeded here rather than at the
            // table (whose `depth` is CPython's count, not `k`).
            let target_index = target.0 as usize;
            if lowering.entry_params[target_index].is_none() {
                let params: Vec<ValueId> = (0..args.len()).map(|_| lowering.func.new_value()).collect();
                lowering.entry_params[target_index] = Some(params);
            }
            lowering.func.block_mut(block).handler = Some(Handler { block: target, args });
            Ok(())
        }
    }
}

pub(super) fn lower_block(
    lowering: &mut Lowering<'_>,
    run: &[PyInstruction],
    mut block: BlockId,
    offset_to_block: &HashMap<usize, BlockId>,
    next_run: Option<&Vec<PyInstruction>>,
) -> Result<(), LowerError> {
    // A handler block starts where the landing pad left off: the values the
    // table says it inherits are already its parameters, and on top of them go
    // the slot a `lasti` entry reserves and the exception itself.
    //
    // The `lasti` slot holds the offset CPython would resume at, which pyib has
    // no use for -- but the handler's bytecode counts stack positions, so the
    // slot has to be there. A constant costs nothing and keeps `lasti` out of
    // the IR types entirely.
    if let Some(entry) = handler_entry(lowering.unit, run[0].offset) {
        let lasti = entry.lasti;
        // `Catch` is emitted first because it is the pad's body and the verifier
        // wants it at the top; the slot below it is pushed first, because that
        // is where the *stack* wants it. Instruction order and stack order are
        // independent here, which is one of the things SSA buys.
        let caught = lowering.func.new_value();
        lowering.func.block_mut(block).insts.push(Inst::Catch { dst: caught });
        if lasti {
            let slot = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Const {
                dst: slot,
                value: Const::None,
            });
            lowering.push(slot);
        }
        lowering.push(caught);
    }

    // Where a raise in this block lands, and what it hands over. The arguments
    // are read at the first instruction that can raise, because the edge can be
    // taken there -- anything defined later is not available at the transfer.
    let mut covering = covering_entry(&lowering.unit.exception_table, run[0].offset).cloned();
    let mut initial = lowering.stack.clone();

    for (index, instruction) in run.iter().enumerate() {
        let opname = instruction.opname.as_str();
        let is_last = index + 1 == run.len();

        if instruction.opname == "CALL_INTRINSIC_1"
            && instruction.argrepr.trim() == "INTRINSIC_STOPITERATION_ERROR"
        {
            // The generator's outer handler reraises ordinary errors. Only
            // StopIteration (including subclasses) becomes RuntimeError.
            let exc = lowering.pop(instruction)?;
            let cls = lowering.func.new_value();
            let matched = lowering.func.new_value();
            lowering.func.block_mut(block).insts.extend([
                Inst::ExcClass { dst: cls, name: "$builtins:StopIteration".into() },
                Inst::ExcMatches { dst: matched, exc, cls },
            ]);
            let convert = lowering.func.new_block(instruction.offset);
            let propagate = lowering.func.new_block(instruction.offset);
            let original = lowering.func.new_value();
            let ordinary = lowering.func.new_value();
            lowering.func.block_mut(convert).params.push(original);
            lowering.func.block_mut(propagate).params.push(ordinary);
            let runtime = lowering.func.new_value();
            let message = lowering.func.new_value();
            let replacement = lowering.func.new_value();
            lowering.func.block_mut(convert).insts.extend([
                Inst::ExcClass { dst: runtime, name: "$builtins:RuntimeError".into() },
                Inst::Const { dst: message, value: Const::Str("generator raised StopIteration".into()) },
                Inst::MakeExc { dst: replacement, cls: runtime, args: vec![message] },
                Inst::SetCause { exc: replacement, cause: original },
                Inst::Raise { exc: replacement },
            ]);
            lowering.func.block_mut(convert).term = Terminator::Propagate;
            lowering.func.block_mut(propagate).insts.push(Inst::Raise { exc: ordinary });
            lowering.func.block_mut(propagate).term = Terminator::Propagate;
            lowering.func.block_mut(block).term = Terminator::Branch {
                cond: matched, then_block: convert, then_args: vec![exc],
                else_block: propagate, else_args: vec![exc],
            };
            return Ok(());
        }

        if opname == "END_ASYNC_FOR" {
            // Async-for exception handler: swallow StopAsyncIteration and exit
            // the loop (popping aiter); reraise every other exception.
            let exc = lowering.pop(instruction)?;
            let _aiter = lowering.pop(instruction)?;
            let cls = lowering.func.new_value();
            let matched = lowering.func.new_value();
            lowering.func.block_mut(block).insts.extend([
                Inst::ExcClass { dst: cls, name: "$builtins:StopAsyncIteration".into() },
                Inst::ExcMatches { dst: matched, exc, cls },
            ]);
            let done_bb = lowering.func.new_block(instruction.offset);
            let propagate_bb = lowering.func.new_block(instruction.offset);
            let ordinary = lowering.func.new_value();
            lowering.func.block_mut(propagate_bb).params.push(ordinary);
            lowering.func.block_mut(propagate_bb).insts.push(Inst::Raise { exc: ordinary });
            let mut then_args = Vec::with_capacity(lowering.stack.len());
            let mut done_stack = Vec::with_capacity(lowering.stack.len());
            for &val in &lowering.stack {
                let param = lowering.func.new_value();
                lowering.func.block_mut(done_bb).params.push(param);
                then_args.push(val);
                done_stack.push(param);
            }
            let mut else_args = vec![exc];
            if let Some(entry) = &covering {
                let pending: usize = lowering
                    .callees
                    .iter()
                    .map(|pending| pending.callee.cpython_slots())
                    .sum();
                if lowering.stack.len() + pending < entry.depth {
                    return Err(lowering.refuse(Some(instruction), "END_ASYNC_FOR leaves fewer values than the handler inherits"));
                }
                let Some(target) = offset_to_block.get(&entry.target).copied() else {
                    return Err(lowering.refuse(Some(instruction), "an exception handler target is not a block leader"));
                };
                let Some(k) = ir_index_for_depth(lowering.stack.len(), &lowering.callees, entry.depth) else {
                    return Err(lowering.refuse(
                        Some(instruction),
                        "END_ASYNC_FOR transfers to a handler whose depth falls inside a pending call",
                    ));
                };
                let args = lowering.stack[..k].to_vec();
                let mut prop_args = Vec::with_capacity(args.len());
                for &val in &args {
                    let param = lowering.func.new_value();
                    lowering.func.block_mut(propagate_bb).params.push(param);
                    else_args.push(val);
                    prop_args.push(param);
                }
                let saved = lowering.callees.clone();
                lowering.callees.retain(|callee| callee.value_height < k);
                let result = lowering.edge(target, &prop_args, Some(instruction));
                lowering.callees = saved;
                result?;
                lowering.func.block_mut(propagate_bb).term = Terminator::Jump { target, args: prop_args };
            } else {
                lowering.func.block_mut(propagate_bb).term = Terminator::Propagate;
            }
            lowering.func.block_mut(block).term = Terminator::Branch {
                cond: matched,
                then_block: done_bb,
                then_args,
                else_block: propagate_bb,
                else_args,
            };
            block = done_bb;
            lowering.stack = done_stack;
            covering = run
                .get(index + 1)
                .and_then(|next| covering_entry(&lowering.unit.exception_table, next.offset).cloned());
            initial = lowering.stack.clone();
            continue;
        }

        if opname == "WITH_EXCEPT_START"
            && run.get(index + 1).is_some_and(|next| next.opname == "GET_AWAITABLE")
        {
            let depth = lowering.stack.len();
            let below = instruction.arg.filter(|&arg| arg > 0).map_or(4, |arg| arg as usize);
            let dst = if depth >= below {
                let (manager, exc) = (lowering.stack[depth - below], lowering.stack[depth - 1]);
                exit_async_context(lowering, block, manager, exc)
            } else {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst,
                    value: Const::Bool(false),
                });
                dst
            };
            lowering.push(dst);
            continue;
        }

        // A trap does not fall through, so the remaining run is unreachable.
        if let Some(reason) = trap_reason(instruction) {
            lowering.func.block_mut(block).term = Terminator::Trap(reason.to_owned());
            return Ok(());
        }

        if is_conditional_jump(opname)
            || is_unconditional_jump(opname)
            || is_iteration_step(opname)
            || is_return(opname)
            || is_raise(opname)
            || is_suspend(opname)
        {
            if !is_last {
                return Err(lowering.refuse(Some(instruction), "a terminator mid-block"));
            }
            if lowering.pending_kwnames.is_some() {
                return Err(lowering.refuse(Some(instruction), "KW_NAMES with no call after it"));
            }
            if let Some(entry) = &covering {
                if lowering.func.block(block).handler.is_none() {
                    set_handler(lowering, block, entry, &initial, offset_to_block, Some(instruction))?;
                }
            }
            lower_terminator(lowering, instruction, block, offset_to_block, next_run)?;
            return Ok(());
        }

        let before = lowering.stack.clone();
        let emitted = lowering.func.block(block).insts.len();
        lower_inst(lowering, instruction, block)?;
        if let Some(entry) = &covering {
            let raises = lowering.func.block(block).insts[emitted..]
                .iter()
                .any(Inst::can_raise);
            if raises {
                set_handler(lowering, block, entry, &before, offset_to_block, Some(instruction))?;
            }
        }
    }

    if lowering.pending_kwnames.is_some() {
        return Err(lowering.refuse(run.last(), "KW_NAMES with no call after it"));
    }
    if let Some(entry) = &covering {
        if lowering.func.block(block).handler.is_none() {
            set_handler(lowering, block, entry, &initial, offset_to_block, run.last())?;
        }
    }
    // Fell off the end of the run: control continues into the next block, and
    // whatever is still on the stack goes with it as edge arguments.
    let Some(next) = next_run else {
        return Err(lowering.refuse(run.last(), "the last block does not end in a terminator"));
    };
    let target = *offset_to_block
        .get(&next[0].offset)
        .expect("every run starts at a leader");
    let args = lowering.stack.clone();
    lowering.edge(target, &args, run.last())?;
    lowering.func.block_mut(block).term = Terminator::Jump { target, args };
    Ok(())
}

/// `RAISE_VARARGS` and `RERAISE`: put an exception in flight, then transfer.
///
/// The transfer is an ordinary `Jump` into the enclosing handler, with the same
/// arguments an implicit raise there would carry -- so the explicit and the
/// implicit path enter the handler identically, and `Catch` at the top does not
/// have to know which one arrived. With no enclosing handler it is `Propagate`.
pub(super) fn lower_raise(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: BlockId,
    offset_to_block: &HashMap<usize, BlockId>,
) -> Result<(), LowerError> {
    // A message-less `assert` raises the class `LOAD_ASSERTION_ERROR` pushed
    // without ever calling it, leaving its marker for this raise to drop.
    if lowering.last_callee() == Some(&Callee::AssertionError) {
        lowering.callees.pop();
    }
    let argc = match instruction.opname.as_str() {
        // RERAISE consumes the exception on top of the stack. Its operand
        // selects the saved instruction offset, which pyib does not use.
        "RERAISE" => 1,
        _ => instruction.arg.unwrap_or(0),
    };
    match argc {
        0 => lowering.func.block_mut(block).insts.push(Inst::Reraise),
        1 | 2 => {
            // `raise X from Y` leaves the cause on top.
            let cause = if argc == 2 { Some(lowering.pop(instruction)?) } else { None };
            let exc = lowering.pop(instruction)?;
            if let Some(cause) = cause {
                lowering.func.block_mut(block).insts.push(Inst::SetCause { exc, cause });
            }
            lowering.func.block_mut(block).insts.push(Inst::Raise { exc });
        }
        other => {
            return Err(lowering.refuse(
                Some(instruction),
                format!("RAISE_VARARGS with {other} operands"),
            ));
        }
    }

    let covering = covering_entry(&lowering.unit.exception_table, instruction.offset).cloned();
    let Some(entry) = covering else {
        lowering.func.block_mut(block).term = Terminator::Propagate;
        return Ok(());
    };
    let pending: usize = lowering
        .callees
        .iter()
        .map(|pending| pending.callee.cpython_slots())
        .sum();
    if lowering.stack.len() + pending < entry.depth {
        return Err(lowering.refuse(Some(instruction), "a raise leaves fewer values than the handler inherits"));
    }
    let Some(target) = offset_to_block.get(&entry.target).copied() else {
        return Err(lowering.refuse(Some(instruction), "an exception handler target is not a block leader"));
    };
    let Some(k) = ir_index_for_depth(lowering.stack.len(), &lowering.callees, entry.depth) else {
        return Err(lowering.refuse(
            Some(instruction),
            "a raise transfers to a handler whose depth falls inside a pending call",
        ));
    };
    let args = lowering.stack[..k].to_vec();
    // The handler inherits the calls pending beneath its depth -- a `with`
    // block's `ContextExit` -- and none of those above it, which unwinding
    // abandons along with their values.
    let pending = lowering.callees.clone();
    lowering.callees.retain(|callee| callee.value_height < k);
    let result = lowering.edge(target, &args, Some(instruction));
    lowering.callees = pending;
    result?;
    lowering.func.block_mut(block).term = Terminator::Jump { target, args };
    Ok(())
}

pub(super) fn lower_terminator(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: BlockId,
    offset_to_block: &HashMap<usize, BlockId>,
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

    if let Some(reason) = trap_reason(instruction) {
        lowering.func.block_mut(block).term = Terminator::Trap(reason.to_owned());
        return Ok(());
    }

    // Suspend. What is left on the stack after the yielded value is what has to
    // survive the suspension, and it goes on the resume edge for `degen` to turn
    // into spills -- nothing travels through a return.
    //
    // The value a `send()` delivers does not travel across the suspension --
    // it is written by the step that resumes it -- so it is pushed here as a
    // `SentValue` and `degen` re-materialises it at the top of the resume
    // block instead of spilling it. It stays a resume argument because the
    // *stack* has to have it: CPython's `yield` leaves it where the expression
    // was, and the `POP_TOP` after a bare `yield` is what removes it.
    if is_suspend(opname) {
        let value = lowering.pop(instruction)?;
        let Some(next) = next_run else {
            return Err(lowering.refuse(Some(instruction), "a yield ends the unit"));
        };
        let resume = *offset_to_block
            .get(&next[0].offset)
            .expect("every run starts at a leader");
        let sent = lowering.func.new_value();
        lowering
            .func
            .block_mut(block)
            .insts
            .push(Inst::SentValue { dst: sent });
        let mut resume_args = lowering.stack.clone();
        resume_args.push(sent);
        lowering.edge(resume, &resume_args, Some(instruction))?;
        lowering.func.block_mut(block).term = Terminator::Yield {
            value,
            resume,
            resume_args,
        };
        return Ok(());
    }

    if is_raise(opname) {
        return lower_raise(lowering, instruction, block, offset_to_block);
    }

    if is_iteration_step(opname) {
        return lower_for_iter(lowering, instruction, block, offset_to_block, next_run);
    }

    let Some(target_offset) = jump_target(instruction) else {
        return Err(lowering.refuse(Some(instruction), "unresolvable jump target"));
    };
    let Some(&target) = offset_to_block.get(&target_offset) else {
        return Err(lowering.refuse(Some(instruction), "jump target is not a block leader"));
    };

    if is_unconditional_jump(opname) {
        let args = lowering.stack.clone();
        lowering.edge(target, &args, Some(instruction))?;
        lowering.func.block_mut(block).term = Terminator::Jump { target, args };
        return Ok(());
    }

    // Conditional: the condition is consumed here, and what remains goes down
    // *both* edges -- `POP_JUMP_IF_*` pops only the condition, so the two paths
    // continue with the same stack.
    //
    // The `_NONE` forms carry their comparison in the opcode, so the branch
    // needs a condition built for it: an identity test against a `None`
    // constant, which is exactly what `IS_OP` would have produced had CPython
    // not folded the two together.
    let cond = if tests_none(opname) {
        let value = lowering.pop(instruction)?;
        let none = lowering.func.new_value();
        lowering.func.block_mut(block).insts.push(Inst::Const {
            dst: none,
            value: Const::None,
        });
        let dst = lowering.func.new_value();
        let op = if opname == "POP_JUMP_IF_NONE" {
            CmpOp::Is
        } else {
            CmpOp::IsNot
        };
        lowering.func.block_mut(block).insts.push(Inst::Cmp {
            dst,
            op,
            lhs: value,
            rhs: none,
        });
        dst
    } else {
        lowering.pop(instruction)?
    };
    let args = lowering.stack.clone();
    let Some(next) = next_run else {
        return Err(lowering.refuse(Some(instruction), "a conditional jump ends the unit"));
    };
    let fallthrough = *offset_to_block
        .get(&next[0].offset)
        .expect("every run starts at a leader");

    lowering.edge(target, &args, Some(instruction))?;
    lowering.edge(fallthrough, &args, Some(instruction))?;

    // `IF_TRUE` jumps when true, `IF_FALSE` when false; the IR has one shape, so
    // the two arms swap rather than the condition being negated. The `_NONE`
    // forms always jump when their condition holds, because the negation went
    // into the comparison above rather than into the branch.
    let jumps_when_true = opname.contains("IF_TRUE") || tests_none(opname);
    let (then_block, else_block) = if jumps_when_true {
        (target, fallthrough)
    } else {
        (fallthrough, target)
    };
    lowering.func.block_mut(block).term = Terminator::Branch {
        cond,
        then_block,
        then_args: args.clone(),
        else_block,
        else_args: args,
    };
    Ok(())
}

/// Whether the block before `header` ends by handing it a fresh iterator.
///
/// The ordinary loop shape: the run before the header ends with a `GET_ITER`
/// whose result is exactly what its jump carries in. When that is what the
/// header is reading -- under whatever parameter name the edge minted -- the
/// `FOR_ITER` needs nothing synthesized.
pub(super) fn predecessor_ends_with_get_iter(lowering: &Lowering<'_>, header: BlockId) -> bool {
    let index = header.0 as usize;
    if index == 0 {
        return false;
    }
    let pred = lowering.func.block(BlockId(index as u32 - 1));
    let Terminator::Jump { target, args } = &pred.term else {
        return false;
    };
    *target == header
        && matches!(
            (&pred.insts.last(), args.last()),
            (Some(Inst::GetIter { dst, .. }), Some(arg)) if dst == arg
        )
}

/// A `GetIter` for a loop whose iterable arrived ready-iterated, placed where a
/// `GET_ITER` would have been: in the block *before* the loop header.
///
/// The genexp shape is fixed bytecode -- `.0` loaded, then `FOR_ITER` -- so the
/// predecessor is the run immediately before this one, ending in an
/// unconditional jump here. The stand-in goes at that block's end, and the
/// edge into the header computes its result instead of passing the raw
/// parameter through; the header reads it under the parameter name it always
/// had. Anything else -- a conditional edge in, several forward edges -- is
/// refused rather than approximated, because each of them would need real edge
/// threading to keep the setup off the back edges.
pub(super) fn synthesize_loop_iterator(
    lowering: &mut Lowering<'_>,
    header: BlockId,
    instruction: &PyInstruction,
) -> Result<(), LowerError> {
    let index = header.0 as usize;
    if index == 0 {
        return Err(lowering.refuse(
            Some(instruction),
            "FOR_ITER with no GET_ITER has no block before it",
        ));
    }
    let pred = BlockId(index as u32 - 1);
    let (target, args) = match &lowering.func.block(pred).term {
        Terminator::Jump { target, args } => (*target, Some(args.clone())),
        _ => (pred, None),
    };
    if target != header || args.is_none() {
        return Err(lowering.refuse(
            Some(instruction),
            "FOR_ITER with no GET_ITER does not follow an unconditional jump to it",
        ));
    }
    let args = args.expect("matched Jump above");
    if args.is_empty() {
        return Err(lowering.refuse(
            Some(instruction),
            "the jump into FOR_ITER carries nothing to iterate",
        ));
    }

    let dst = lowering.func.new_value();
    let iterable = *args.last().expect("checked non-empty above");
    let pred_block = lowering.func.block_mut(pred);
    pred_block.insts.push(Inst::GetIter { dst, iterable });
    match &mut pred_block.term {
        Terminator::Jump { args, .. } => {
            let top = args.last_mut().expect("checked non-empty above");
            *top = dst;
        }
        _ => unreachable!("matched Jump above"),
    }
    Ok(())
}

/// `FOR_ITER`: step the iterator, and pick between the body and the exit.
///
/// The iterator stays on the stack on *both* edges -- CPython leaves it there
/// and has `END_FOR` pop it on the exhausted path -- while the body additionally
/// receives the element. That asymmetry is the reason edge arguments are per
/// edge, and this is the first thing to use it.
/// The receiver and name of the `GetAttr` that produced `callee`, when folding
/// it into a method call is safe.
///
/// Safe means: the value is defined by a `GetAttr` in this block, and nothing
/// else reads it. A value read twice would need its definition to stay where it
/// is -- and cannot arise from one attribute load anyway, since the bytecode
/// would have had to duplicate it. The instruction is removed on a match: the
/// method call subsumes it.
pub(super) fn method_call_callee(
    lowering: &mut Lowering<'_>,
    block: BlockId,
    callee: ValueId,
    args: &[ValueId],
) -> Option<(ValueId, String)> {
    if args.contains(&callee) || lowering.stack.contains(&callee) {
        return None;
    }
    let at = lowering
        .func
        .block(block)
        .insts
        .iter()
        .position(|inst| matches!(inst, Inst::GetAttr { dst, name, .. } if *dst == callee
            && !(name == "__class__" && !lowering.symbols.is_class_member(name))))?;
    let read_elsewhere = lowering
        .func
        .block(block)
        .insts
        .iter()
        .enumerate()
        .any(|(index, inst)| {
            index != at && inst.used_values().contains(&callee)
        });
    if read_elsewhere {
        return None;
    }
    match lowering.func.block_mut(block).insts.remove(at) {
        Inst::GetAttr { obj, name, .. } => Some((obj, name)),
        _ => None,
    }
}

pub(super) fn lower_for_iter(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: BlockId,
    offset_to_block: &HashMap<usize, BlockId>,
    next_run: Option<&Vec<PyInstruction>>,
) -> Result<(), LowerError> {
    let Some(exit_offset) = jump_target(instruction) else {
        return Err(lowering.refuse(Some(instruction), "unresolvable FOR_ITER target"));
    };
    let Some(&exit) = offset_to_block.get(&exit_offset) else {
        return Err(lowering.refuse(Some(instruction), "FOR_ITER target is not a block leader"));
    };
    let Some(next) = next_run else {
        return Err(lowering.refuse(Some(instruction), "FOR_ITER has no body"));
    };
    let body = *offset_to_block
        .get(&next[0].offset)
        .expect("every run starts at a leader");

    // `SEND` arrives holding the value to send, on top of the sub-iterator:
    // `None` on the first step of a delegation, and on every later one whatever
    // was delivered to the enclosing generator's suspension. It does not travel
    // on an edge -- the step reads it out of the place a step writes -- so it
    // is recorded here and the terminator never sees it.
    //
    // This block is the loop header, which a generator re-enters on every
    // resume (see the note below), so the record is refreshed once per step,
    // which is exactly what forwarding requires.
    let delegating = is_delegation(instruction.opname.as_str());
    if delegating {
        let sent = lowering.pop(instruction)?;
        lowering
            .func
            .block_mut(block)
            .insts
            .push(Inst::SetSent { val: sent });
    }

    // The iterator is on top; it stays there on both paths. Every `FOR_ITER`
    // follows a `GET_ITER` except the one inside a genexp body: CPython hands
    // the nested unit its outermost iterable *already iterated*, as the `.0`
    // parameter, so there is no `GET_ITER` to have run.
    //
    // Telling the two apart: a `GET_ITER` immediately before a `FOR_ITER`
    // leaves its result either on this very stack (`iter_values`) or riding
    // the edge from the block before, where it is the last instruction that
    // block lowered. A `.0` parameter has neither -- and it is the one shape
    // that needs the stand-in.
    //
    // The stand-in cannot go into *this* block. A generator's loop header is
    // re-entered across every suspension -- the resume block jumps back to the
    // `FOR_ITER` -- so an instruction here runs once per step, and a counted
    // loop's setup among them resets the position to zero each time: the
    // generator yielded its first element forever. Every working generator has
    // its `GET_ITER` in the block *before* the header for exactly this reason,
    // so the synthesized one goes there too, replacing the value on the edge
    // into the header. The back edges stay legal without any threading: they
    // carry their own copy of the stack, and by then the iterator rides block
    // parameters rather than anyone's definition.
    let iter = match lowering.stack.last() {
        // A delegation's sub-iterator always comes from the
        // `GET_YIELD_FROM_ITER` before it; the edge's last value is the sent
        // one, so the predecessor check would wrongly iterate *that*.
        Some(&found)
            if delegating
                || lowering.iter_values.contains(&found)
                || predecessor_ends_with_get_iter(lowering, block) =>
        {
            found
        }
        Some(_) => {
            // `found` is the header's parameter for the iterator; rewriting the
            // predecessor's edge to produce a fresh `GetIter` result re-points
            // that parameter at real loop state without touching anything
            // here. The terminator keeps reading the parameter -- a value
            // defined in another block would be the verifier's first refusal.
            synthesize_loop_iterator(lowering, block, instruction)?;
            *lowering.stack.last().expect("checked above")
        }
        None => return Err(lowering.refuse(Some(instruction), "FOR_ITER with no iterator")),
    };
    let carried = lowering.stack.clone();

    // The exhausted edge takes one more than it supplies for a `yield from`:
    // the sub-iterator's return value, which the step produces. Read back out
    // of the exit's parameters for the reason the element is -- `edge` fixes a
    // target's parameter list from the arity alone, so a value minted here
    // would be orphaned and `yield from` would evaluate to a parameter nothing
    // writes.
    let mut done_shape = carried.clone();
    if delegating {
        done_shape.push(iter); // a placeholder: only the count is read
    }
    lowering.edge(exit, &done_shape, Some(instruction))?;
    let exhausted = delegating.then(|| {
        *lowering.entry_params[exit.0 as usize]
            .as_ref()
            .and_then(|params| params.last())
            .expect("the exit edge just fixed its parameters")
    });

    // The body takes one more than the edge supplies: the element, which the
    // step produces and so no edge can carry.
    //
    // The element has to be read back *out* of the body's parameters rather
    // than minted here. `edge` fixes a target's parameter list itself, from the
    // arity alone -- so a value created here would be orphaned, and the loop
    // variable would bind a parameter nothing ever writes. The verifier's rule
    // that `element` is the body's last parameter is what caught that.
    let mut shape = carried.clone();
    shape.push(iter); // a placeholder: only the count is read
    lowering.edge(body, &shape, Some(instruction))?;
    let element = *lowering.entry_params[body.0 as usize]
        .as_ref()
        .and_then(|params| params.last())
        .expect("the body edge just fixed its parameters");

    lowering.func.block_mut(block).term = Terminator::ForIter {
        iter,
        element,
        body,
        body_args: carried.clone(),
        exit,
        exit_args: carried,
        exhausted,
    };
    Ok(())
}

/// The unit a `MAKE_FUNCTION` inside this one names, when the enclosing scope
/// qualifies it.
///
/// CPython keys a nested unit by qualname: a `def` inside a function is
/// `outer.<locals>.inner`, and one inside a class body is `Class.method`. Both
/// shapes are tried, and the answer is taken only when it names a unit that was
/// actually emitted — so a `def` at module scope falls through to the ordinary
/// module-level resolution.
pub(super) fn nested_unit_name(lowering: &Lowering<'_>, simple: &str) -> Option<String> {
    let module = &lowering.unit.module;
    let (_, scope) = lowering.unit.name.split_once(':')?;
    if scope == "<module>" {
        return None;
    }
    [
        format!("{module}:{scope}.<locals>.{simple}"),
        format!("{module}:{scope}.{simple}"),
    ]
    .into_iter()
    // A generator is not a *static* callee -- it is built rather than called,
    // which is why `is_static_callee` excludes it -- but its unit exists all
    // the same, and resolution here wants any unit the compile emits.
    .find(|candidate| lowering.symbols.names_unit(candidate))
}

/// The instance of `base` this `MAKE_FUNCTION` builds, when siblings share the
/// name.
///
/// Two genexps in one scope are both `<genexpr>` in CPython's bytecode; the
/// bridge suffixes those repeats (`<genexpr>.1`, ...) in code-object order,
/// which is the order their `MAKE_FUNCTION`s run. This counts occurrences per
/// base and asks for the same suffix -- for the same names only, decided by
/// the last segment being one of the `<...>` spellings no program can write.
/// A written name repeated is Python's shadowing, not a collision, and keeps
/// every instance naming the same unit (`tests/cases/redefinition.py`). A count with
/// no suffixed unit behind it means the two sides disagree about how many
/// there are, so the plain name is kept rather than guessed around.
pub(super) fn resolve_unit_instance(lowering: &mut Lowering<'_>, base: &str) -> String {
    let count = lowering.unit_instances.entry(base.to_owned()).or_insert(0);
    let nth = *count;
    *count += 1;
    // The unit's own name is what follows the last `:` (module separator) or
    // `.` (scope separator) -- whichever comes last. `<genexpr>` has no dot in
    // its qualified form at all, so the colon must count.
    let anonymous = base
        .rsplit(|c| c == '.' || c == ':')
        .next()
        .is_some_and(|simple| simple.starts_with('<'));
    let result = match (nth, anonymous) {
        (0, _) | (_, false) => base.to_owned(),
        (nth, true) => {
            let candidate = format!("{base}.{nth}");
            if lowering.symbols.names_unit(&candidate) {
                candidate
            } else {
                base.to_owned()
            }
        }
    };
    result
}

