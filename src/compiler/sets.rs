//! `set` codegen.
//!
//! Every one of these is a single call into runtime/sets.c, which is the point:
//! the set's whole reason for existing as a separate table is that its layout
//! decides its iteration order, and a layout the emitter reimplemented inline
//! would be a second implementation to keep in step with CPython's. So nothing
//! here probes, resizes or hashes -- it marshals a receiver and its arguments
//! and makes the call.
//!
//! The other consequence of that split: a set has no columns the generated
//! module reads. `pyib_set_to_list` is how every walk reaches the members, so
//! iteration, `list(s)`, `sorted(s)` and printing all go through the list
//! machinery that already exists rather than through a second iterator protocol
//! in codegen.

use super::*;

/// Call a runtime function that hands back a `double`, which for sets is either
/// a fresh set id or a fresh list id.
fn call_f64<'ctx>(
    state: &CompilerState<'ctx>,
    name: &str,
    args: &[FloatValue<'ctx>],
    label: &str,
) -> Result<FloatValue<'ctx>, String> {
    let arguments: Vec<_> = args.iter().map(|value| (*value).into()).collect();
    Ok(state
        .builder
        .build_call(state.rt.get(name), &arguments, label)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_float_value())
}

/// Call a runtime function returning `_Bool`, widened to the payload a pyib
/// boolean carries.
fn call_bool<'ctx>(
    state: &CompilerState<'ctx>,
    name: &str,
    args: &[BasicMetadataValueEnum<'ctx>],
    label: &str,
) -> Result<IntValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(state.rt.get(name), args, label)
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_int_value())
}

fn set_value<'ctx>(state: &CompilerState<'ctx>, payload: FloatValue<'ctx>) -> RuntimeValue<'ctx> {
    RuntimeValue::new(payload, tag_const(state, TAG_SET))
}

fn bool_value<'ctx>(
    state: &CompilerState<'ctx>,
    bit: IntValue<'ctx>,
    label: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    let payload = state
        .builder
        .build_unsigned_int_to_float(bit, state.f64_type, label)
        .map_err(builder_error)?;
    Ok(RuntimeValue::new(payload, tag_const(state, TAG_BOOL)))
}

/// An empty set.
pub(crate) fn emit_set_new<'ctx>(
    state: &CompilerState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_f64(state, "pyib_set_new", &[], "set_new")?;
    Ok(set_value(state, id))
}

/// `{a, b, c}` and `set(xs)`, which are the same thing once the members are in
/// a sequence: build the list the emitter already knows how to build, then hand
/// it over. Deduplication and ordering are the table's business.
pub(crate) fn emit_set_from_list<'ctx>(
    state: &CompilerState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_f64(state, "pyib_set_from_list", &[list.payload()], "set_from_list")?;
    Ok(set_value(state, id))
}

/// `frozenset()` / `frozenset(xs)` -- the same table, built frozen.
pub(crate) fn emit_frozenset_new<'ctx>(state: &CompilerState<'ctx>) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_f64(state, "pyib_frozenset_new", &[], "frozenset_new")?;
    Ok(set_value(state, id))
}

pub(crate) fn emit_frozenset_from_list<'ctx>(
    state: &CompilerState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_f64(
        state,
        "pyib_frozenset_from_list",
        &[list.payload()],
        "frozenset_from_list",
    )?;
    Ok(set_value(state, id))
}

/// `x in s`. Returns the `i1` the comparison emitters expect, so it drops into
/// `emit_contains_op` beside the list and dict cases.
pub(crate) fn emit_set_contains<'ctx>(
    state: &CompilerState<'ctx>,
    set: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    call_bool(
        state,
        "pyib_set_contains",
        &[set.payload().into(), needle.payload().into(), needle.tag().into()],
        "set_contains",
    )
}

/// `len(s)`: the live member count, which is not the table size -- the holes and
/// the tombstones are exactly the difference.
///
/// Returns the `i32` the other length emitters return, so it drops into
/// `emit_len_value`'s match beside them.
pub(crate) fn emit_set_length<'ctx>(
    state: &CompilerState<'ctx>,
    set: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_set_length"),
            &[set.payload().into()],
            "set_length",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_set_length returned void".to_owned())?
        .into_int_value())
}

/// The members as a list, in slot order. What iteration, `list(s)`, `sorted(s)`
/// and the printer all reach for.
pub(crate) fn emit_set_to_list<'ctx>(
    state: &CompilerState<'ctx>,
    set: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = call_f64(state, "pyib_set_to_list", &[set.payload()], "set_to_list")?;
    Ok(RuntimeValue::new(id, tag_const(state, TAG_LIST)))
}

/// `a == b` for two sets: membership both ways rather than slot by slot, since
/// two equal sets built in different orders have different tables.
pub(crate) fn emit_set_equal<'ctx>(
    state: &CompilerState<'ctx>,
    left: RuntimeValue<'ctx>,
    right: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    call_bool(
        state,
        "pyib_set_equal",
        &[left.payload().into(), right.payload().into()],
        "set_equal",
    )
}

/// `|`, `&`, `-`, `^` between two sets.
pub(crate) fn emit_set_binary<'ctx>(
    state: &CompilerState<'ctx>,
    symbol: &str,
    left: RuntimeValue<'ctx>,
    right: RuntimeValue<'ctx>,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let name = match symbol.trim().trim_end_matches('=') {
        "|" => "pyib_set_union",
        "&" => "pyib_set_intersection",
        "-" => "pyib_set_difference",
        "^" => "pyib_set_symmetric_difference",
        _ => return Ok(None),
    };
    let id = call_f64(state, name, &[left.payload(), right.payload()], "set_binop")?;
    Ok(Some(set_value(state, id)))
}

/// The set a set method's iterable argument stands for, and whether it is a
/// temporary this call has to release.
///
/// `s.update(xs)` takes any iterable in Python, and every runtime entry point
/// below takes a *set id* -- so a list argument used to be passed as one, and
/// the runtime read row `xs` of the set tables. It reported itself ("set id 1
/// is out of range") rather than answering wrongly, which is the only reason
/// this was not a silent bug; the operators (`s | xs`) are spelled differently
/// and are a `TypeError` in Python too, so this is only about the methods.
///
/// A list becomes a set once, here. The temporary has no `dst` for a region to
/// name, so the caller releases it -- MEMORY.md's rule about an allocation an
/// instruction makes but does not name.
fn emit_iterable_as_set<'ctx>(
    state: &mut CompilerState<'ctx>,
    instruction: &PyInstruction,
    value: StackValueInfo<'ctx>,
) -> Result<(RuntimeValue<'ctx>, Temporary<'ctx>), String> {
    match known_tag_of(value) {
        Some(TAG_SET) => Ok((value.runtime, Temporary::No)),
        Some(TAG_LIST) | Some(TAG_TUPLE) => {
            let id = call_f64(
                state,
                "pyib_set_from_list",
                &[value.runtime.payload()],
                "set_arg_from_list",
            )?;
            Ok((set_value(state, id), Temporary::Yes))
        }
        Some(tag) => Err(error_at(
            instruction,
            format!("a set method needs a set, a list or a tuple; this is a tag-{tag} value"),
        )),
        // Unsettled: the tag decides at runtime, which is the same two arms
        // with the choice made later. A value that is neither reports itself
        // and exits rather than being read as a row id.
        None => {
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| error_at(instruction, "no function for a set argument"))?;
            let slot = state
                .builder
                .build_alloca(state.f64_type, "set_arg")
                .map_err(builder_error)?;
            // Whether the arm that ran allocated. Only the build arm does, and
            // releasing the row a *set* argument names would be a
            // use-after-free -- so the release below reads this rather than
            // guessing from the tag a second time.
            let built = state
                .builder
                .build_alloca(state.i32_type, "set_arg_built_flag")
                .map_err(builder_error)?;
            state
                .builder
                .build_store(built, state.i32_type.const_zero())
                .map_err(builder_error)?;
            let set_bb = state.context.append_basic_block(function, "set_arg_is_set");
            let list_bb = state.context.append_basic_block(function, "set_arg_is_list");
            let trap_bb = state.context.append_basic_block(function, "set_arg_bad");
            let after_bb = state.context.append_basic_block(function, "set_arg_after");
            let is_set = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.runtime.tag(),
                    tag_const(state, TAG_SET),
                    "set_arg_tag_is_set",
                )
                .map_err(builder_error)?;
            state
                .builder
                .build_conditional_branch(is_set, set_bb, list_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(set_bb);
            state
                .builder
                .build_store(slot, value.runtime.payload())
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(list_bb);
            let list_like = state
                .builder
                .build_or(
                    state
                        .builder
                        .build_int_compare(
                            inkwell::IntPredicate::EQ,
                            value.runtime.tag(),
                            tag_const(state, TAG_LIST),
                            "set_arg_tag_is_list",
                        )
                        .map_err(builder_error)?,
                    state
                        .builder
                        .build_int_compare(
                            inkwell::IntPredicate::EQ,
                            value.runtime.tag(),
                            tag_const(state, TAG_TUPLE),
                            "set_arg_tag_is_tuple",
                        )
                        .map_err(builder_error)?,
                    "set_arg_tag_sequence",
                )
                .map_err(builder_error)?;
            let build_bb = state.context.append_basic_block(function, "set_arg_build");
            state
                .builder
                .build_conditional_branch(list_like, build_bb, trap_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(build_bb);
            let id = call_f64(
                state,
                "pyib_set_from_list",
                &[value.runtime.payload()],
                "set_arg_built",
            )?;
            state.builder.build_store(slot, id).map_err(builder_error)?;
            state
                .builder
                .build_store(built, state.i32_type.const_int(1, false))
                .map_err(builder_error)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(trap_bb);
            emit_trap(state, "pyib: a set method needs a set, a list or a tuple")?;

            state.builder.position_at_end(after_bb);
            let payload = state
                .builder
                .build_load(state.f64_type, slot, "set_arg_value")
                .map_err(builder_error)?
                .into_float_value();
            let flag = state
                .builder
                .build_load(state.i32_type, built, "set_arg_built")
                .map_err(builder_error)?
                .into_int_value();
            let allocated = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::NE,
                    flag,
                    state.i32_type.const_zero(),
                    "set_arg_allocated",
                )
                .map_err(builder_error)?;
            Ok((set_value(state, payload), Temporary::Runtime(allocated)))
        }
    }
}

/// A method on a set. The receiver is on the scratch stack, as it is for every
/// other builtin method; the result is pushed back.
pub(crate) fn emit_set_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    let arity = |wanted: usize| -> Result<(), String> {
        match args.len() == wanted {
            true => Ok(()),
            false => Err(error_at(
                instruction,
                format!("set.{name}() takes {wanted} argument(s), got {}", args.len()),
            )),
        }
    };

    let result = match name {
        "add" => {
            arity(1)?;
            emit_frozen_mutation_check(state, unit, instruction, &receiver, name)?;
            call_bool(
                state,
                "pyib_set_add",
                &[
                    receiver.payload().into(),
                    args[0].runtime.payload().into(),
                    args[0].runtime.tag().into(),
                ],
                "set_add",
            )?;
            none_value(state)
        }
        // `discard` is silent on a miss; `remove` raises. The runtime reports
        // which happened and the emitter turns that into the exception, which is
        // the split `str.index` established: the runtime returns a sentinel, the
        // emitter raises.
        "discard" => {
            arity(1)?;
            emit_frozen_mutation_check(state, unit, instruction, &receiver, name)?;
            call_bool(
                state,
                "pyib_set_discard",
                &[
                    receiver.payload().into(),
                    args[0].runtime.payload().into(),
                    args[0].runtime.tag().into(),
                ],
                "set_discard",
            )?;
            none_value(state)
        }
        "remove" => {
            arity(1)?;
            emit_frozen_mutation_check(state, unit, instruction, &receiver, name)?;
            let removed = call_bool(
                state,
                "pyib_set_discard",
                &[
                    receiver.payload().into(),
                    args[0].runtime.payload().into(),
                    args[0].runtime.tag().into(),
                ],
                "set_remove",
            )?;
            emit_missing_set_member_check(state, unit, instruction, removed)?;
            none_value(state)
        }
        "clear" => {
            arity(0)?;
            emit_frozen_mutation_check(state, unit, instruction, &receiver, name)?;
            state
                .builder
                .build_call(
                    state.rt.get("pyib_set_clear"),
                    &[receiver.payload().into()],
                    "set_clear",
                )
                .map_err(builder_error)?;
            none_value(state)
        }
        "update" => {
            arity(1)?;
            emit_frozen_mutation_check(state, unit, instruction, &receiver, name)?;
            let (other, temporary) = emit_iterable_as_set(state, instruction, args[0])?;
            state
                .builder
                .build_call(
                    state.rt.get("pyib_set_update"),
                    &[receiver.payload().into(), other.payload().into()],
                    "set_update_call",
                )
                .map_err(builder_error)?;
            release_temporary_set(state, other, temporary)?;
            none_value(state)
        }
        "union" | "intersection" | "difference" | "symmetric_difference" => {
            arity(1)?;
            let symbol = match name {
                "union" => "|",
                "intersection" => "&",
                "difference" => "-",
                _ => "^",
            };
            let (other, temporary) = emit_iterable_as_set(state, instruction, args[0])?;
            let result = emit_set_binary(state, symbol, receiver, other)?
                .ok_or_else(|| error_at(instruction, "unreachable set operator"))?;
            release_temporary_set(state, other, temporary)?;
            result
        }
        "issubset" | "issuperset" => {
            arity(1)?;
            let (other, temporary) = emit_iterable_as_set(state, instruction, args[0])?;
            // One runtime function, two orders. `a.issuperset(b)` is
            // `b.issubset(a)`, so the arguments swap rather than the code.
            let (left, right) = match name == "issubset" {
                true => (receiver, other),
                false => (other, receiver),
            };
            let bit = call_bool(
                state,
                "pyib_set_issubset",
                &[left.payload().into(), right.payload().into()],
                "set_issubset",
            )?;
            release_temporary_set(state, other, temporary)?;
            bool_value(state, bit, "set_issubset_f64")?
        }
        // A copy is a union with an empty set, which is one call rather than a
        // second walk in the runtime.
        "copy" => {
            arity(0)?;
            let empty = emit_set_new(state)?;
            let copied = emit_set_binary(state, "|", receiver, empty)?
                .ok_or_else(|| error_at(instruction, "unreachable set operator"))?;
            copied
        }
        other => {
            return Err(error_at(
                instruction,
                format!("set has no method '{other}'"),
            ))
        }
    };

    push_value(state, unit, result)
}

/// Whether the set handed back by `emit_iterable_as_set` is this call's to free.
#[derive(Clone, Copy)]
enum Temporary<'ctx> {
    /// The argument was already a set: it belongs to whoever made it.
    No,
    /// Built here from a list or tuple.
    Yes,
    /// Built here only on the path the tag chose, which is a runtime question.
    Runtime(IntValue<'ctx>),
}

/// Free a set this call built from a list, and nothing else.
///
/// A set argument passed straight through belongs to the caller; freeing it
/// would be a use-after-free. Only the conversion above allocates, and only its
/// result is released here -- under the same condition that allocated it, when
/// that condition is a runtime one.
fn release_temporary_set<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
    temporary: Temporary<'ctx>,
) -> Result<(), String> {
    let guard = match temporary {
        Temporary::No => return Ok(()),
        Temporary::Yes => None,
        Temporary::Runtime(condition) => Some(condition),
    };
    let after_bb = match guard {
        None => None,
        Some(condition) => {
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| "no function while releasing a set argument".to_owned())?;
            let free_bb = state.context.append_basic_block(function, "set_arg_free");
            let after_bb = state.context.append_basic_block(function, "set_arg_freed");
            state
                .builder
                .build_conditional_branch(condition, free_bb, after_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(free_bb);
            Some(after_bb)
        }
    };
    state
        .builder
        .build_call(
            state.rt.get("pyib_set_release"),
            &[value.payload().into()],
            "set_arg_release",
        )
        .map_err(builder_error)?;
    if let Some(after_bb) = after_bb {
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(after_bb);
    }
    Ok(())
}

/// `s.remove(x)` on a value that was not there: `KeyError`, with CPython's
/// wording. Emitted only where exceptions exist at all, like every other
/// runtime raise -- a program with no handlers carries no propagation checks.
fn emit_missing_set_member_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    removed: IntValue<'ctx>,
) -> Result<(), String> {
    if !state.uses_exceptions {
        return Ok(());
    }
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for set.remove()"))?;
    let missing = state.context.append_basic_block(function, "set_remove_missing");
    let ok = state.context.append_basic_block(function, "set_remove_ok");
    state
        .builder
        .build_conditional_branch(removed, ok, missing)
        .map_err(builder_error)?;

    state.builder.position_at_end(missing);
    emit_raise_builtin(
        state,
        unit,
        instruction,
        EXC_CODE_KEY,
        "set.remove(x): x not in set",
    )?;
    state.builder.position_at_end(ok);
    Ok(())
}

/// A mutating method on a frozenset: `AttributeError`, naming the method the
/// way CPython's does. Emitted before the mutation rather than inside it --
/// the runtime functions stay honest about sets and know nothing of
/// frozenness -- and where a program has no exception machinery at all, a trap:
/// silently skipping the mutation would be a wrong answer, which is one trade
/// further than the missing-key silence on `remove` goes.
fn emit_frozen_mutation_check<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: &RuntimeValue<'ctx>,
    method: &str,
) -> Result<(), String> {
    let frozen = call_bool(
        state,
        "pyib_set_is_frozen",
        &[receiver.payload().into()],
        "set_is_frozen",
    )?;
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| error_at(instruction, "missing function for a set mutation"))?;
    let frozen_bb = state.context.append_basic_block(function, "set_mutation_frozen");
    let ok_bb = state.context.append_basic_block(function, "set_mutation_ok");
    state
        .builder
        .build_conditional_branch(frozen, frozen_bb, ok_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(frozen_bb);
    match state.uses_exceptions {
        true => emit_raise_builtin(
            state,
            unit,
            instruction,
            EXC_CODE_ATTRIBUTE,
            &format!("'frozenset' object has no attribute '{method}'"),
        )?,
        false => emit_trap(state, "pyib: cannot mutate a frozenset")?,
    }
    state.builder.position_at_end(ok_bb);
    Ok(())
}
