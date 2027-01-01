use super::*;

pub(super) fn lower_inst(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: BlockId,
) -> Result<(), LowerError> {
    let class_callee_fresh = std::mem::replace(&mut lowering.fresh_class_callee, false);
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
        "PUSH_NULL" => lowering.push_callee(Callee::Unresolved),
        // Through the callee stack, so the `PUSH_NULL` before every class
        // definition does not leave its marker stranded below this one -- the
        // matching CALL removes only one entry.
        "LOAD_BUILD_CLASS" => {
            if lowering.last_callee() == Some(&Callee::Unresolved) {
                lowering.callees.pop();
            }
            lowering.push_callee(Callee::BuildClass);
        }
        "LOAD_FAST" | "LOAD_NAME" | "LOAD_GLOBAL" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "load without a name"));
            };
            // Source lowering emits this unspellable name only for a method
            // passed to a native definition-time decorator. It denotes the raw
            // compiled function, before its class has been bound at runtime.
            if let Some(method) = name.strip_prefix("$pyib$raw_method$") {
                let target = lowering.symbols.resolve(&lowering.unit.module, method);
                if !lowering.unit.is_module_body || !lowering.symbols.is_raw_method(&target) {
                    return Err(lowering.refuse(Some(instruction), "invalid native raw method reference"));
                }
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::FunctionRef { dst, func: target });
                lowering.push(dst);
                return Ok(());
            }
            // `super`, which is a name and not a value here: pyib resolves the
            // base at compile time, so there is no super *object* to build and
            // nothing for this load to push but the placeholder
            // `LOAD_SUPER_ATTR` drops. The trade is that `super` used any other
            // way -- `s = super()`, `print(super)` -- reads as `None`; the first
            // is then a call on a `None` value, which refuses, and the second
            // prints the wrong thing for code nobody writes. Gated on the name
            // being unbound, so a variable called `super` still shadows it.
            // `object.__setattr__(...)`, the raw store a `__setattr__` override
            // ends in. Only that spelling: `object` as a value, `object()`
            // and its other attributes stay refused at the load below.
            if name == "object" && instruction.opname != "LOAD_FAST"
                && !lowering.is_bound_name(&name)
                && !lowering.symbols.is_module_global(&lowering.symbols.resolve(&lowering.unit.module, &name))
                && next_attribute_is(lowering, instruction, "__setattr__")
            {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const { dst, value: Const::None });
                lowering.push(dst);
                lowering.push_callee(Callee::ObjectType);
                return Ok(());
            }
            if name == "super" && !lowering.is_bound_name(&name) {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst,
                    value: Const::None,
                });
                lowering.push(dst);
                return Ok(());
            }
            if name == "NotImplemented" && !lowering.is_bound_name(&name) {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst,
                    value: Const::NotImplemented,
                });
                lowering.push(dst);
                return Ok(());
            }
            // A name that resolves to something callable becomes a pending
            // callee rather than a value: pyib has no first-class functions in
            // this subset, so it can never be anything else.
            // Between `LOAD_BUILD_CLASS` and its `CALL`, a name is a *base
            // class* being passed as an argument rather than something to call.
            // Resolving it to a callee left the argument off the value stack and
            // the class definition refused for "too few arguments" -- which is
            // every program that subclasses anything. The emitter pushes a
            // placeholder here for the same reason, and nothing reads it: the
            // bases were resolved by `collect_classes` before this ran.
            if lowering.last_callee() == Some(&Callee::BuildClass)
                && lowering.symbols.module_ref(&lowering.unit.module, &name).is_none()
            {
                let dst = lowering.func.new_value();
                let resolved_cls = lowering.symbols.resolve(&lowering.unit.module, &name);
                if name == "ABCMeta" || name.ends_with(":ABCMeta") || name.ends_with(".ABCMeta") {
                    lowering.func.block_mut(block).insts.push(Inst::Const {
                        dst,
                        value: Const::Int(-0x5A_B4_C3_D2),
                    });
                } else if lowering.symbols.is_class(&resolved_cls) {
                    lowering.func.block_mut(block).insts.push(Inst::ClassRef {
                        dst,
                        name: resolved_cls,
                    });
                } else {
                    lowering.func.block_mut(block).insts.push(Inst::Const {
                        dst,
                        value: Const::Int(0),
                    });
                }
                lowering.push(dst);
                return Ok(());
            }
            // An exception class is a *value*, not a pending callee, and the
            // emitter agrees: it pushes a `TAG_EXC_CLASS` payload and lets the
            // `CALL` read the callee off the stack. Both shapes need that --
            // `except ValueError` never calls anything, and `raise ValueError(x)`
            // does -- so the marker a `PUSH_NULL` left is converted rather than
            // dropped, and the `CALL` finds `ExcClassValue` where it looks.
            if instruction.opname != "LOAD_FAST"
                && lowering.symbols.is_exception_class(&lowering.unit.module, &name)
                && !lowering.symbols.is_module_global(&lowering.symbols.resolve(&lowering.unit.module, &name))
            {
                // The marker is spelled two ways: a separate `PUSH_NULL`, or bit
                // 0 of this very `LOAD_GLOBAL`. `raise ValueError("x")` from
                // inside a function takes the second, so handling only the first
                // left its `CALL` with no callee at all.
                let pushed = lowering.pending_call_here();
                let folded = instruction.opname == "LOAD_GLOBAL"
                    && instruction.arg.is_some_and(|arg| arg & 1 == 1);
                if pushed {
                    lowering.callees.pop();
                }
                if pushed || folded {
                    lowering.push_callee(Callee::ExcClassValue);
                }
                let dst = lowering.func.new_value();
                lowering
                    .func
                    .block_mut(block)
                    .insts
                    .push(Inst::ExcClass { dst, name });
                lowering.push(dst);
                return Ok(());
            }
            // A module reference is checked first. Module-level imports use
            // non-`LOAD_FAST` opcodes; function-local plain imports (`import math`)
            // use `LOAD_FAST` and are tracked in `local_module_refs`.
            let module_ref = if instruction.opname != "LOAD_FAST" {
                lowering.symbols.module_ref(&lowering.unit.module, &name)
            } else if next_is_attribute_load(lowering, instruction) {
                lowering.local_module_refs.get(&name).map(String::as_str)
            } else {
                None
            }
            .map(|source| Callee::ModuleRef(source.to_owned()));
            // `LOAD_FAST` names a local slot, and a local of the same name as a
            // module function is not that function: a nested `def helper()`, or
            // a parameter called `helper`, shadows the module's `helper` for the
            // whole body. Resolving the name against the module regardless of
            // the opcode called the *outer* one, silently and with no refusal --
            // the only way to get a wrong answer out of a name that shadows.
            let names_a_local = instruction.opname == "LOAD_FAST";
            let resolved = lowering.symbols.resolve(&lowering.unit.module, &name);
            // Imported aliases may have a different bare name, including a
            // package re-export. Resolve the binding before deciding its shape.
            let imported_function = lowering.symbols.is_static_callee(&resolved)
                && !lowering.symbols.is_class(&resolved)
                && !lowering.symbols.is_module_global(&resolved);
            let callee = if let Some(module_ref) = module_ref {
                Some(module_ref)
            } else if !names_a_local && !lowering.symbols.is_module_global(&resolved)
                && (lowering.functions.contains(&name) || imported_function) {
                // A function in call position stays a direct call by name. Anywhere
                // else it is a value -- `f = work`, `return work`, `build(work, x)`
                // -- carried under `TAG_FUNCTION` and dispatched by `CallValue`. The
                // same `in_call` split the class arm makes below. Ordinary generator
                // values still refuse; the internal decorator reference above is
                // the bounded path that can carry a raw generator method.
                let in_call = lowering.pending_call_here()
                    || (instruction.opname == "LOAD_GLOBAL"
                        && instruction.arg.is_some_and(|arg| arg & 1 == 1));
                let qualified = lowering.symbols.resolve(&lowering.unit.module, &name);
                if !in_call {
                    if lowering.symbols.is_generator(&qualified) {
                        return Err(lowering.refuse(Some(instruction),
                            format!("generator function '{name}' is used as a value, which is not supported")));
                    }
                    let dst = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::FunctionRef {
                        dst,
                        func: qualified,
                    });
                    lowering.push(dst);
                    return Ok(());
                }
                Some(Callee::Static(name.clone()))
            } else if !names_a_local && !lowering.symbols.is_module_global(&resolved)
                && (lowering.classes.contains(&name) || lowering.symbols.is_class(&resolved)) {
                // A class in *call* position -- a `PUSH_NULL` marker is pending
                // on the callee stack -- stays a compile-time callee, resolved
                // to `Construct` by the `CALL`. Anywhere else the class is an
                // ordinary value: `Held = Dog`, `return Cat`, or an argument
                // like `build(Cat, x)`. The emitter makes the same split on
                // `in_call_position`, and this is the same test -- a class pyib
                // cannot call by name has to travel, and travelling it under
                // `TAG_CLASS` is exactly what the emitter does. A `LOAD_GLOBAL`
                // carrying its own NULL bit is call position too: in a function
                // body 3.12 folds the marker into the load, so the pending-marker
                // test alone would read `Cat("x")` there as a class value.
                let in_call = lowering.pending_call_here()
                    || (instruction.opname == "LOAD_GLOBAL"
                        && instruction.arg.is_some_and(|arg| arg & 1 == 1));
                if !in_call {
                    let dst = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::ClassRef {
                        dst,
                        name: name.clone(),
                    });
                    lowering.push(dst);
                    return Ok(());
                }
                Some(Callee::Class(name.clone()))
            } else if lowering.is_bound_name(&name) {
                // A name bound in this unit -- a local slot, or a module
                // global with storage -- is a *value*, never the builtin or
                // `range` constructor it happens to share a name with. CPython
                // already chose the opcode by that binding: `LOAD_FAST` names
                // a varname, and `LOAD_NAME`/`LOAD_GLOBAL` reach a module
                // global, so the builtins are only the fallback for a name
                // nothing binds. Without this, `sum = 0` then `sum + k`
                // resolved the `LOAD_NAME sum` to a `Builtin::Sum` pending
                // callee -- a slot on the callee stack where the `BINARY_OP`
                // owed a value -- and the loop's two entry paths came out at
                // different heights. This also subsumes the `exit` guard, which
                // was the one builtin a `LOAD_FAST` did not resolve to for
                // exactly this reason.
                None
            } else {
                let in_call = lowering.pending_call_here()
                    || (instruction.opname == "LOAD_GLOBAL"
                        && instruction.arg.is_some_and(|arg| arg & 1 == 1));
                if !in_call {
                    if let Some(ty) = crate::ir::builtin_types::BuiltinType::identity_from_name(&name) {
                        let dst = lowering.func.new_value();
                        lowering.func.block_mut(block).insts.push(Inst::ClassRef {
                            dst,
                            name: ty.reference(),
                        });
                        lowering.push(dst);
                        return Ok(());
                    }
                }
                if name == "range" {
                    Some(Callee::Range)
                } else {
                    Builtin::from_name(&name).map(Callee::Builtin)
                }
            };
            if let Some(callee) = callee {
                // Replace the marker `PUSH_NULL` (or the NULL bit on this very
                // instruction) left behind, rather than stacking a second one.
                //
                // A module reference is the exception, and the emitter makes it
                // for the same reason: the module is not the callable, the
                // member the next `LOAD_ATTR` resolves is, and that member may
                // itself be a value -- `platformdirs.PlatformDirs(...)` reads a
                // class out of a global, so the marker still has to be there for
                // the CALL when the attribute load pushes a value.
                let is_module = matches!(callee, Callee::ModuleRef(_));
                // A `LOAD_GLOBAL` carrying its own NULL bit is its own marker:
                // a `PUSH_NULL` before it belongs to an enclosing call --
                // `type(x)(y)` in a function is `PUSH_NULL; LOAD_GLOBAL (NULL +
                // type)` -- and has to stay for that call.
                let own_marker = instruction.opname == "LOAD_GLOBAL"
                    && instruction.arg.is_some_and(|arg| arg & 1 == 1);
                if !is_module && !own_marker && lowering.pending_call_here() {
                    lowering.callees.pop();
                }
                // 3.12 folds the call's NULL into `LOAD_GLOBAL (NULL + np)`.
                // The module is not the callee, so the marker goes under it:
                // a callable member's load removes it again (`take_marker`),
                // and a value member -- `np.float64(1.5)` -- is the indirect
                // call the marker is for.
                if is_module
                    && instruction.opname == "LOAD_GLOBAL"
                    && instruction.arg.is_some_and(|arg| arg & 1 == 1)
                {
                    lowering.push_callee(Callee::Unresolved);
                }
                lowering.push_callee(callee);
                return Ok(());
            }
            // The name resolved to nothing callable, so it is a value -- but a
            // `LOAD_GLOBAL` with bit 0 set folded a `PUSH_NULL` into itself, and
            // that marker still has to exist. Without it `sep.join(parts)` --
            // where 3.12 spells the marker this way and the attribute load
            // carries no method bit -- reached its `CALL` with nothing pending
            // and refused for a callee it had simply dropped.
            if instruction.opname == "LOAD_GLOBAL" && instruction.arg.is_some_and(|arg| arg & 1 == 1)
            {
                lowering.push_callee(Callee::Unresolved);
            }
            // `LOAD_FAST` is the only load that certainly names a local; the
            // others reach a module-level binding, and treating one as a local
            // would read a fresh empty slot instead -- silently, and with a
            // plausible zero.
            if instruction.opname != "LOAD_FAST" {
                // `from os import sep` binds a *builtin* member, which has no
                // storage to load: the alias map reaches `os:sep` and the
                // registry answers for it, the way the emitter resolves such an
                // alias eagerly at its load site.
                let qualified = lowering.symbols.resolve(&lowering.unit.module, &name);
                let dotted = qualified.replace(':', ".");
                match lowering.symbols.builtin_member(&dotted) {
                    Some(MemberShape::Value(tag)) => {
                        let dst = lowering.func.new_value();
                        lowering.func.block_mut(block).insts.push(Inst::ModuleMember {
                            dst,
                            qualified: dotted,
                            tag,
                        });
                        lowering.push(dst);
                        return Ok(());
                    }
                    Some(MemberShape::Callable(_)) => {
                        // `isinstance(x, OrderedDict)`, `f = defaultdict`: a
                        // collections class outside call position is its class
                        // identity, the value `type(x)` gives for one.
                        let in_call = lowering.pending_call_here()
                            || (instruction.opname == "LOAD_GLOBAL"
                                && instruction.arg.is_some_and(|arg| arg & 1 == 1));
                        let identity = match dotted.as_str() {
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
                        if lowering.last_callee() == Some(&Callee::Unresolved) {
                            lowering.callees.pop();
                        }
                        lowering.push_callee(Callee::Stdlib(dotted));
                        return Ok(());
                    }
                    None => {}
                }
                // `__name__` is a compile-time fact: the unit's own module.
                // CPython stores it like any global, but no program that never
                // binds the name can tell the difference, and the constant
                // folds the `if __name__ == "__main__":` guard away entirely.
                if name == "__name__" && !binds_name(lowering.unit, "__name__") {
                    let dst = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::Const {
                        dst,
                        value: Const::Str(lowering.unit.module.clone()),
                    });
                    lowering.push(dst);
                    return Ok(());
                }
                if !binds_a_global(lowering.unit, &instruction.opname) {
                    return Err(lowering.refuse(
                        Some(instruction),
                        format!("'{name}' is neither a local nor a module global"),
                    ));
                }
                let dst = lowering.func.new_value();
                lowering
                    .func
                    .block_mut(block)
                    .insts
                    .push(Inst::LoadGlobal { dst, name });
                if lowering.symbols.is_class(&resolved) || lowering.symbols.is_deleted_global(&resolved) {
                    lowering.func.block_mut(block).insts.push(Inst::CheckBound { val: dst, name: resolved });
                }
                lowering.push(dst);
                return Ok(());
            }
            let local = lowering.func.local(&name);
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::LoadLocal { dst, local });
            // CPython emitted LOAD_FAST_CHECK: some path reaches this read
            // without assigning the local, so the read raises
            // UnboundLocalError on that path (`UNBOUND_CHECK` in the bridge).
            if instruction.argrepr == UNBOUND_CHECK {
                lowering.func.block_mut(block).insts.push(Inst::CheckBound {
                    val: dst,
                    name: format!("{UNBOUND_LOCAL_PREFIX}{name}"),
                });
            }
            lowering.push(dst);
        }
        // A cell: a one-element list in the local slot of the name it belongs
        // to. Everything about a captured variable follows from that -- the
        // enclosing scope and every closure over it hold the *same* list row,
        // so a write through any of them is seen by all, which is what makes a
        // closure a closure rather than a copy.
        //
        // A parameter that is captured is made a cell at offset 0, *after* the
        // argument has arrived, so the cell has to start with the value the
        // local already holds. Starting it empty is the shape of a bug that
        // reads `None` where the caller passed 3.
        "MAKE_CELL" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "MAKE_CELL without a name"));
            };
            let is_parameter = lowering
                .unit
                .varnames
                .iter()
                .take(lowering.unit.arg_count)
                .any(|param| *param == name)
                || lowering.unit.vararg_name.as_deref() == Some(&name)
                || lowering.unit.kwarg_name.as_deref() == Some(&name);
            let local = lowering.func.local(&name);
            let initial = lowering.func.new_value();
            if is_parameter {
                lowering
                    .func
                    .block_mut(block)
                    .insts
                    .push(Inst::LoadLocal { dst: initial, local });
            } else {
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst: initial,
                    value: Const::None,
                });
            }
            let cell = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::BuildSeq {
                dst: cell,
                items: vec![initial],
                tuple: false,
            });
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::StoreLocal { local, val: cell });
            lowering.cells.insert(name);
        }
        // The closure this unit was called through, into a local of its own so
        // that a call the body makes later cannot disturb it -- the global it
        // is read from belongs to whichever call is being dispatched *now*.
        "COPY_FREE_VARS" => {
            if lowering.closure_is_parameter() {
                // Already in its local: the parameter of the same name.
                return Ok(());
            }
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::BindClosure { dst });
            let local = lowering.func.local(CLOSURE_LOCAL);
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::StoreLocal { local, val: dst });
        }
        // The cell itself, for the `BUILD_TUPLE` that hands it to a nested
        // `def`. A cell is an ordinary value in an ordinary local, so this is a
        // load and nothing more.
        "LOAD_CLOSURE" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "LOAD_CLOSURE without a name"));
            };
            // An enclosing scope's free cell may be forwarded into another
            // nested closure. It lives in the bound closure, not a local slot.
            let dst = lowering.emit_cell_lookup(block, instruction, &name)?;
            lowering.push(dst);
        }
        "LOAD_DEREF" | "STORE_DEREF" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "a deref without a name"));
            };
            // `__class__` is a cell CPython adds to every method of a class
            // that mentions `super()` or `__class__`, and it is the *only* cell
            // no enclosing unit creates -- the class body machinery does. The
            // one use pyib models is the one `LOAD_SUPER_ATTR` consumes, so it
            // pushes a placeholder for that instruction to drop, and anything
            // else that reads it is refused rather than handed a cell that was
            // never built.
            if name == "__class__" {
                if instruction.opname == "STORE_DEREF" {
                    return Err(lowering.refuse(Some(instruction), "'__class__' cannot be assigned"));
                }
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst,
                    value: Const::None,
                });
                lowering.push(dst);
                return Ok(());
            }
            let cell = lowering.emit_cell_lookup(block, instruction, &name)?;
            let zero = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Const {
                dst: zero,
                value: Const::Int(0),
            });
            if instruction.opname == "LOAD_DEREF" {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Subscript {
                    dst,
                    container: cell,
                    index: zero,
                });
                lowering.push(dst);
            } else {
                let val = lowering.pop(instruction)?;
                lowering.func.block_mut(block).insts.push(Inst::SetSubscript {
                    container: cell,
                    index: zero,
                    value: val,
                });
            }
        }
        "STORE_FAST" | "STORE_NAME" | "STORE_GLOBAL" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "store without a name"));
            };
            // Same asymmetry as the loads: a `STORE_NAME` at module level binds
            // a global that other units read, and writing it to a local slot
            // would lose the binding rather than fail.
            if instruction.opname != "STORE_FAST" {
                if !binds_a_global(lowering.unit, &instruction.opname) {
                    return Err(lowering.refuse(
                        Some(instruction),
                        format!("'{name}' is neither a local nor a module global"),
                    ));
                }
                let val = lowering.pop(instruction)?;
                lowering
                    .func
                    .block_mut(block)
                    .insts
                    .push(Inst::StoreGlobal { name, val });
                return Ok(());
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
            lowering.func.block_mut(block).insts.push(Inst::Bin {
                dst,
                op,
                lhs,
                rhs,
                offset: instruction.offset,
            });
            lowering.push(dst);
        }
        "IS_OP" | "CONTAINS_OP" => {
            let negated = instruction.arg.unwrap_or(0) == 1;
            let op = match (instruction.opname.as_str(), negated) {
                ("IS_OP", false) => CmpOp::Is,
                ("IS_OP", true) => CmpOp::IsNot,
                (_, false) => CmpOp::In,
                (_, true) => CmpOp::NotIn,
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
        "UNARY_NEGATIVE" | "UNARY_NOT" | "UNARY_INVERT" => {
            let op = match instruction.opname.as_str() {
                "UNARY_NEGATIVE" => UnOp::Neg,
                "UNARY_NOT" => UnOp::Not,
                _ => UnOp::Invert,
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
            // A `with` whose `__exit__` swallowed the exception pops the
            // bound `__exit__` -- the manager, in this model -- instead of
            // calling it, so the `ContextExit` waiting for that call goes too.
            // Otherwise the path rejoins the normal exit with one pending call
            // more than it has.
            if lowering.callees.last().is_some_and(|pending| {
                matches!(pending.callee, Callee::ContextExit | Callee::AsyncContextExit)
                    && pending.value_height == lowering.stack.len()
            }) {
                lowering.callees.pop();
            }
        }
        // `[.., exc]` becomes `[.., prev, exc]`, preserving outer handlers.
        "PUSH_EXC_INFO" => {
            let exc = lowering.pop(instruction)?;
            let previous = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::ExcPush {
                dst: previous,
                exc,
            });
            lowering.push(previous);
            lowering.push(exc);
        }
        // Restore the saved handler state before continuing or reraising.
        "POP_EXCEPT" => {
            let previous = lowering.pop(instruction)?;
            lowering.func.block_mut(block).insts.push(Inst::ExcHandled { previous });
        }
        // `[.., exc, cls]` becomes `[.., exc, matched]`: the exception stays,
        // because the clause that matches binds it and the one that does not
        // leaves it for the next `CHECK_EXC_MATCH`.
        "CHECK_EXC_MATCH" => {
            let cls = lowering.pop(instruction)?;
            let exc = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering.push(exc);
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::ExcMatches { dst, exc, cls });
            lowering.push(dst);
        }
        // 3.12 inlines a comprehension into the enclosing frame, so it borrows
        // the loop variable's slot: this saves what was there and the
        // `STORE_FAST` after `END_FOR` puts it back. pyib has no unbound locals
        // -- every slot always holds something -- so there is nothing to clear,
        // and the saved value is only ever stored back, never read. That leaves
        // an ordinary load, which is what the emitter's arm reduces to as well.
        "LOAD_FAST_AND_CLEAR" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "load without a name"));
            };
            let local = lowering.func.local(&name);
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::LoadLocal { dst, local });
            lowering.push(dst);
        }
        // `LIST_APPEND(n)`: the element is on top and the list sits `n` slots
        // down, because it stays put while the loop fills it. Reaching past the
        // values between them is free here -- the stack is a list of names
        // rather than memory -- so only the append survives into the IR, and
        // the element is the only thing popped.
        "LIST_APPEND" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .filter(|value| *value >= 1)
                .ok_or_else(|| {
                    lowering.refuse(Some(instruction), "LIST_APPEND has an invalid depth")
                })?;
            let value = lowering.pop(instruction)?;
            if lowering.stack.len() < depth {
                return Err(
                    lowering.refuse(Some(instruction), "LIST_APPEND reaches below the stack")
                );
            }
            let list = lowering.stack[lowering.stack.len() - depth];
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::ListAppend { list, value });
        }
        // `assert x, "why"` calls the class this pushes; a message-less
        // `assert x` raises it without ever calling it. CPython leaves no
        // `PUSH_NULL` for either, so the marker is pushed here and dropped by
        // the raise when no call turned up -- which is exactly what the emitter
        // does with its own `CallTarget::AssertionError`.
        // `with cm as name:`. CPython pops the manager and pushes its bound
        // `__exit__` followed by `__enter__()`'s result; pyib has no objects
        // with those methods -- only a file, which is its own `__enter__` -- so
        // both slots get the manager itself.
        //
        // In a program where some class defines `__enter__` or `__exit__`, the
        // manager may be one of its instances, so the bound value is the call
        // `manager.__enter__()`; codegen answers it for a file with the file
        // itself (`emit_context_protocol`), so both kinds share one lowering.
        // The source frontend keeps the manager in a temporary and asks for
        // the two halves separately (`frontend::stack::WITH_EXIT_ONLY` and
        // `WITH_ENTER_ONLY`): an exit-only one is the file-era shape, the
        // manager standing in for its own `__exit__`; an enter-only one is
        // just the bound value.
        "BEFORE_WITH" if instruction.arg == Some(WITH_EXIT_ONLY) => {
            let manager = lowering.pop(instruction)?;
            lowering.push_callee(Callee::ContextExit);
            lowering.push(manager);
            lowering.push(manager);
        }
        "BEFORE_WITH" if instruction.arg == Some(WITH_ENTER_ONLY) => {
            let manager = lowering.pop(instruction)?;
            let entered = enter_context(lowering, block, manager);
            lowering.push(entered);
        }
        // The source frontend's exception path (`with_items`): the manager on
        // top of the caught exception, replaced by `__exit__`'s answer, as
        // `WITH_EXCEPT_START` below leaves it.
        "WITH_EXCEPT_EXIT" => {
            let manager = lowering.pop(instruction)?;
            let exc = *lowering.stack.last().ok_or_else(|| lowering.refuse(Some(instruction),
                "a `with` exception path with no exception on the stack"))?;
            let dst = if instruction.arg == Some(1) {
                exit_async_context(lowering, block, manager, exc)
            } else {
                exit_context(lowering, block, manager, exc)
            };
            lowering.push(dst);
        }
        "BEFORE_WITH" => {
            let manager = lowering.pop(instruction)?;
            lowering.push_callee(Callee::ContextExit);
            lowering.push(manager);
            let entered = enter_context(lowering, block, manager);
            lowering.push(entered);
        }
        "BEFORE_ASYNC_WITH" => {
            let manager = lowering.pop(instruction)?;
            lowering.push_callee(Callee::AsyncContextExit);
            lowering.push(manager);
            let entered = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallMethod {
                dst: entered,
                obj: manager,
                name: "__aenter__".to_owned(),
                args: Vec::new(),
                kwnames: Vec::new(),
                generator: false,
            });
            lowering.push(entered);
        }
        // The exception path's `__exit__`: it pushes without consuming the
        // exception triple below it. For a file it suppresses nothing. For a
        // class's instance it is `manager.__exit__(type(e), e, None)`, whose
        // truth the following `POP_JUMP_IF_TRUE` reads to swallow the
        // exception; the manager is the value `BEFORE_WITH` left, four slots
        // down beneath the lasti slot, the previous exception and `e`. From
        // 3.14 the bridge passes 5: the prologue keeps one more slot.
        "WITH_EXCEPT_START" => {
            let depth = lowering.stack.len();
            let below = instruction.arg.filter(|&arg| arg > 0).map_or(4, |arg| arg as usize);
            let dst = if lowering.symbols.has_context_managers() && depth >= below {
                let (manager, exc) = (lowering.stack[depth - below], lowering.stack[depth - 1]);
                exit_context(lowering, block, manager, exc)
            } else {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst,
                    value: Const::Bool(false),
                });
                dst
            };
            lowering.push(dst);
        }
        "LOAD_ASSERTION_ERROR" => {
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::ExcClass {
                dst,
                name: "AssertionError".to_owned(),
            });
            lowering.push(dst);
            lowering.push_callee(Callee::AssertionError);
        }
        // `del x` of a local: CPython raises UnboundLocalError if `x` is
        // already unbound, then unbinds it, so a later read (which CPython
        // marks LOAD_FAST_CHECK) raises too. A read, a check, and a store of
        // the unset marker. `except E as e` ends in exactly this for `e`,
        // right after storing None, so there the check is a constant.
        "DELETE_FAST" => {
            let name = extract_name(instruction)
                .ok_or_else(|| lowering.refuse(Some(instruction), "DELETE_FAST without a name"))?;
            let local = lowering.func.local(&name);
            let current = lowering.func.new_value();
            let unset = lowering.func.new_value();
            let insts = &mut lowering.func.block_mut(block).insts;
            insts.push(Inst::LoadLocal { dst: current, local });
            insts.push(Inst::CheckBound { val: current, name: format!("{UNBOUND_LOCAL_PREFIX}{name}") });
            insts.push(Inst::Const { dst: unset, value: Const::Str(UNSET_MARK.to_owned()) });
            insts.push(Inst::StoreLocal { local, val: unset });
        }
        // `del x` of a module global: NameError if it is already unbound,
        // then the unset marker, which every read of a deleted global checks
        // for (`deleted_globals`). `except E as e` at module level ends in
        // exactly this for `e`. A name that is not a global variable -- a
        // `def` or a class -- keeps its binding, as it always did.
        "DELETE_NAME" | "DELETE_GLOBAL" => {
            let name = extract_name(instruction)
                .ok_or_else(|| lowering.refuse(Some(instruction), "delete without a name"))?;
            let resolved = lowering.symbols.resolve(&lowering.unit.module, &name);
            let global = instruction.opname == "DELETE_GLOBAL" || lowering.unit.is_module_body;
            if global && lowering.symbols.is_deleted_global(&resolved) && lowering.symbols.is_module_global(&resolved) {
                let current = lowering.func.new_value();
                let unset = lowering.func.new_value();
                let insts = &mut lowering.func.block_mut(block).insts;
                insts.push(Inst::LoadGlobal { dst: current, name: resolved.clone() });
                insts.push(Inst::CheckBound { val: current, name: resolved.clone() });
                insts.push(Inst::Const { dst: unset, value: Const::Str(UNSET_MARK.to_owned()) });
                insts.push(Inst::StoreGlobal { name: resolved, val: unset });
            }
        }
        // Both are pure stack shape, and in SSA that is all they are: a value
        // is immutable, so duplicating its id is a duplicate of the value.
        // The emitter has to move the runtime slots around (`emit_copy`,
        // `emit_swap`) because its stack is memory.
        "COPY" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .filter(|value| *value >= 1)
                .ok_or_else(|| lowering.refuse(Some(instruction), "COPY has an invalid depth"))?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "COPY reaches below the stack"));
            }
            let value = lowering.stack[lowering.stack.len() - depth];
            lowering.push(value);
        }
        "SWAP" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .filter(|value| *value >= 2)
                .ok_or_else(|| lowering.refuse(Some(instruction), "SWAP has an invalid depth"))?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "SWAP reaches below the stack"));
            }
            let top = lowering.stack.len() - 1;
            lowering.stack.swap(top, top + 1 - depth);
        }
        // `a, b = seq`. Every index is a constant here -- that is the whole
        // difference from `UNPACK_EX` -- so this is n subscripts and no new
        // instruction. Elements are pushed right to left, so the first lands on
        // top, which is what the `STORE_FAST`s that follow expect.
        "UNPACK_SEQUENCE" => {
            let count = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .ok_or_else(|| {
                    lowering.refuse(Some(instruction), "UNPACK_SEQUENCE missing element count")
                })?;
            let sequence = lowering.pop(instruction)?;
            for index in (0..count).rev() {
                let position = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst: position,
                    value: Const::Int(index as i64),
                });
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Subscript {
                    dst,
                    container: sequence,
                    index: position,
                });
                lowering.push(dst);
            }
        }
        // `a, *rest = xs`, and the two other shapes it comes in. CPython
        // builds the starred list with a loop; here it is a *slice*, and the
        // fixed targets are subscripts -- which is the same trick
        // `UNPACK_SEQUENCE` uses and needs no instruction of its own.
        //
        // The counts are the two halves of the oparg: how many targets before
        // the star, and how many after. Everything between them is the star's,
        // and where that starts and ends depends on the length, so `len` becomes
        // an ordinary value and the arithmetic ordinary instructions.
        //
        // Pushed in reverse, because the `STORE`s that follow take them off the
        // stack in source order.
        "UNPACK_EX" => {
            let Some(arg) = instruction.arg.and_then(|value| usize::try_from(value).ok()) else {
                return Err(lowering.refuse(Some(instruction), "UNPACK_EX missing its counts"));
            };
            let before = arg & 0xFF;
            let after = (arg >> 8) & 0xFF;
            let sequence = lowering.pop(instruction)?;

            let constant = |lowering: &mut Lowering<'_>, value: i64| {
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst,
                    value: Const::Int(value),
                });
                dst
            };
            // `len(xs) - after`, where the star stops and the trailing targets
            // begin. Only built when something needs it.
            let tail_start = if after > 0 {
                let length = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::CallBuiltin {
                    dst: length,
                    builtin: Builtin::Len,
                    args: vec![sequence],
                    key: None,
                    reverse: None,
                    sep: None,
                    end: None,
                });
                let count = constant(lowering, after as i64);
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Bin {
                    dst,
                    op: BinOp::Sub,
                    lhs: length,
                    rhs: count,
                    offset: instruction.offset,
                });
                Some(dst)
            } else {
                None
            };

            // Trailing targets first: `xs[len - after + k]`.
            for index in (0..after).rev() {
                let base = tail_start.expect("a trailing target implies a tail start");
                let position = match index {
                    0 => base,
                    _ => {
                        let step = constant(lowering, index as i64);
                        let dst = lowering.func.new_value();
                        lowering.func.block_mut(block).insts.push(Inst::Bin {
                            dst,
                            op: BinOp::Add,
                            lhs: base,
                            rhs: step,
                            offset: instruction.offset,
                        });
                        dst
                    }
                };
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Subscript {
                    dst,
                    container: sequence,
                    index: position,
                });
                lowering.push(dst);
            }

            // Then the star: everything from `before` up to where the tail
            // begins, which is the end when there is no tail.
            let start = constant(lowering, before as i64);
            let end = match tail_start {
                Some(end) => end,
                None => constant(lowering, 0),
            };
            let sliced = lowering.func.new_value();
            let step = constant(lowering, 1);
            lowering.func.block_mut(block).insts.push(Inst::Slice {
                dst: sliced,
                container: sequence,
                start,
                end,
                step,
                start_none: false,
                end_none: tail_start.is_none(),
                step_none: true,
            });
            // A star target is always a *list*, whatever it unpacked: slicing a
            // tuple gives a tuple, and `a, *rest = (1, 2, 3)` binds `rest` to a
            // list in CPython. The emitter allocates a fresh list here too, so
            // the copy is what both paths do rather than an extra one.
            let star = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallBuiltin {
                dst: star,
                builtin: Builtin::List,
                args: vec![sliced],
                key: None,
                reverse: None,
                sep: None,
                end: None,
            });
            lowering.push(star);

            // And the leading targets, `xs[0..before]`.
            for index in (0..before).rev() {
                let position = constant(lowering, index as i64);
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Subscript {
                    dst,
                    container: sequence,
                    index: position,
                });
                lowering.push(dst);
            }
        }
        // `import m` / `from m import x`. Both are compile-time only here, so
        // the lowering is stack discipline plus enough to find the resolution
        // codegen needs: `IMPORT_NAME` consumes the level and fromlist
        // constants CPython pushed for it, and `IMPORT_FROM` reads a member off
        // the module *without* consuming it, because the `POP_TOP` at the end of
        // the statement is what removes it.
        "IMPORT_NAME" => {
            let module = name_of(instruction).unwrap_or_default();
            lowering.pop(instruction)?; // fromlist
            lowering.pop(instruction)?; // level
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Import {
                dst,
                module,
                offset: instruction.offset,
            });
            lowering.push(dst);
        }
        "IMPORT_FROM" => {
            let name = name_of(instruction).unwrap_or_default();
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::ImportFrom {
                dst,
                name,
                offset: instruction.offset,
            });
            lowering.push(dst);
        }
        // `f"a{x}b"`: one `FORMAT_VALUE` per substitution, then a `BUILD_STRING`
        // over the whole thing -- literal chunks included, as ordinary string
        // constants already on the stack.
        //
        // Bit 2 of the oparg says a format spec was pushed above the value.
        // Keep it in the IR so emission can distinguish constant from computed
        // specs. Bits 0-1 are `!s`/`!r`/`!a`.
        "FORMAT_VALUE" => {
            let flags = instruction.arg.unwrap_or(0);
            let conversion = (flags & 0x03) as u8;
            if conversion == 3 {
                return Err(lowering.refuse(Some(instruction), "f-string !a conversion is not supported"));
            }
            let spec = if flags & 0x04 != 0 {
                Some(lowering.pop(instruction)?)
            } else {
                None
            };
            let val = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::FormatValue {
                    dst,
                    val,
                    spec,
                    conversion,
                });
            lowering.push(dst);
        }
        "BUILD_STRING" => {
            let count = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            if lowering.stack.len() < count {
                return Err(lowering.refuse(Some(instruction), "BUILD_STRING has too few parts"));
            }
            let parts = lowering.stack.split_off(lowering.stack.len() - count);
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::BuildString { dst, parts });
            lowering.push(dst);
        }
        "BUILD_LIST" | "BUILD_TUPLE" => {
            let count = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            if lowering.stack.len() < count {
                return Err(lowering.refuse(Some(instruction), "sequence has too few elements"));
            }
            let items = lowering.stack.split_off(lowering.stack.len() - count);
            // `w[:, a:b]`: a tuple holding slice placeholders is an index,
            // not a value. Nothing is built; the subscript after it takes the
            // parts, three per axis.
            if instruction.opname == "BUILD_TUPLE"
                && items.iter().any(|item| {
                    lowering.slice_parts.contains_key(item) || lowering.ellipsis_values.contains(item)
                })
            {
                let mut parts = Vec::with_capacity(items.len() * 3);
                let mut slices = Vec::with_capacity(items.len());
                for item in &items {
                    match lowering.slice_parts.get(item) {
                        Some(slice) => {
                            // An omitted step is None here, as in CPython's
                            // slice object -- what an instance's
                            // `__getitem__` sees; the array indexer reads
                            // None as "omitted" for any bound.
                            let step = if slice.step_none {
                                let none = lowering.func.new_value();
                                lowering.func.block_mut(block).insts.push(Inst::Const {
                                    dst: none,
                                    value: Const::None,
                                });
                                none
                            } else {
                                slice.step
                            };
                            parts.extend([slice.start, slice.end, step]);
                            slices.push(true);
                        }
                        // An Ellipsis axis: a slice whose three parts are one
                        // value, which no `BUILD_SLICE` produces.
                        None if lowering.ellipsis_values.contains(item) => {
                            parts.extend([*item, *item, *item]);
                            slices.push(true);
                        }
                        None => {
                            parts.extend([*item, *item, *item]);
                            slices.push(false);
                        }
                    }
                }
                // The last slice of the tuple is still `pending_slice`; it is
                // consumed here, not by the subscript that follows.
                if lowering.pending_slice.as_ref().is_some_and(|(marker, _)| items.contains(marker)) {
                    lowering.pending_slice = None;
                }
                let marker = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::Const {
                    dst: marker,
                    value: Const::None,
                });
                lowering.index_tuples.insert(marker, (parts, slices));
                lowering.push(marker);
                return Ok(());
            }
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::BuildSeq {
                dst,
                items,
                tuple: instruction.opname == "BUILD_TUPLE",
            });
            lowering.push(dst);
        }
        // `{a, b}`. Unlike `BUILD_LIST` this is not a sequence being built --
        // duplicates fold and the order is the table's -- so it gets its own
        // instruction rather than a third flavour of `BuildSeq`.
        "BUILD_SET" => {
            let count = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            if lowering.stack.len() < count {
                return Err(lowering.refuse(Some(instruction), "set has too few elements"));
            }
            let items = lowering.stack.split_off(lowering.stack.len() - count);
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::BuildSet { dst, items });
            lowering.push(dst);
        }
        // `MAP_ADD(n)` is what a dict comprehension writes with, and it is
        // `d[k] = v` -- so it lowers to the instruction that already means
        // that. No new instruction and no new codegen: the lattice knows the
        // container is a dict because `BUILD_MAP` built it, and `SetSubscript`
        // routes on exactly that.
        //
        // The key and the value are popped; the dict stays `n` slots down,
        // the same convention `LIST_APPEND` and `SET_ADD` use.
        "MAP_ADD" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .filter(|value| *value >= 1)
                .ok_or_else(|| lowering.refuse(Some(instruction), "MAP_ADD has an invalid depth"))?;
            let value = lowering.pop(instruction)?;
            let key = lowering.pop(instruction)?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "MAP_ADD reaches below the stack"));
            }
            let container = lowering.stack[lowering.stack.len() - depth];
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::SetSubscript { container, index: key, value });
        }
        // `SET_ADD(n)` is `LIST_APPEND(n)` for a set comprehension: the set sits
        // `n` slots down and stays there, and only the element is consumed.
        "SET_ADD" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .filter(|value| *value >= 1)
                .ok_or_else(|| lowering.refuse(Some(instruction), "SET_ADD has an invalid depth"))?;
            let value = lowering.pop(instruction)?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "SET_ADD reaches below the stack"));
            }
            let set = lowering.stack[lowering.stack.len() - depth];
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::SetAdd { set, value });
        }
        // `SET_UPDATE(n)`: the same shape as `LIST_EXTEND`, and what a set
        // display with a constant part in it compiles to -- CPython folds
        // `{1, 2, 3}` to a frozenset constant plus this.
        "SET_UPDATE" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(1);
            let source = lowering.pop(instruction)?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "SET_UPDATE reaches below the stack"));
            }
            let set = lowering.stack[lowering.stack.len() - depth];
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::SetUpdate { set, source });
        }
        "BUILD_MAP" => {
            let count = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            if lowering.stack.len() < count * 2 {
                return Err(lowering.refuse(Some(instruction), "map has too few operands"));
            }
            let flat = lowering.stack.split_off(lowering.stack.len() - count * 2);
            let pairs = flat.chunks(2).map(|pair| (pair[0], pair[1])).collect();
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::BuildMap { dst, pairs });
            lowering.push(dst);
        }
        // The list being extended stays where it is, `arg` slots down; only the
        // iterable is consumed.
        "LIST_EXTEND" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(1);
            let source = lowering.pop(instruction)?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "LIST_EXTEND has no list"));
            }
            let list = lowering.stack[lowering.stack.len() - depth];
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::ListExtend { list, source });
        }
        // `xs[a:b]`, with an omitted bound spelled as a `None` on the stack.
        // Which bound was omitted is read off the operand's *definition* rather
        // than from the lattice: the emitter's `none_stack` is set only by a
        // direct `LOAD_CONST None`, and a `None` reaching here through a
        // variable is not an omitted bound to it. Reading it any other way would
        // make the two paths disagree about what `xs[x:]` means.
        "BINARY_SLICE" => {
            let end = lowering.pop(instruction)?;
            let start = lowering.pop(instruction)?;
            let container = lowering.pop(instruction)?;
            let is_none = |lowering: &Lowering<'_>, value: ValueId| {
                lowering.func.block(block).insts.iter().any(|inst| {
                    matches!(inst, Inst::Const { dst, value: Const::None } if *dst == value)
                })
            };
            let start_none = is_none(lowering, start);
            let end_none = is_none(lowering, end);
            let dst = lowering.func.new_value();
            // `BINARY_SLICE` is the two-operand form: whatever step the source
            // wrote came through `BUILD_SLICE` instead.
            let step = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Const {
                dst: step,
                value: Const::Int(1),
            });
            lowering.func.block_mut(block).insts.push(Inst::Slice {
                dst,
                container,
                start,
                end,
                step,
                start_none,
                end_none,
                step_none: true,
            });
            lowering.push(dst);
        }
        // `xs[a:b] = v`, the step-less form 3.12 emits for a slice assignment
        // with no third bound. The stack is `[value, container, start, end]`,
        // top last, with an omitted bound spelled as a `None` -- read off the
        // operand's definition exactly as `BINARY_SLICE` reads its own. The
        // value must be a list or a tuple, which the codegen checks by tag;
        // here it is only gathered.
        "STORE_SLICE" => {
            let end = lowering.pop(instruction)?;
            let start = lowering.pop(instruction)?;
            let container = lowering.pop(instruction)?;
            let value = lowering.pop(instruction)?;
            let is_none = |lowering: &Lowering<'_>, value: ValueId| {
                lowering.func.block(block).insts.iter().any(|inst| {
                    matches!(inst, Inst::Const { dst, value: Const::None } if *dst == value)
                })
            };
            let start_none = is_none(lowering, start);
            let end_none = is_none(lowering, end);
            lowering.func.block_mut(block).insts.push(Inst::SetSlice {
                container,
                start,
                end,
                value,
                start_none,
                end_none,
            });
        }
        // `xs[a:b:c]`. CPython builds a slice *object* and the emitter gives
        // it a compile-time id with allocas behind it -- all to carry three
        // values to the subscript that consumes them. Here they are values
        // already, so the parts wait as they are and the subscript below picks
        // them up: `Inst::Slice` names all three, exactly as `MakeRange` names
        // its bounds instead of leaving them in a side channel.
        // The list a star-unpacked call was built in becomes the tuple it is
        // passed as. CPython builds the list, extends it with each starred
        // iterable, then converts -- and lists and tuples share storage here, so
        // `tuple(xs)` is the whole conversion.
        "CALL_INTRINSIC_1" => {
            if instruction.argrepr.trim() != "INTRINSIC_LIST_TO_TUPLE" {
                return Err(lowering.refuse(
                    Some(instruction),
                    format!("intrinsic '{}'", instruction.argrepr.trim()),
                ));
            }
            let list = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallBuiltin {
                dst,
                builtin: Builtin::Tuple,
                args: vec![list],
                key: None,
                reverse: None,
                sep: None,
                end: None,
            });
            lowering.push(dst);
        }
        // `{**a, **b}` and the mapping a `f(**kw)` call builds: an update of
        // the dict `arg` slots down. (CPython's DICT_MERGE also refuses a key
        // twice; that TypeError is not modelled.)
        "DICT_MERGE" | "DICT_UPDATE" => {
            let depth = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(1);
            let source = lowering.pop(instruction)?;
            if lowering.stack.len() < depth {
                return Err(lowering.refuse(Some(instruction), "DICT_MERGE has no dict"));
            }
            let dict = lowering.stack[lowering.stack.len() - depth];
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallMethod {
                dst,
                obj: dict,
                name: "$merge".to_owned(),
                args: vec![source],
                kwnames: Vec::new(),
                generator: false,
            });
        }
        // `f(*xs, **kw)` with a keyword mapping: the positional part must be
        // a sequence whose elements are known here, and the call is lowered as
        // the ordinary `CALL` it is equivalent to, with the mapping passed
        // last under the keyword name "**" -- bound against the callee's
        // signature at run time (`bind_call_arguments`).
        // A positional sequence only the run time knows goes in as "*" the
        // same way, unless it is the plain `f(*xs)` the `CallStar` below
        // already serves.
        "CALL_FUNCTION_EX"
            if instruction.arg.is_some_and(|flags| flags & 1 != 0)
                || !matches!(
                    lowering.callees.last().map(|pending| &pending.callee),
                    Some(Callee::Stdlib(_) | Callee::Static(_))
                ) =>
        {
            let mapping = match instruction.arg.is_some_and(|flags| flags & 1 != 0) {
                true => Some(lowering.pop(instruction)?),
                false => None,
            };
            let positional = lowering.pop(instruction)?;
            let mut names = Vec::new();
            let mut count = 0;
            match known_sequence_items(lowering, block, positional) {
                Some(items) => {
                    count += items.len();
                    lowering.stack.extend(items);
                }
                None => {
                    count += 1;
                    lowering.stack.push(positional);
                    names.push("*".to_owned());
                }
            }
            if let Some(mapping) = mapping {
                count += 1;
                lowering.stack.push(mapping);
                names.push("**".to_owned());
            }
            if !names.is_empty() {
                lowering.pending_kwnames = Some(names);
            }
            let call = PyInstruction {
                opname: "CALL".to_owned(),
                arg: Some(count as i64),
                argval: serde_json::json!(count),
                argrepr: String::new(),
                offset: instruction.offset,
            };
            return lower_inst(lowering, &call, block);
        }
        // `f(*xs)`.
        "CALL_FUNCTION_EX" => {
            let sequence = lowering.pop(instruction)?;
            let Some(callee) = lowering.pop_callee() else {
                return Err(lowering.refuse(Some(instruction), "a star call with no callee"));
            };
            let callee = match callee {
                Callee::Stdlib(member) => StarCallee::Stdlib(member),
                Callee::Static(name) => StarCallee::Static(name),
                other => {
                    return Err(lowering.refuse(
                        Some(instruction),
                        format!("a star call to {other:?}"),
                    ));
                }
            };
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallStar {
                dst,
                callee,
                sequence,
            });
            lowering.push(dst);
        }
        "BUILD_SLICE" => {
            let Some(argc) = instruction.arg.and_then(|value| usize::try_from(value).ok()) else {
                return Err(lowering.refuse(Some(instruction), "BUILD_SLICE missing its count"));
            };
            if argc != 2 && argc != 3 {
                return Err(lowering.refuse(
                    Some(instruction),
                    format!("BUILD_SLICE with {argc} operands"),
                ));
            }
            let is_none = |lowering: &Lowering<'_>, value: ValueId| {
                lowering.func.block(block).insts.iter().any(|inst| {
                    matches!(inst, Inst::Const { dst, value: Const::None } if *dst == value)
                })
            };
            let (step, step_none) = match argc {
                3 => {
                    let step = lowering.pop(instruction)?;
                    let omitted = is_none(lowering, step);
                    (step, omitted)
                }
                _ => {
                    let step = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::Const {
                        dst: step,
                        value: Const::Int(1),
                    });
                    (step, true)
                }
            };
            let end = lowering.pop(instruction)?;
            let end_none = is_none(lowering, end);
            let start = lowering.pop(instruction)?;
            let start_none = is_none(lowering, start);

            // A placeholder stands where CPython's slice object would. Nothing
            // reads it: the subscript recognises it and takes the parts.
            let marker = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::Const {
                dst: marker,
                value: Const::None,
            });
            let slice = PendingSlice { start, end, step, start_none, end_none, step_none };
            lowering.pending_slice = Some((marker, slice));
            lowering.slice_parts.insert(marker, slice);
            lowering.push(marker);
        }
        "BINARY_SUBSCR" => {
            let index = lowering.pop(instruction)?;
            let container = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            if let Some((items, slices)) = lowering.index_tuples.get(&index).cloned() {
                lowering.func.block_mut(block).insts.push(Inst::IndexTuple {
                    dst,
                    container,
                    items,
                    slices,
                });
                lowering.push(dst);
                return Ok(());
            }
            // `x[..., None]`, `x[None, ...]`: a folded tuple constant. Each
            // element becomes its own constant, as a `BUILD_TUPLE` would have
            // pushed it.
            if let Some(elements) = lowering.ellipsis_tuples.get(&index).cloned() {
                let mut items = Vec::with_capacity(elements.len() * 3);
                let mut slices = Vec::with_capacity(elements.len());
                for element in elements {
                    let value = lowering.func.new_value();
                    let ellipsis = matches!(&element, Const::Str(text) if text == ELLIPSIS_MARK);
                    let constant = if ellipsis { Const::Str("Ellipsis".to_owned()) } else { element };
                    lowering.func.block_mut(block).insts.push(Inst::Const { dst: value, value: constant });
                    items.extend([value, value, value]);
                    slices.push(ellipsis);
                }
                lowering.func.block_mut(block).insts.push(Inst::IndexTuple {
                    dst,
                    container,
                    items,
                    slices,
                });
                lowering.push(dst);
                return Ok(());
            }
            // A `BUILD_SLICE` immediately before this one leaves its parts
            // rather than a value, and this is where they land.
            match lowering.pending_slice.take() {
                Some((marker, slice)) if marker == index => {
                    lowering.func.block_mut(block).insts.push(Inst::Slice {
                        dst,
                        container,
                        start: slice.start,
                        end: slice.end,
                        step: slice.step,
                        start_none: slice.start_none,
                        end_none: slice.end_none,
                        step_none: slice.step_none,
                    });
                }
                Some(_) => {
                    return Err(lowering.refuse(
                        Some(instruction),
                        "a slice that is not consumed by the subscript after it",
                    ));
                }
                None => {
                    lowering.func.block_mut(block).insts.push(Inst::Subscript {
                        dst,
                        container,
                        index,
                    });
                }
            }
            lowering.push(dst);
        }
        // `[value, container, index]` on the stack, top last.
        // `del c[k]`. A slice without a step is `c[a:b] = []`; anything else
        // is a `__delitem__` call, which a class's own method answers through
        // ordinary dispatch and a list or dict answers in its method emitter.
        "DELETE_SUBSCR" => {
            let index = lowering.pop(instruction)?;
            let container = lowering.pop(instruction)?;
            if lowering.pending_slice.as_ref().is_some_and(|(marker, _)| *marker == index) {
                let (_, slice) = lowering.pending_slice.take().expect("checked above");
                {
                    if !slice.step_none {
                        return Err(lowering.refuse(Some(instruction), "deleting a stepped slice is not supported"));
                    }
                    let (start, end, start_none, end_none) = (slice.start, slice.end, slice.start_none, slice.end_none);
                    let value = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::BuildSeq { dst: value, items: Vec::new(), tuple: false });
                    lowering.func.block_mut(block).insts.push(Inst::SetSlice {
                        container, start, end, value, start_none, end_none,
                    });
                    return Ok(());
                }
            }
            if lowering.index_tuples.contains_key(&index) {
                return Err(lowering.refuse(Some(instruction), "deleting through a multi-axis index is not supported"));
            }
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallMethod {
                dst,
                obj: container,
                name: "__delitem__".to_owned(),
                args: vec![index],
                kwnames: Vec::new(),
                generator: false,
            });
        }
        "STORE_SUBSCR" => {
            let index = lowering.pop(instruction)?;
            let container = lowering.pop(instruction)?;
            let value = lowering.pop(instruction)?;
            // A slice object on the index is `xs[a:b:c] = v`, whose third
            // bound `SetSubscript` cannot carry. Refusing it beats storing
            // through the marker -- a `Const None` at the subscript, which
            // would silently write element zero. The step-less form does not
            // come through here: 3.12 emits `STORE_SLICE` for it, above.
            if let Some((marker, _)) = &lowering.pending_slice {
                if *marker == index {
                    return Err(lowering.refuse(
                        Some(instruction),
                        "a stepped slice assignment is not supported",
                    ));
                }
            }
            // `w[:, 0] = v`, and the store half of `w[:, 0] += v`. The index is
            // a placeholder, so storing through it would write element zero.
            if lowering.index_tuples.contains_key(&index) {
                return Err(lowering.refuse(
                    Some(instruction),
                    "assignment through a multi-axis slice is not supported",
                ));
            }
            lowering.func.block_mut(block).insts.push(Inst::SetSubscript {
                container,
                index,
                value,
            });
        }
        // `{"a": 1, "b": 2}`: the keys arrive as one tuple constant on top of
        // the values, rather than interleaved as `BUILD_MAP` has them.
        "BUILD_CONST_KEY_MAP" => {
            let count = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            let keys = lowering.pop(instruction)?;
            if lowering.stack.len() < count {
                return Err(lowering.refuse(Some(instruction), "map has too few values"));
            }
            let values = lowering.stack.split_off(lowering.stack.len() - count);
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::BuildConstKeyMap { dst, keys, values });
            lowering.push(dst);
        }
        // `GET_YIELD_FROM_ITER` is the same instruction: a generator is already
        // its own iterator and passes through, which is what the lattice says
        // about `GetIter` too, so `yield from` sets its sub-iterator up exactly
        // the way a `for` loop does.
        "GET_ITER" | "GET_YIELD_FROM_ITER" => {
            let iterable = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::GetIter { dst, iterable });
            lowering.iter_values.insert(dst);
            lowering.push(dst);
        }
        "GET_AWAITABLE" => {
            let awaitable = lowering.pop(instruction)?;
            let src = if lowering.symbols.is_class_member("__await__") {
                let awaited = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::CallMethod {
                    dst: awaited,
                    obj: awaitable,
                    name: "__await__".to_owned(),
                    args: Vec::new(),
                    kwnames: Vec::new(),
                    generator: false,
                });
                awaited
            } else {
                awaitable
            };
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::GetIter { dst, iterable: src });
            lowering.iter_values.insert(dst);
            lowering.push(dst);
        }
        "GET_AITER" => {
            let iterable = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::CallMethod {
                    dst,
                    obj: iterable,
                    name: "__aiter__".to_owned(),
                    args: Vec::new(),
                    kwnames: Vec::new(),
                    generator: false,
                });
            lowering.push(dst);
        }
        "GET_ANEXT" => {
            let aiter = *lowering.stack.last().ok_or_else(|| {
                lowering.refuse(Some(instruction), "GET_ANEXT with empty stack")
            })?;
            let next_val = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::CallMethod {
                    dst: next_val,
                    obj: aiter,
                    name: "__anext__".to_owned(),
                    args: Vec::new(),
                    kwnames: Vec::new(),
                    generator: false,
                });
            let src = if lowering.symbols.is_class_member("__await__") {
                let awaited = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::CallMethod {
                    dst: awaited,
                    obj: next_val,
                    name: "__await__".to_owned(),
                    args: Vec::new(),
                    kwnames: Vec::new(),
                    generator: false,
                });
                awaited
            } else {
                next_val
            };
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::GetIter { dst, iterable: src });
            lowering.iter_values.insert(dst);
            lowering.push(dst);
        }
        // Pops the iterator the exhausted edge carried through. Purely a stack
        // effect -- there is nothing to emit.
        "END_FOR" => {
            lowering.pop(instruction)?;
        }
        // The end of a `yield from`: the exhausted edge arrived carrying the
        // sub-iterator with the result on top of it, and this drops the
        // sub-iterator, leaving the result as the expression's value. Also
        // purely a stack effect -- reaching *under* the top, which in SSA is
        // a removal rather than any code.
        "END_SEND" => {
            let result = lowering.pop(instruction)?;
            lowering.pop(instruction)?;
            lowering.push(result);
        }
        // `obj.name`. In 3.12 a *method* call carries the same opcode with bit 0
        // set on the oparg, and that case is refused rather than lowered: the
        // emitter picks between an instance attribute, a string method, a path
        // method and a module member by reading the receiver's tag, and sending
        // `s.upper()` into instance-attribute lookup would trap at runtime.
        // Every mis-routable receiver reaches attributes as a method call, so
        // refusing the bit is what makes the rest safe.
        "LOAD_ATTR" | "LOAD_METHOD" => {
            let is_method = instruction.opname == "LOAD_METHOD"
                || instruction.arg.is_some_and(|arg| arg & 1 == 1);
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "attribute without a name"));
            };
            // `m.thing`: the load that named the module left a marker instead of
            // a value, so this resolves the member and binds it as if it had
            // been named directly. Before the method-bit check, because
            // `os.path.join(...)` sets that bit and is not a method call.
            if let Some(Callee::ModuleRef(source)) = lowering.last_callee().cloned() {
                lowering.callees.pop();
                return lower_module_member(lowering, instruction, block, &source, &name);
            }
            if lowering.last_callee() == Some(&Callee::ObjectType) {
                lowering.callees.pop();
                let _placeholder = lowering.pop(instruction)?;
                if !is_method || name != "__setattr__" {
                    return Err(lowering.refuse(Some(instruction),
                        "object.__setattr__ is supported only as a direct call"));
                }
                lowering.push_callee(Callee::ObjectSetattr);
                return Ok(());
            }
            // __class__ is a value even in CPython's method-call spelling.
            // Calling it invokes the class constructor, not an instance method.
            if name == "__class__" && !lowering.symbols.is_class_member(&name) {
                let obj = lowering.pop(instruction)?;
                if is_method { lowering.push_callee(Callee::Unresolved); }
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::GetAttr { dst, obj, name });
                lowering.push(dst);
                return Ok(());
            }
            // A `PUSH_NULL` directly below means this load *is* the callee of
            // the call that follows: CPython emits the marker only where a
            // callable is about to be loaded, and any load that resolved one
            // would have replaced it. That is the other spelling of a method
            // call -- 3.12 sets the method bit for `xs.count(1)` but not for
            // `sep.join(parts)` or a method on a global -- and without it those
            // reached `CALL` with the marker still pending and the unit was
            // refused for an indirect call it does not have.
            // `C.member(...)`: the load that named the class left a *callee*
            // rather than a value, and a member reached through the class is
            // still a method call -- what changes is only what it binds, which
            // codegen decides from the declaration. So the class becomes an
            // ordinary class value under the arguments, exactly where an
            // instance receiver would be, and the two call forms `C.s()` and
            // `C().s()` meet in one place instead of two.
            if is_method && class_callee_fresh {
                if let Some(Callee::Class(qualname)) = lowering.last_callee().cloned() {
                    lowering.callees.pop();
                    let dst = lowering.func.new_value();
                    lowering
                        .func
                        .block_mut(block)
                        .insts
                        .push(Inst::ClassRef { dst, name: qualname });
                    lowering.push(dst);
                    lowering.push_callee(Callee::Method(name));
                    return Ok(());
                }
            }
            // Only the *bit* decides, and a pending `PUSH_NULL` marker does
            // not. CPython sets bit 0 on exactly the attribute load that is a
            // call's callee (`NULL|self + join`), and it emits the standalone
            // `PUSH_NULL` before evaluating a callee expression that is
            // something else -- so `self.splines[i](t)` is `PUSH_NULL`,
            // `LOAD_ATTR splines` with the bit *clear*, a subscript, and then
            // the call. Reading the marker as "this load heads the call" turned
            // that into `self.splines(...)` and refused the unit for a method
            // no class has. The marker still resolves at `CALL`, where
            // `Callee::Unresolved` lowers to a call through a value -- which is
            // what a callee that is not an attribute load actually is.
            // `C.attr` with no method bit while `C` is a pending callee:
            // `PUSH_NULL; LOAD_NAME C` read as a constructor call, but the
            // callee is an expression built from the class --
            // `C.registry["x"](...)`. The class is a value after all, and the
            // marker it consumed goes back for the call that follows.
            if !is_method && class_callee_fresh {
                if let Some(Callee::Class(qualname)) = lowering.last_callee().cloned() {
                    lowering.callees.pop();
                    lowering.push_callee(Callee::Unresolved);
                    let class = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::ClassRef { dst: class, name: qualname });
                    let dst = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::GetAttr { dst, obj: class, name });
                    lowering.push(dst);
                    return Ok(());
                }
            }
            if is_method {
                // The receiver goes back on the stack under the arguments the
                // following `CALL` will push, and the name becomes the pending
                // callee -- the shape the emitter uses, so `CALL` can pop the
                // arguments and then the receiver.
                lowering.push_callee(Callee::Method(name));
                return Ok(());
            }
            let obj = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering
                .func
                .block_mut(block)
                .insts
                .push(Inst::GetAttr { dst, obj, name });
            lowering.push(dst);
        }
        "STORE_ATTR" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "attribute without a name"));
            };
            let obj = lowering.pop(instruction)?;
            let val = lowering.pop(instruction)?;
            lower_attribute_store(lowering, instruction, block, obj, name, val)?;
        }
        "DELETE_ATTR" => {
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "attribute without a name"));
            };
            let obj = lowering.pop(instruction)?;
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::CallMethod {
                dst, obj, name: format!("$pyib$del${name}"), args: Vec::new(), kwnames: Vec::new(), generator: false,
            });
        }
        // `super().name(...)`, which arrives as three loads and this.
        //
        // The three operands are the `super` builtin, the `__class__` cell and
        // `self`; the first two are markers here -- pyib resolves the base at
        // compile time, so there is no super *object* to build -- and the third
        // is the receiver the call needs. It stays on the value stack under the
        // arguments, which is where `Callee::Method` leaves one too.
        "LOAD_SUPER_ATTR" => {
            let flags = instruction.arg.unwrap_or(0);
            // Bit 1 says `super(C, self)`, which can name any class -- including
            // one that is not an ancestor at all -- and so is a different
            // question from "the next class along". Refused rather than
            // guessed.
            if flags & 2 != 0 {
                return Err(lowering.refuse(
                    Some(instruction),
                    "super(C, self) is not supported; use the zero-argument super()",
                ));
            }
            let Some(name) = name_of(instruction) else {
                return Err(lowering.refuse(Some(instruction), "LOAD_SUPER_ATTR without a name"));
            };
            let obj = lowering.pop(instruction)?;
            let _class_marker = lowering.pop(instruction)?;
            let _super_marker = lowering.pop(instruction)?;
            lowering.push(obj);
            lowering.push_callee(Callee::Super(name));
        }
        // Source genexps pass their enclosing cells as hidden frame parameters.
        "SOURCE_MAKE_GENERATOR" => {
            let count = instruction.arg.unwrap_or(0).max(0) as usize;
            let name = name_of(instruction).ok_or_else(|| {
                lowering.refuse(Some(instruction), "source generator construction requires a unit name")
            })?;
            if !lowering.symbols.is_generator(&name) || lowering.stack.len() < count {
                return Err(lowering.refuse(Some(instruction), "invalid source generator construction"));
            }
            let args = lowering.stack.split_off(lowering.stack.len() - count);
            let dst = lowering.func.new_value();
            lowering.func.block_mut(block).insts.push(Inst::MakeGenerator {
                dst, func: name, args, kwnames: Vec::new(),
            });
            lowering.push(dst);
        }
        // A `def`. The oparg is a flag set, each bit meaning one more operand
        // was pushed *below* the code object; the two refused here are the two
        // the emitter refuses, so a program that compiles one way compiles the
        // other.
        "MAKE_FUNCTION" => {
            let flags = instruction.arg.unwrap_or(0);
            let code = lowering.pop(instruction)?;
            // The closure tuple sits directly under the code object: CPython
            // pushes defaults, kwdefaults, annotations, closure, code, in that
            // order, so this pop has to come before the two below.
            let cells = match flags & 0x08 != 0 {
                true => Some(lowering.pop(instruction)?),
                false => None,
            };
            // 0x04 annotations are erased. 0x01 defaults are the tuple the
            // program built at the `def` -- captured rather than dropped, so
            // codegen can store it where a call that omits the parameter reads
            // it back. This is the runtime counterpart of what
            // `collect_function_defaults` records for a *constant* tuple: a
            // global default (`def f(bodies=SYSTEM)`) never reaches
            // `MAKE_FUNCTION` as a constant, but the tuple on the stack here is
            // exactly the value CPython would keep in the function object.
            if flags & 0x04 != 0 {
                lowering.pop(instruction)?;
            }
            let kwdefaults = if flags & 0x02 != 0 { Some(lowering.pop(instruction)?) } else { None };
            if kwdefaults.is_some() && !lowering.unit.is_module_body {
                return Err(lowering.refuse(Some(instruction), "keyword defaults on nested functions require per-function storage, which is not supported"));
            }
            if kwdefaults.is_some() && lowering.unit.instructions.iter().any(|jump| {
                jump.opname.contains("JUMP_BACKWARD") && jump.offset > instruction.offset
                    && jump.argval.as_u64().is_some_and(|target| target as usize <= instruction.offset)
            }) {
                return Err(lowering.refuse(Some(instruction), "keyword defaults on repeatedly defined functions are not supported"));
            }
            let defaults = match flags & 0x01 != 0 {
                true => Some(lowering.pop(instruction)?),
                false => None,
            };
            // The code object's name is the bare function name; resolve it
            // against this module so the `MakeFunction` carries the qualname the
            // compile-time function index is keyed on.
            let name = lowering
                .func
                .blocks
                .iter()
                .flat_map(|block| &block.insts)
                .find_map(|inst| match inst {
                    Inst::Const { dst, value: Const::CodeObject(name) } if *dst == code => {
                        Some(name.clone())
                    }
                    _ => None,
                })
                .ok_or_else(|| {
                    lowering.refuse(Some(instruction), "MAKE_FUNCTION without a code object")
                })?;
            // A nested `def` is a unit of its own, keyed by CPython's
            // *qualname* -- `outer.<locals>.inner` inside a function. The code
            // object's repr carries only the bare `inner`, so the enclosing
            // unit supplies the rest. Resolving the bare name against the
            // module instead produced `__main__:inner`, which names nothing, so
            // the function value carried an index the `CallValue` switch had no
            // case for and calling a nested function trapped with "value is not
            // a callable function".
            //
            // The same composition `analysis.rs` does when it reads defaults
            // off a `MAKE_FUNCTION`, and for the same reason.
            let qualified = nested_unit_name(lowering, &name)
                .unwrap_or_else(|| lowering.symbols.resolve(&lowering.unit.module, &name));
            let qualified = resolve_unit_instance(lowering, &qualified);
            let dst = lowering.func.new_value();
            let is_genexp = name == "<genexpr>";
            let genexp_cells = cells.filter(|_| is_genexp && lowering.symbols.is_generator(&qualified));
            let inst = match cells {
                // A closing genexp: the generator is built at its call, with
                // the cells as a parameter, so its value is a placeholder.
                Some(_) if genexp_cells.is_some() => Inst::Const { dst, value: Const::None },
                Some(cells) => {
                    // Constant defaults (`def inc(step=1)`) are the ones the
                    // compile-time collector records for the unit, so the
                    // closure needs no stored tuple of its own.
                    let constant_defaults = defaults.is_none_or(|value| {
                        lowering.func.blocks.iter().flat_map(|block| &block.insts)
                            .any(|inst| matches!(inst, Inst::Const { dst, .. } if *dst == value))
                    });
                    if !constant_defaults || kwdefaults.is_some() {
                        return Err(lowering.refuse(
                            Some(instruction),
                            "a closure with default arguments is not supported",
                        ));
                    }
                    Inst::MakeClosure { dst, func: qualified.clone(), cells }
                }
                None => Inst::MakeFunction { dst, func: qualified.clone(), defaults, kwdefaults },
            };
            lowering.func.block_mut(block).insts.push(inst);
            lowering.push(dst);
            // A generator function's value is *built*, never run -- and a genexp
            // is exactly that shape, called immediately by the convention the
            // `CALL` arm below closes. Recording it here rather than reading the
            // shape at the `CALL` is what keeps a pending callee of an
            // *enclosing* call (`sum` in `sum(x * x for x in xs)`) out of the
            // way: by the time that call arrives there is no guessing about
            // which callee stack slot it belongs to.
            if is_genexp && lowering.symbols.is_generator(&qualified) {
                lowering.pending_genexp.push(PendingGenexp {
                    value: dst,
                    func: qualified,
                    cells: genexp_cells,
                });

            }
        }
        // Names the trailing arguments of the next `CALL`, with no stack
        // effect of its own.
        "KW_NAMES" => {
            let names = instruction
                .argval
                .as_array()
                .ok_or_else(|| {
                    lowering.refuse(Some(instruction), "KW_NAMES operand is not a tuple")
                })?
                .iter()
                .map(|value| {
                    value.as_str().map(str::to_owned).ok_or_else(|| {
                        lowering.refuse(Some(instruction), "KW_NAMES entry is not a string")
                    })
                })
                .collect::<Result<Vec<_>, _>>()?;
            lowering.pending_kwnames = Some(names);
        }
        "CALL" | "CALL_FUNCTION" | "CALL_METHOD" => {
            let argc = instruction
                .arg
                .and_then(|value| usize::try_from(value).ok())
                .unwrap_or(0);
            if lowering.stack.len() < argc {
                // A builtin or class passed as an argument -- `sorted(xs,
                // key=len)` -- was pushed as a pending callee, not a value, so
                // the stack is short. Name that rather than the count.
                let value_callee = lowering.callees.iter().rev().find_map(|pending| match &pending.callee {
                    Callee::Builtin(builtin) => Some(format!("builtin '{}'", builtin.name())),
                    Callee::Class(name) => Some(format!("class '{name}'")),
                    _ => None,
                });
                return Err(lowering.refuse(
                    Some(instruction),
                    match value_callee {
                        Some(what) => format!("{what} is used as a value, which needs an indirect call"),
                        None => "call has too few arguments".to_owned(),
                    },
                ));
            }
            let mut args = lowering.stack.split_off(lowering.stack.len() - argc);
            let mut kwnames = lowering.pending_kwnames.take().unwrap_or_default();
            if kwnames.len() > args.len() {
                return Err(lowering.refuse(Some(instruction), "more keyword names than arguments"));
            }
            // A genexp's `CALL 0`, closing the construction its
            // `MAKE_FUNCTION` opened. The callable is the thing two below and
            // the iterator is the thing one below -- the same no-NULL
            // convention a decorator uses -- but what makes the shape safe to
            // read here is the *record*, not the convention: the value two
            // below has to be exactly the one the `MAKE_FUNCTION` pushed,
            // which cannot be true of any other call. Nothing else may be
            // consumed: the callee still pending belongs to an enclosing call
            // (`sum` in `sum(x * x for x in xs)`) or to the NULL marker a
            // module-level genexp pushes, and both stay put.
            //
            // A zero-argument call whose shape does not match leaves the
            // record alone rather than clearing it: the iterable's own
            // computation can hold a zero-argument call (`tick()`), and the
            // record's value id cannot match anything but its own genexp.
            // A method call with no arguments on the genexp's iterable --
            // `c for c in "a b".split()` -- leaves the same stack shape: the
            // genexp's function, then the receiver. Its callee was pushed with
            // the receiver already on the stack, so a pending callee at the
            // current height is this call's own and the genexp stays open.
            let closes_genexp = argc == 0
                && kwnames.is_empty()
                && !lowering
                    .callees
                    .last()
                    .is_some_and(|pending| pending.value_height == lowering.stack.len())
                && lowering.stack.len() >= 2
                && lowering
                    .pending_genexp
                    .last()
                    .is_some_and(|pending| {
                        pending.value == lowering.stack[lowering.stack.len() - 2]
                    });
            if closes_genexp {
                let pending =
                    lowering.pending_genexp.pop().expect("matched the top record above");
                let iterable = lowering.pop(instruction)?;
                // The function value itself: consumed by the call, as CPython's
                // stack effect says, and never read again.
                lowering.pop(instruction)?;
                let dst = lowering.func.new_value();
                let mut args = vec![iterable];
                args.extend(pending.cells);
                lowering.func.block_mut(block).insts.push(Inst::MakeGenerator {
                    dst,
                    func: pending.func,
                    args,
                    kwnames,
                });
                lowering.push(dst);
                return Ok(());
            }
            // `min(xs, key=f)` / `max(a, b, key=f)`: the key rides the same
            // field a keyed `sorted` uses. Several positional values are one
            // list, built here, so codegen sees the iterable form only.
            if !kwnames.is_empty()
                && matches!(
                    lowering.callees.last().map(|pending| &pending.callee),
                    Some(Callee::Builtin(Builtin::Min | Builtin::Max))
                )
            {
                let builtin = match lowering.pop_callee() {
                    Some(Callee::Builtin(builtin)) => builtin,
                    _ => unreachable!("checked above"),
                };
                let named: Vec<ValueId> = args.split_off(args.len() - kwnames.len());
                let mut key: Option<ValueId> = None;
                let mut default: Option<ValueId> = None;
                for (name, value) in kwnames.iter().zip(named.iter()) {
                    match name.as_str() {
                        "key" if key.is_none() => key = Some(*value),
                        "default" if default.is_none() => default = Some(*value),
                        other => {
                            return Err(lowering.refuse(
                                Some(instruction),
                                format!("'{}' keyword argument '{other}' is not supported", builtin.name()),
                            ));
                        }
                    }
                }
                if default.is_some() && args.len() > 1 {
                    return Err(lowering.refuse(
                        Some(instruction),
                        format!("Cannot specify a default for {}() with multiple positional arguments", builtin.name()),
                    ));
                }
                let iterable = match args.len() {
                    0 => {
                        return Err(lowering.refuse(
                            Some(instruction),
                            format!("{}() expected at least 1 argument, got 0", builtin.name()),
                        ))
                    }
                    1 => args[0],
                    _ => {
                        let list = lowering.func.new_value();
                        lowering.func.block_mut(block).insts.push(Inst::BuildSeq {
                            dst: list,
                            items: args.clone(),
                            tuple: false,
                        });
                        list
                    }
                };
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::CallBuiltin {
                    dst,
                    builtin,
                    args: vec![iterable],
                    key,
                    reverse: None,
                    sep: None,
                    end: default,
                });
                lowering.push(dst);
                return Ok(());
            }
            // `sorted(xs, key=f, reverse=flag)` is the one builtin call that
            // takes keywords, so its named arguments are read off here rather
            // than refused with every other builtin's. The keyword *values*
            // ride the tail of the ordinary argument list, named by
            // `KW_NAMES`; both are kept as values -- the callable because that
            // is what a function argument is, the flag because truthiness is
            // decided at runtime like any `if`.
            if matches!(
                lowering.callees.last().map(|pending| &pending.callee),
                Some(Callee::Builtin(Builtin::Sorted))
            ) {
                let _sorted = lowering.pop_callee();
                let named: Vec<ValueId> = args.split_off(args.len() - kwnames.len());
                let mut key: Option<ValueId> = None;
                let mut reverse: Option<ValueId> = None;
                for (name, value) in kwnames.iter().zip(named.iter()) {
                    match name.as_str() {
                        "key" if key.is_none() => key = Some(*value),
                        "reverse" if reverse.is_none() => reverse = Some(*value),
                        "key" | "reverse" => {
                            return Err(lowering.refuse(
                                Some(instruction),
                                format!("sorted() got multiple values for '{name}'"),
                            ));
                        }
                        other => {
                            return Err(lowering.refuse(
                                Some(instruction),
                                format!("'sorted' has no keyword argument '{other}'"),
                            ));
                        }
                    }
                }
                if args.len() != 1 {
                    return Err(lowering.refuse(
                        Some(instruction),
                        format!(
                            "sorted() takes exactly one positional argument, got {}",
                            args.len()
                        ),
                    ));
                }
                let sequence = args[0];
                let dst = lowering.func.new_value();
                lowering.func.block_mut(block).insts.push(Inst::CallBuiltin {
                    dst,
                    builtin: Builtin::Sorted,
                    args: vec![sequence],
                    key,
                    reverse,
                    sep: None,
                    end: None,
                });
                lowering.push(dst);
                return Ok(());
            }
            // A `CALL` with nothing pending is CPython's other calling
            // convention, and `@decorator` is what emits it: the callable is
            // pushed with *no* `PUSH_NULL`, so the slot that would hold the
            // NULL holds the decorated function instead, and `CALL 0` means
            // "call the thing two below with the thing one below as its only
            // argument". Every shape that pushes a NULL leaves a pending callee
            // here, so an empty callee stack is exactly this convention and not
            // a stack the lowerer lost track of -- and the refusal is kept for
            // when the two values it needs are not there, which is what losing
            // track would actually look like.
            //
            // Restricted to an *empty* callee stack rather than to "nothing
            // that fits this call": a pending callee belonging to an enclosing
            // call sits at an offset each shape measures differently -- a
            // method leaves its receiver on the value stack, an exception class
            // leaves the class -- and reading through one to find this call's
            // callable would be guessing at that offset. A decorator applied
            // inside another call's arguments keeps refusing.
            if lowering.callees.is_empty() {
                if lowering.stack.len() < 2 {
                    return Err(lowering.refuse(Some(instruction), "call with no resolved callee"));
                }
                if !kwnames.is_empty() {
                    return Err(lowering.refuse(
                        Some(instruction),
                        "keyword arguments on a call with no NULL marker",
                    ));
                }
                let first = lowering.pop(instruction)?;
                let callee = lowering.pop(instruction)?;
                args.insert(0, first);
                let dst = lowering.func.new_value();
                lowering
                    .func
                    .block_mut(block)
                    .insts
                    .push(Inst::CallValue { dst, callee, args, kwnames });
                lowering.push(dst);
                return Ok(());
            }
            let Some(callee) = lowering.pop_callee() else {
                return Err(lowering.refuse(Some(instruction), "call with no resolved callee"));
            };
            // Only the call shapes that reach `bind_call_arguments`, and the
            // stdlib call whose registry validates keywords, can take names. A
            // builtin with keywords (`print(x, sep="")`) is what the emitter
            // refuses too, and `range` has no named parameters. A value callee
            // is allowed because it may be a class, and the emitter's
            // `emit_value_call` passes keywords to the constructor it dispatches
            // to.
            // `print(x, sep=..., end=...)`: the two keywords `print` takes,
            // and ordinary Python. They are pulled off the argument list here
            // rather than refused, and travel on the instruction beside the
            // values to print.
            let mut print_sep = None;
            let mut print_end = None;
            if matches!(callee, Callee::Builtin(Builtin::Print))
                && !kwnames.is_empty()
                && kwnames.iter().all(|name| name == "sep" || name == "end")
            {
                for (name, value) in kwnames.iter().zip(args.iter().rev().take(kwnames.len()).collect::<Vec<_>>().into_iter().rev()) {
                    match name.as_str() {
                        "sep" => print_sep = Some(*value),
                        _ => print_end = Some(*value),
                    }
                }
                args.truncate(args.len() - kwnames.len());
                kwnames.clear();
            }
            if matches!(callee, Callee::BuildClass) {
                if let Some(pos) = kwnames.iter().position(|n| n == "metaclass") {
                    let arg_idx = args.len() - kwnames.len() + pos;
                    let meta = &args[arg_idx];
                    let is_abc_name = |name: &str| {
                        name == "ABCMeta" || name.ends_with(":ABCMeta") || name.ends_with(".ABCMeta")
                    };
                    let is_abc_meta = lowering
                        .func
                        .blocks
                        .iter()
                        .flat_map(|b| &b.insts)
                        .any(|inst| match inst {
                            Inst::Const { dst, value: Const::Int(-0x5A_B4_C3_D2) } if dst == meta => {
                                true
                            }
                            Inst::ClassRef { dst, name } if dst == meta => {
                                is_abc_name(name) || lowering.symbols.is_class(name)
                            }
                            Inst::LoadGlobal { dst, name }
                            | Inst::ImportFrom { dst, name, .. }
                            | Inst::ModuleMember { dst, qualified: name, .. }
                            | Inst::GetAttr { dst, name, .. }
                                if dst == meta =>
                            {
                                is_abc_name(name)
                            }
                            Inst::LoadLocal { dst, local } if dst == meta => {
                                lowering
                                    .func
                                    .locals
                                    .get(local.0 as usize)
                                    .is_some_and(|n| is_abc_name(n))
                            }
                            _ => false,
                        });
                    if is_abc_meta {
                        args.remove(arg_idx);
                        kwnames.remove(pos);
                    }
                }
            }
            if !kwnames.is_empty()
                && !matches!(
                    callee,
                    Callee::Static(_)
                        | Callee::Class(_)
                        | Callee::ExcClassValue
                        | Callee::BuildClass
                        | Callee::Method(_)
                        | Callee::Super(_)
                        | Callee::Unresolved
                        | Callee::Stdlib(_)
                )
            {
                // `open` is the one builtin worth a specific message: its
                // fmtparams are the most common way a keyword reaches a builtin
                // call, and the generic refusal says nothing about which.
                if matches!(callee, Callee::Builtin(Builtin::Open)) {
                    return Err(lowering.refuse(
                        Some(instruction),
                        "open() takes a path and a mode; newline=, encoding= and buffering= \
                         are not modelled",
                    ));
                }
                return Err(lowering.refuse(
                    Some(instruction),
                    "keyword arguments are only supported on user functions, classes and methods",
                ));
            }
            let dst = lowering.func.new_value();
            let mut init_subclass: Option<(String, Vec<ValueId>, Vec<String>)> = None;
            let inst = match callee {
                // Calling a generator function runs none of it: it reserves a
                // frame and leaves it suspended, so it is its own instruction
                // rather than a call whose callee happens to be one.
                Callee::Static(name)
                    if lowering.symbols.is_generator(&name)
                        || lowering
                            .symbols
                            .is_generator(&lowering.symbols.resolve(&lowering.unit.module, &name)) =>
                {
                    Inst::MakeGenerator { dst, func: name, args, kwnames }
                }
                Callee::Static(name) => Inst::CallStatic { dst, func: name, args, kwnames },
                // `__exit__(None, None, None)` comes out as `CALL 2`, not
                // `CALL 3`: 3.12 counts arguments *after* the callable and its
                // self slot, and here the first `None` sits in the self slot.
                // So two more values come off beyond the counted arguments --
                // that `None`, and the manager standing in for `__exit__`.
                Callee::ContextExit => {
                    let _self_slot = lowering.pop(instruction)?;
                    let manager = lowering.pop(instruction)?;
                    Inst::ContextExit { dst, manager }
                }
                Callee::AsyncContextExit => {
                    let self_slot = lowering.pop(instruction)?;
                    let manager = lowering.pop(instruction)?;
                    // 3.12/3.13 emit CALL 2 with the first None in self_slot;
                    // 3.14/3.15 emit CALL 3 with the duplicated manager copy
                    // in self_slot and all three arguments in `args`.
                    let call_args = if args.len() == 2 {
                        let mut call_args = Vec::with_capacity(3);
                        call_args.push(self_slot);
                        call_args.extend(args);
                        call_args
                    } else {
                        args
                    };
                    Inst::CallMethod {
                        dst,
                        obj: manager,
                        name: "__aexit__".to_owned(),
                        args: call_args,
                        kwnames,
                        generator: false,
                    }
                }
                // The class was pushed as a value, so it comes back off the
                // stack beneath the arguments that were just taken.
                Callee::ExcClassValue => {
                    let cls = lowering.pop(instruction)?;
                    if kwnames.is_empty() {
                        Inst::MakeExc { dst, cls, args }
                    } else {
                        Inst::CallValue {
                            dst,
                            callee: cls,
                            args,
                            kwnames,
                        }
                    }
                }
                // `assert cond, msg`: the message rides in the self slot -- on
                // the stack above the class -- and is never counted as an
                // argument. `LOAD_ASSERTION_ERROR` pushes no `PUSH_NULL`, so a
                // message-less `assert` never reaches a `CALL` at all; the one
                // that does always has the message there to take.
                Callee::AssertionError => {
                    let msg = lowering.pop(instruction)?;
                    let cls = lowering.pop(instruction)?;
                    Inst::MakeExc {
                        dst,
                        cls,
                        args: vec![msg],
                    }
                }
                Callee::Class(class) => Inst::Construct { dst, class, args, kwnames },
                Callee::BuildClass => {
                    let kw_count = kwnames.len();
                    let kw_vals = if kw_count > 0 {
                        args[args.len() - kw_count..].to_vec()
                    } else {
                        Vec::new()
                    };
                    let pos_args = &args[..args.len() - kw_count];
                    let class = pos_args.get(1).and_then(|name| lowering.func.blocks.iter()
                        .flat_map(|block| &block.insts).find_map(|inst| match inst {
                            Inst::Const { dst, value: Const::Str(text) } if dst == name => Some(text.clone()),
                            _ => None,
                        })).ok_or_else(|| lowering.refuse(Some(instruction), "class creation requires a static class name"))?;
                    let qualified = lowering.symbols.resolve(&lowering.unit.module, &class);
                    if !lowering.unit.is_module_body || !lowering.symbols.is_class(&qualified) {
                        return Err(lowering.refuse(Some(instruction), "class creation requires a module-level native layout"));
                    }
                    if kwnames.iter().any(|n| n == "metaclass") {
                        return Err(lowering.refuse(Some(instruction), "unsupported metaclass keyword argument"));
                    }
                    init_subclass = Some((qualified.clone(), kw_vals, kwnames));
                    Inst::ClassRef { dst, name: qualified }
                }
                // `range(stop)`, `range(start, stop)`, `range(start, stop, step)`
                // -- normalised here so the defaults are ordinary IR values and
                // nothing downstream has to know they were implicit.
                Callee::Range => {
                    let one_of = |lowering: &mut Lowering<'_>, value: i64| {
                        let id = lowering.func.new_value();
                        lowering.func.block_mut(block).insts.push(Inst::Const {
                            dst: id,
                            value: Const::Int(value),
                        });
                        id
                    };
                    let (start, end, step) = match args.len() {
                        1 => {
                            let start = one_of(lowering, 0);
                            let step = one_of(lowering, 1);
                            (start, args[0], step)
                        }
                        2 => {
                            let step = one_of(lowering, 1);
                            (args[0], args[1], step)
                        }
                        3 => (args[0], args[1], args[2]),
                        other => {
                            return Err(lowering.refuse(
                                Some(instruction),
                                format!("range expects 1 to 3 arguments, got {other}"),
                            ));
                        }
                    };
                    Inst::MakeRange { dst, start, end, step }
                }
                Callee::Super(name) => {
                    let obj = lowering.pop(instruction)?;
                    Inst::CallSuper { dst, obj, name, args, kwnames, class: None }
                }
                Callee::ObjectType => {
                    return Err(lowering.refuse(Some(instruction), "calling 'object' is not supported"));
                }
                // A literal name is the raw `SetAttr` -- slot, `$dict` or
                // function attribute, with the name's tag facts -- and a name
                // known only at run time goes to the runtime's by-name store.
                Callee::ObjectSetattr => {
                    if args.len() != 3 || !kwnames.is_empty() {
                        return Err(lowering.refuse(Some(instruction),
                            "object.__setattr__ takes exactly three positional arguments"));
                    }
                    match const_str_value(lowering, args[1]) {
                        Some(name) => {
                            lowering.func.block_mut(block).insts.push(Inst::SetAttr { obj: args[0], name, val: args[2] });
                            Inst::Const { dst, value: Const::None }
                        }
                        None => Inst::CallMethod {
                            dst, obj: args[0], name: OBJECT_SETATTR.to_owned(), args: vec![args[1], args[2]],
                            kwnames: Vec::new(), generator: false,
                        },
                    }
                }
                // `xs.sort(key=f, reverse=r)` with no class's `sort` in sight:
                // `xs[:] = sorted(xs, key=f, reverse=r)`, which is what the list
                // method does -- a stable sort, in place, returning None.
                Callee::Method(name)
                    if name == "sort" && !kwnames.is_empty() && args.len() == kwnames.len()
                        && !lowering.symbols.is_class_member("sort")
                        && kwnames.iter().all(|k| k == "key" || k == "reverse") =>
                {
                    let obj = lowering.pop(instruction)?;
                    let mut key = None;
                    let mut reverse = None;
                    for (keyword, value) in kwnames.iter().zip(args.iter()) {
                        let slot = if keyword == "key" { &mut key } else { &mut reverse };
                        if slot.replace(*value).is_some() {
                            return Err(lowering.refuse(Some(instruction),
                                format!("sort() got multiple values for '{keyword}'")));
                        }
                    }
                    let sorted = lowering.func.new_value();
                    let none = lowering.func.new_value();
                    let insts = &mut lowering.func.block_mut(block).insts;
                    insts.push(Inst::CallBuiltin {
                        dst: sorted, builtin: Builtin::Sorted, args: vec![obj], key, reverse, sep: None, end: None,
                    });
                    insts.push(Inst::Const { dst: none, value: Const::None });
                    insts.push(Inst::SetSlice {
                        container: obj, start: none, end: none, value: sorted, start_none: true, end_none: true,
                    });
                    Inst::Const { dst, value: Const::None }
                }
                Callee::Method(name) => {
                    let obj = lowering.pop(instruction)?;
                    // `C.name(obj, ...)`: an instance method called through
                    // its class, which is how a subclass calls a base's
                    // implementation by name (`Base.__init__(self, x)`). It is
                    // `super()`'s call with the lookup starting at `C` and the
                    // first argument as the receiver.
                    if let Some(class) = unbound_method_class(lowering, obj, &name, args.len() - kwnames.len()) {
                        let mut args = args;
                        let receiver = args.remove(0);
                        lowering.func.block_mut(block).insts.push(Inst::CallSuper {
                            dst, obj: receiver, name, args, kwnames, class: Some(class),
                        });
                        lowering.push(dst);
                        return Ok(());
                    }
                    // A method every class implements with a generator builds
                    // one rather than running anything, and the lattice has to
                    // be told: dispatch merges its branches, so the tag has no
                    // other way through.
                    let generator = lowering.symbols.is_generator_method(&name);
                    Inst::CallMethod { dst, obj, name, args, kwnames, generator }
                }
                Callee::Builtin(builtin @ (Builtin::GetAttr | Builtin::SetAttr | Builtin::HasAttr))
                    if args.len() >= 2 && const_str_value(lowering, args[1]).is_some() =>
                {
                    // A literal attribute name is an ordinary attribute access:
                    // properties, methods and class attributes resolve the way
                    // `obj.name` does. `getattr` with a default keeps the
                    // run-time path unless a class defines the name; `hasattr`
                    // always does, and codegen answers a class-defined name by
                    // the receiver's class id -- `True` for every receiver was
                    // wrong for `hasattr(3, "size")` beside a class with `size`.
                    let name = const_str_value(lowering, args[1]).expect("checked above");
                    let member = lowering.symbols.is_class_member(&name);
                    match (builtin, args.len()) {
                        (Builtin::GetAttr, 2) => Inst::GetAttr { dst, obj: args[0], name },
                        (Builtin::GetAttr, 3) if member => Inst::GetAttr { dst, obj: args[0], name },
                        (Builtin::SetAttr, 3) => {
                            lower_attribute_store(lowering, instruction, block, args[0], name, args[2])?;
                            Inst::Const { dst, value: Const::None }
                        }
                        _ => Inst::CallBuiltin { dst, builtin, args, key: None, reverse: None, sep: None, end: None },
                    }
                }
                Callee::Builtin(builtin) => {
                    let mut args = args;
                    if args.is_empty() {
                        let default = match builtin {
                            Builtin::Str => Some(Const::Str(String::new())),
                            Builtin::Int => Some(Const::Int(0)),
                            Builtin::Float => Some(Const::Float(0.0)),
                            Builtin::Bool => Some(Const::Bool(false)),
                            _ => None,
                        };
                        if let Some(value) = default {
                            let id = lowering.func.new_value();
                            lowering.func.block_mut(block).insts.push(Inst::Const { dst: id, value });
                            args.push(id);
                        }
                    }
                    Inst::CallBuiltin { dst, builtin, args, key: None, reverse: None,
                        sep: print_sep, end: print_end }
                },
                Callee::Stdlib(member) => {
                    // The registry declared the tag; arity, keywords and
                    // availability are checked by codegen, which owns the registry.
                    let tag = match lowering.symbols.builtin_member(&member) {
                        Some(MemberShape::Callable(tag)) => tag,
                        _ => crate::ir::tags::Tag::Top,
                    };
                    Inst::CallStdlib { dst, member, args, tag, kwnames }
                }
                // A module used as a value -- passed to a function, or stored --
                // which pyib has nothing to carry. The emitter refuses it too.
                Callee::ModuleRef(source) => {
                    return Err(lowering.refuse(
                        Some(instruction),
                        format!("module '{source}' is not callable"),
                    ));
                }
                Callee::Unresolved => {
                    // The marker a `PUSH_NULL` (or a folded NULL-bit
                    // `LOAD_GLOBAL`) left when nothing resolved the load: the
                    // callee is a *value* sitting on the stack beneath the
                    // arguments -- `Held("Spot")`, a class returned from
                    // `pick("loud")` and called in the same expression, or a
                    // function parameter named `factory`. Codegen dispatches on
                    // its runtime tag the way `emit_value_call` does: a
                    // `TAG_CLASS` payload constructs an instance of whichever
                    // class it names, and anything else traps.
                    let callee = lowering.pop(instruction)?;
                    // Unless the value *is* an attribute load, in which case
                    // this is a method call CPython could not mark as one:
                    // `sep.join(parts)` at module level gets a standalone
                    // `PUSH_NULL` and an attribute load with no method bit,
                    // because a `LOAD_NAME` has no bit to fold it into.
                    //
                    // The decision has to be made here rather than at the load.
                    // The two shapes are identical up to the attribute --
                    // `self.splines[i](t)` is the same marker and the same
                    // clear bit -- and what tells them apart is which value the
                    // call ends up calling, which only the call knows. Reading
                    // the marker at the load instead turned `self.splines[i](t)`
                    // into `self.splines(...)` and refused the unit for a
                    // method no class defines.
                    match method_call_callee(lowering, block, callee, &args) {
                        Some((obj, name)) => {
                            let generator = lowering.symbols.is_generator_method(&name);
                            Inst::CallMethod { dst, obj, name, args, kwnames, generator }
                        }
                        None => Inst::CallValue { dst, callee, args, kwnames },
                    }
                }
            };
            lowering.func.block_mut(block).insts.push(inst);
            if let Some((class, args, kwnames)) = init_subclass {
                lowering
                    .func
                    .block_mut(block)
                    .insts
                    .push(Inst::InitSubclass { class, args, kwnames });
            }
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

/// The elements of a positional tuple a `CALL_FUNCTION_EX` hands over, when
/// they are known at this point: a constant tuple (each element re-emitted as
/// its own constant), a built tuple, or a built list converted to one with no
/// `*` extension in between. `None` for a sequence only the run time knows.
pub(super) fn known_sequence_items(
    lowering: &mut Lowering<'_>,
    block: BlockId,
    value: ValueId,
) -> Option<Vec<ValueId>> {
    let definition = lowering
        .func
        .blocks
        .iter()
        .flat_map(|block| &block.insts)
        .find(|inst| inst.defined_value() == Some(value))
        .cloned()?;
    match definition {
        Inst::Const { value: Const::Tuple(items), .. } => Some(
            items
                .into_iter()
                .map(|item| {
                    let dst = lowering.func.new_value();
                    lowering.func.block_mut(block).insts.push(Inst::Const { dst, value: item });
                    dst
                })
                .collect(),
        ),
        Inst::BuildSeq { items, tuple: true, .. } => Some(items),
        Inst::CallBuiltin { builtin: Builtin::Tuple, args, .. } if args.len() == 1 => {
            let list = args[0];
            let extended = lowering.func.blocks.iter().flat_map(|block| &block.insts).any(|inst| {
                matches!(inst, Inst::ListExtend { list: target, .. } | Inst::ListAppend { list: target, .. }
                    if *target == list)
            });
            if extended {
                return None;
            }
            match lowering.func.blocks.iter().flat_map(|block| &block.insts).find(|inst| inst.defined_value() == Some(list))? {
                Inst::BuildSeq { items, tuple: false, .. } => Some(items.clone()),
                _ => None,
            }
        }
        _ => None,
    }
}

/// `BEFORE_WITH`'s arguments in the source frontend's `with` lowering
/// (`frontend::stack::WITH_EXIT_ONLY` / `WITH_ENTER_ONLY`).
pub(super) const WITH_EXIT_ONLY: i64 = 1;
pub(super) const WITH_ENTER_ONLY: i64 = 2;

/// What `with manager as x:` binds: `manager.__enter__()` in a program with
/// a context-manager class (codegen answers it for a file with the file), the
/// manager itself otherwise -- a file being its own `__enter__`.
pub(super) fn enter_context(lowering: &mut Lowering<'_>, block: BlockId, manager: ValueId) -> ValueId {
    if !lowering.symbols.has_context_managers() {
        return manager;
    }
    let entered = lowering.func.new_value();
    lowering.func.block_mut(block).insts.push(Inst::CallMethod {
        dst: entered,
        obj: manager,
        name: "__enter__".to_owned(),
        args: Vec::new(),
        kwnames: Vec::new(),
        generator: false,
    });
    entered
}

/// `manager.__exit__(type(exc), exc, None)` on a `with` block's exception
/// path, whose truth decides whether `exc` is swallowed. Without a
/// context-manager class the manager is a file: its exit is `ContextExit`'s
/// (closing a write handle), which suppresses nothing.
pub(super) fn exit_context(lowering: &mut Lowering<'_>, block: BlockId, manager: ValueId, exc: ValueId) -> ValueId {
    let dst = lowering.func.new_value();
    if !lowering.symbols.has_context_managers() {
        lowering.func.block_mut(block).insts.push(Inst::ContextExit { dst, manager });
        return dst;
    }
    let cls = lowering.func.new_value();
    let none = lowering.func.new_value();
    let insts = &mut lowering.func.block_mut(block).insts;
    insts.push(Inst::CallBuiltin {
        dst: cls,
        builtin: Builtin::Type,
        args: vec![exc],
        key: None,
        reverse: None,
        sep: None,
        end: None,
    });
    insts.push(Inst::Const { dst: none, value: Const::None });
    insts.push(Inst::CallMethod {
        dst,
        obj: manager,
        name: "__exit__".to_owned(),
        args: vec![cls, exc, none],
        kwnames: Vec::new(),
        generator: false,
    });
    dst
}

/// `manager.__aexit__(type(exc), exc, None)` on an `async with` block's
/// exception path. The caller awaits the returned awaitable and checks its
/// truth to decide whether `exc` is swallowed.
pub(super) fn exit_async_context(lowering: &mut Lowering<'_>, block: BlockId, manager: ValueId, exc: ValueId) -> ValueId {
    let dst = lowering.func.new_value();
    let cls = lowering.func.new_value();
    let none = lowering.func.new_value();
    let insts = &mut lowering.func.block_mut(block).insts;
    insts.push(Inst::CallBuiltin {
        dst: cls,
        builtin: Builtin::Type,
        args: vec![exc],
        key: None,
        reverse: None,
        sep: None,
        end: None,
    });
    insts.push(Inst::Const { dst: none, value: Const::None });
    insts.push(Inst::CallMethod {
        dst,
        obj: manager,
        name: "__aexit__".to_owned(),
        args: vec![cls, exc, none],
        kwnames: Vec::new(),
        generator: false,
    });
    dst
}

/// The text of a value that is a str constant, if it is one.
/// The internal method name of `object.__setattr__` with a name known only
/// at run time: `obj.$pyib$object_setattr(name, value)`. Like `$pyib$set$`,
/// unspellable in Python, so no class can define it.
pub const OBJECT_SETATTR: &str = "$pyib$object_setattr";

/// `obj.name = val`, as Python defines it.
///
/// With no `__setattr__` override anywhere, every store is
/// `object.__setattr__`'s raw write and stays the `SetAttr` it always was. With
/// one, a store is the call `obj.__setattr__("name", val)`, and lowering it as
/// that call is the point: escape, effect and tag analysis then see the user
/// code it may run, as they see any method call, instead of each having to be
/// taught that a `SetAttr` might. Codegen dispatches the call over the
/// receiver's class and writes the slot directly for a class that does not
/// override it.
pub(super) fn lower_attribute_store(
    lowering: &mut Lowering<'_>,
    instruction: &PyInstruction,
    block: BlockId,
    obj: ValueId,
    name: String,
    val: ValueId,
) -> Result<(), LowerError> {
    if lowering.symbols.has_setattr_hook() {
        if lowering.symbols.is_property_name(&name) {
            return Err(lowering.refuse(Some(instruction),
                format!("assigning the property '{name}' in a program that overrides __setattr__ is not supported")));
        }
        let key = lowering.func.new_value();
        let dst = lowering.func.new_value();
        let insts = &mut lowering.func.block_mut(block).insts;
        insts.push(Inst::Const { dst: key, value: Const::Str(name) });
        insts.push(Inst::CallMethod {
            dst, obj, name: "__setattr__".to_owned(), args: vec![key, val], kwnames: Vec::new(), generator: false,
        });
        return Ok(());
    }
    if lowering.symbols.is_property_name(&name) {
        let dst = lowering.func.new_value();
        lowering.func.block_mut(block).insts.push(Inst::CallMethod {
            dst, obj, name: format!("$pyib$set${name}"), args: vec![val], kwnames: Vec::new(), generator: false,
        });
        return Ok(());
    }
    lowering.func.block_mut(block).insts.push(Inst::SetAttr { obj, name, val });
    Ok(())
}

/// Whether the instruction after `instruction` loads the attribute `name`.
pub(super) fn next_attribute_is(lowering: &Lowering<'_>, instruction: &PyInstruction, name: &str) -> bool {
    let instructions = &lowering.unit.instructions;
    instructions.iter().position(|candidate| candidate.offset == instruction.offset)
        .and_then(|index| instructions.get(index + 1))
        .is_some_and(|next| matches!(next.opname.as_str(), "LOAD_ATTR" | "LOAD_METHOD")
            && name_of(next).as_deref() == Some(name))
}

/// Whether the instruction after `instruction` loads any attribute or method.
pub(super) fn next_is_attribute_load(lowering: &Lowering<'_>, instruction: &PyInstruction) -> bool {
    let instructions = &lowering.unit.instructions;
    instructions.iter().position(|candidate| candidate.offset == instruction.offset)
        .and_then(|index| instructions.get(index + 1))
        .is_some_and(|next| matches!(next.opname.as_str(), "LOAD_ATTR" | "LOAD_METHOD"))
}

/// The class `C` of a `C.name(obj, ...)` call that is an instance method
/// called through its class, when that is what it is: the receiver is a
/// class this program defines, at least one positional argument is there to
/// bind `self`, and `name` is nothing a class reaches differently -- a static
/// or class method, a property, a decorated or runtime-implemented method,
/// a generator method, or `__setattr__`, whose base call is a raw store.
pub(super) fn unbound_method_class(lowering: &Lowering<'_>, obj: ValueId, name: &str, positional: usize) -> Option<String> {
    let symbols = lowering.symbols;
    if positional == 0
        || name.starts_with('$')
        || name == "__setattr__"
        || symbols.is_unbound_method(name)
        || symbols.is_opaque_method(name)
        || symbols.is_generator_method(name)
        || symbols.is_property_name(name)
    {
        return None;
    }
    let class = lowering.func.blocks.iter().flat_map(|block| &block.insts).find_map(|inst| match inst {
        Inst::ClassRef { dst, name } if *dst == obj => Some(name.clone()),
        _ => None,
    })?;
    let qualname = if class.contains(':') {
        symbols.resolve_key(&class)
    } else {
        symbols.resolve(&lowering.unit.module, &class)
    };
    symbols.is_class(&qualname).then_some(class)
}

pub(super) fn const_str_value(lowering: &Lowering<'_>, value: ValueId) -> Option<String> {
    lowering.func.blocks.iter().flat_map(|block| &block.insts).find_map(|inst| match inst {
        Inst::Const { dst, value: Const::Str(text) } if *dst == value => Some(text.clone()),
        _ => None,
    })
}
