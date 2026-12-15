use super::*;
use crate::ir;
use inkwell::values::PhiValue;
use std::collections::{HashMap, HashSet};

/// Structural facts shared by all emitted units of one finalized Program.
/// Rebuild for each compile attempt; never reuse across IR transformations.
pub(crate) struct CodegenFacts {
    range_dsts: HashSet<ir::ValueId>,
}

impl CodegenFacts {
    pub(crate) fn new(program: &ir::Program) -> Self {
        let _timer = crate::telemetry::Span::new("codegen_facts");
        // Preserve the existing program-wide ValueId census: this changes its
        // lifetime, not the range-row proof or its key space.
        let range_dsts = program
            .units()
            .filter_map(|(_, lowered)| match lowered {
                crate::ir::program::Lowered::Ok { func, .. } => Some(func),
                crate::ir::program::Lowered::Refused { .. }
                | crate::ir::program::Lowered::Skipped { .. } => None,
            })
            .flat_map(|func| func.blocks.iter())
            .flat_map(|block| block.insts.iter())
            .filter_map(|inst| match inst {
                ir::Inst::MakeRange { dst, .. } => Some(*dst),
                _ => None,
            })
            .collect();
        Self { range_dsts }
    }
}

// Codegen from the IR.
//
// This lives here rather than in `src/ir/` on purpose: the IR must not know
// about `inkwell`, because a pass being testable without an LLVM context is the
// whole reason it exists. Codegen is the consumer, so it sits with the rest of
// the emitter. It becomes `pyib-codegen` at the crate split.
//
// A unit reaches here only if `ir::lower_unit` accepted it and the verifier
// passed. Anything this cannot emit returns `Err`, and the caller falls back to
// the emitter -- so a gap here is a slower compile, never a wrong program.
//
// ONE DELIBERATE COMPROMISE. Arithmetic, comparison and calls are emitted by
// handing the operands to the *existing* emitter helpers through a scratch
// `UnitState`, rather than by building the float ops here. DESIGN.md wants
// codegen dumb -- one match arm per `Inst`, no dispatch decisions -- and this is
// not that yet.
//
// It is the right first step regardless. Those helpers carry semantics that are
// easy to get subtly wrong and expensive to debug through a differential test:
// `//` is a floored division rather than a truncated one, `+` has to dispatch to
// string concatenation on a runtime tag, and `==` has its own rule order.
// Reusing them makes the IR path *identical by construction* to the path it is
// replacing, which is what lets the whole suite be run both ways and compared.
// Replacing them with direct emission is a follow-up that can then be validated
// against a known-good baseline instead of against nothing.
//
// The IR itself has no operand stack. The scratch `UnitState` is an emission
// detail, used two values at a time and never across an instruction boundary.

/// The emitter helpers reached below all take a `UnitState`. Nothing in it is
/// meaningful here -- the stack is used as a two-slot scratchpad and the local
/// map is empty, because locals are resolved through `slots` instead.
fn scratch_unit<'ctx>(
    state: &CompilerState<'ctx>,
    func_name: &str,
) -> Result<UnitState<'ctx>, String> {
    let mut unit = helper_unit_state(state)?;
    unit.unit_name = func_name.to_owned();
    unit.module = func_name
        .split(':')
        .next()
        .unwrap_or("__main__")
        .to_owned();
    // `helper_unit_state` leaves `sp` uninitialised, which is safe for its
    // existing callers because none of them push. This one does, and an undef
    // `sp` means every push writes at a garbage offset and every pop reads one
    // back -- it showed up as `fib(40)` returning 40, because the comparison
    // driving the base case came back as noise.
    state
        .builder
        .build_store(unit.sp_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    Ok(unit)
}

/// A local's `(value, tag)` alloca pair. Always tagged: the IR carries no type
/// information yet, so nothing here can justify unboxing one.
pub(crate) struct Slot<'ctx> {
    pub(crate) value: PointerValue<'ctx>,
    pub(crate) tag: PointerValue<'ctx>,
    /// Whether a load may take its tag from the lattice instead of the slot:
    /// not a generator's frame slot, and not a local a `CheckBound` reads,
    /// whose stored tag is the only way to see `TAG_UNSET`.
    pub(crate) tag_from_lattice: bool,
}

/// The first keyword naming no parameter of `qualname`, if there is one.
///
/// `None` when they all match, and also when the function has no recorded
/// parameter list -- there is nothing to check against, and the same call
/// through the emitter would report it.
/// Whether `obj.name(...)` is a dict method on a dict subclass instance: some
/// class here subclasses `dict`, the receiver is an instance, `name` is a dict
/// method, and no class here defines a method of that name.
fn dict_base_method(state: &CompilerState<'_>, receiver: ir::tags::Tag, name: &str) -> bool {
    receiver == ir::tags::Tag::Object
        && state.classes.values().any(|info| info.dict_base)
        && ir::builtins::has_method(ir::tags::Tag::Dict, name)
        && !state.is_method_name(name)
}

/// The same for a receiver whose type is not known: the call branches at run
/// time between an instance's base dict and the ordinary dict method.
/// Only the methods no other builtin has (`copy`, `pop` and `update` are a
/// list's or a set's too), so the ordinary path is a dict's for certain.
fn untyped_dict_base_method(state: &CompilerState<'_>, receiver: ir::tags::Tag, name: &str) -> bool {
    matches!(receiver, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
        && state.classes.values().any(|info| info.dict_base)
        && matches!(name, "keys" | "values" | "items" | "get" | "setdefault" | "popitem")
        && !state.is_method_name(name)
}

/// Which bases can answer `obj.name(...)` on an instance whose classes here
/// do not define `name`: `(list, dict)`, from the list and dict subclasses the
/// program has. `None` when neither can.
pub(crate) fn builtin_base_method_kinds(state: &CompilerState<'_>, name: &str) -> Option<(bool, bool)> {
    let list = state.classes.values().any(|info| info.list_base)
        && ir::builtins::has_method(ir::tags::Tag::List, name);
    let dict = state.classes.values().any(|info| info.dict_base)
        && ir::builtins::has_method(ir::tags::Tag::Dict, name);
    (list || dict).then_some((list, dict))
}

/// `builtin_base_method_kinds` for a receiver the lattice settled as an
/// instance, when no class here defines `name`.
fn list_base_method(state: &CompilerState<'_>, receiver: ir::tags::Tag, name: &str) -> bool {
    receiver == ir::tags::Tag::Object
        && !state.is_method_name(name)
        && builtin_base_method_kinds(state, name).is_some_and(|(list, _)| list)
}

/// Which builtin `super().name(...)` reaches in a dict or list subclass whose
/// own bases do not define `name`: the base's method, or one of the dunders
/// the runtime protocol answers for the base (`__repr__`, `__getitem__`, ...).
fn builtin_base_super(info: &ClassInfo, name: &str) -> Option<ir::tags::Tag> {
    const DUNDERS: &[&str] = &["__repr__", "__str__", "__len__", "__getitem__", "__setitem__", "__contains__"];
    let kind = if info.list_base {
        ir::tags::Tag::List
    } else if info.dict_base {
        ir::tags::Tag::Dict
    } else {
        return None;
    };
    (ir::builtins::has_method(kind, name) || DUNDERS.contains(&name)).then_some(kind)
}

/// A str value for `text`, built at run time from a global constant (for
/// names that may not be in the compile-time string table).
fn emit_static_str<'ctx>(state: &mut CompilerState<'ctx>, text: &str) -> Result<FloatValue<'ctx>, String> {
    let global = state.builder.build_global_string_ptr(text, "static_name").map_err(builder_error)?;
    Ok(state.builder.build_call(state.rt.get("pyib_str_new"), &[
        global.as_pointer_value().into(), state.i32_type.const_int(text.len() as u64, false).into(),
    ], "static_name_value").map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("pyib_str_new returned void")?.into_float_value())
}

/// The keyword names in the shape `bind_call_arguments` wants: `None` where
/// there were none, so a call with no keywords takes exactly the path it took
/// before this existed.
fn keywords(kwnames: &[String]) -> Option<&[String]> {
    match kwnames.is_empty() {
        true => None,
        false => Some(kwnames),
    }
}

/// `manager.__enter__()` / `manager.__exit__(type, value, tb)` as `with`
/// lowers them in a program with a context-manager class (`BEFORE_WITH`).
fn is_context_call(name: &str, argc: usize, kwargc: usize) -> bool {
    kwargc == 0 && ((name == "__enter__" && argc == 0) || (name == "__exit__" && argc == 3))
}

/// The context-manager protocol on a receiver that may be an instance or a
/// file. An instance calls its class's method -- `__enter__`'s result is what
/// `as` binds, `__exit__`'s truth says whether an exception is swallowed. A
/// file is its own `__enter__`, and its exception-path `__exit__` suppresses
/// nothing; its normal exit (closing a write handle) stays `ContextExit`'s.
fn emit_context_protocol<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    name: &str,
    receiver: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String> {
    let file = |state: &mut CompilerState<'ctx>, _: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
        if name == "__enter__" { return Ok(receiver.runtime); }
        // A write handle closes on the way out, as `ContextExit` closes it.
        if receiver.known_tag == Some(TAG_WFILE) {
            state.builder.build_call(state.rt.get("pyib_file_close"), &[receiver.runtime.payload().into()], "")
                .map_err(builder_error)?;
        }
        Ok(RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_BOOL)))
    };
    if !needs_instance_dunder(state, receiver, name) {
        return file(state, scratch);
    }
    emit_instance_dunder(state, scratch, &placeholder_instruction("BEFORE_WITH", 0), receiver, name, args,
        "object does not support the context manager protocol", file)
}

/// A synthetic instruction for the emitter helpers that take one only to build
/// an error message. Nothing reads its operands.
/// `obj.__setattr__(name, value)` -- an attribute store lowered through the
/// protocol (`lower_attribute_store`) or written out -- or the raw by-name
/// store `object.__setattr__` lowers to.
fn is_attribute_store_call(name: &str, argc: usize, kwargc: usize) -> bool {
    kwargc == 0 && argc == 2 && (name == "__setattr__" || name == ir::lower::OBJECT_SETATTR)
}

/// `super().__setattr__(name, value)` in a class none of whose bases
/// overrides it: `object.__setattr__`, the raw store.
fn raw_super_setattr(state: &CompilerState<'_>, func: &ir::Func, name: &str, argc: usize, kwargc: usize) -> bool {
    if name != "__setattr__" || argc != 2 || kwargc != 0 {
        return false;
    }
    let Some(class) = func.name.rsplit_once('.').map(|(class, _)| class) else { return false };
    let Some(info) = state.classes.get(class) else { return false };
    !info.bases.iter().any(|base| state.resolve_member(base, "__setattr__", false).is_some())
}

/// The ids of the classes whose own body or bases define `member` as a method,
/// property or class attribute -- what `hasattr(obj, "member")` finds on the
/// class rather than on the instance.
fn classes_defining(state: &CompilerState<'_>, member: &str) -> Vec<u64> {
    let mut found: Vec<u64> = state.classes.iter().filter(|(class, _)| {
        state.mro(class).iter().any(|name| state.classes.get(name).is_some_and(|info| {
            info.methods.contains_key(member) || info.properties.contains_key(member)
                || info.class_consts.contains_key(member) || info.class_globals.contains_key(member)
        }))
    }).map(|(_, info)| info.index).collect();
    found.sort_unstable();
    found
}

/// The string constant `value` was defined as, if it was one.
fn const_str_of(func: &ir::Func, value: ir::ValueId) -> Option<String> {
    func.blocks.iter().flat_map(|block| &block.insts).find_map(|inst| match inst {
        ir::Inst::Const { dst, value: ir::Const::Str(text) } if *dst == value => Some(text.clone()),
        _ => None,
    })
}

/// `type(receiver).__setattr__(receiver, key, value)`.
///
/// A receiver whose class overrides `__setattr__` -- in its own body or by
/// inheritance -- calls the override; anything else gets
/// `object.__setattr__`'s raw write. Which classes override it is fixed at
/// compile time, so the run-time question is one class-id switch, and a
/// program in which none does never reaches here: `lower_attribute_store`
/// keeps its stores plain `SetAttr`s. `hook` is false for the raw store itself
/// (`object.__setattr__`, or `super().__setattr__` reaching it).
#[allow(clippy::too_many_arguments)]
fn emit_attribute_store_protocol<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    receiver_tag: ir::tags::Tag,
    receiver: RuntimeValue<'ctx>,
    literal: Option<&str>,
    key: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
    hook: bool,
) -> Result<(), String> {
    let mut hooked: Vec<u64> = match hook {
        true => state.classes.iter()
            .filter(|(class, _)| state.resolve_member(class, "__setattr__", false).is_some())
            .map(|(_, info)| info.index)
            .collect(),
        false => Vec::new(),
    };
    hooked.sort_unstable();
    let may_be_instance = matches!(receiver_tag, ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom);
    if hooked.is_empty() || !may_be_instance {
        return emit_raw_attribute_store(state, unit, receiver_tag, receiver, literal, key, value);
    }
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or("attribute store outside a function")?;
    let check_bb = state.context.append_basic_block(function, "setattr_class");
    let hook_bb = state.context.append_basic_block(function, "setattr_override");
    let raw_bb = state.context.append_basic_block(function, "setattr_raw");
    let after_bb = state.context.append_basic_block(function, "setattr_done");
    let is_object = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
        tag_const(state, TAG_OBJECT), "setattr_is_instance").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_object, check_bb, raw_bb).map_err(builder_error)?;
    state.builder.position_at_end(check_bb);
    let class_id = emit_object_class(state, unit, receiver)?;
    let cases: Vec<_> = hooked.iter().map(|index| (state.i32_type.const_int(*index, false), hook_bb)).collect();
    state.builder.build_switch(class_id, raw_bb, &cases).map_err(builder_error)?;

    state.builder.position_at_end(hook_bb);
    let instruction = placeholder_instruction("CALL", 0);
    let key_info = StackValueInfo { runtime: key, known_tag: None, known_string_id: None,
        known_argparser_id: None, known_global_name: None };
    let value_info = StackValueInfo { runtime: value, known_tag: None, known_string_id: None,
        known_argparser_id: None, known_global_name: None };
    push_value(state, unit, receiver)?;
    emit_method_call(state, unit, &instruction, "__setattr__", &[key_info, value_info], None, None)?;
    let _result = pop_value(state, unit)?;
    emit_propagation_check(state, unit, &instruction)?;
    if !block_has_terminator(state) {
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    }

    state.builder.position_at_end(raw_bb);
    emit_raw_attribute_store(state, unit, ir::tags::Tag::Top, receiver, literal, key, value)?;
    if !block_has_terminator(state) {
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    }
    state.builder.position_at_end(after_bb);
    Ok(())
}

/// `object.__setattr__(receiver, key, value)`: a literal name writes the slot
/// (or the function-attribute table) the way a plain `SetAttr` does; a name
/// known only at run time goes to the runtime's by-name store.
fn emit_raw_attribute_store<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    receiver_tag: ir::tags::Tag,
    receiver: RuntimeValue<'ctx>,
    literal: Option<&str>,
    key: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let Some(name) = literal else {
        emit_attribute_call(state, unit, "pyib_object_setattr", &[
            receiver.payload().into(), receiver.tag().into(), key.payload().into(), key.tag().into(),
            value.payload().into(), value.tag().into(),
        ])?;
        return Ok(());
    };
    let function_store = |state: &mut CompilerState<'ctx>| -> Result<(), String> {
        let name_value = emit_static_str(state, name)?;
        state.builder.build_call(state.rt.get("pyib_function_attr_set"), &[
            receiver.payload().into(), receiver.tag().into(), name_value.into(),
            value.payload().into(), value.tag().into(),
        ], "").map_err(builder_error)?;
        Ok(())
    };
    let instance_store = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<(), String> {
        push_value(state, unit, value)?;
        push_value(state, unit, receiver)?;
        let mut instruction = placeholder_instruction("STORE_ATTR", 0);
        instruction.argval = JsonValue::String(name.to_owned());
        emit_store_attr(state, unit, &instruction)
    };
    match receiver_tag {
        ir::tags::Tag::Function | ir::tags::Tag::Closure => function_store(state),
        ir::tags::Tag::Top | ir::tags::Tag::Bottom if !state.function_indices.is_empty() => {
            let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
                .ok_or("attribute store outside a function")?;
            let function_bb = state.context.append_basic_block(function, "raw_store_function");
            let instance_bb = state.context.append_basic_block(function, "raw_store_instance");
            let after_bb = state.context.append_basic_block(function, "raw_store_done");
            let is_function = emit_tag_in(state, receiver.tag(), &[TAG_FUNCTION, TAG_CLOSURE])?;
            state.builder.build_conditional_branch(is_function, function_bb, instance_bb).map_err(builder_error)?;
            state.builder.position_at_end(function_bb);
            function_store(state)?;
            state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
            state.builder.position_at_end(instance_bb);
            instance_store(state, unit)?;
            if !block_has_terminator(state) {
                state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
            }
            state.builder.position_at_end(after_bb);
            Ok(())
        }
        _ => instance_store(state, unit),
    }
}

fn has_getattr_override(state: &CompilerState<'_>) -> bool {
    !state.member_implementations("__getattr__", false).is_empty()
}

/// What `getattr`/`hasattr` with a run-time name answer when neither the
/// instance nor its class has the attribute and `__getattr__` did not supply it.
#[derive(Clone, Copy)]
enum AttributeMiss<'ctx> {
    /// `getattr(obj, name)`: the AttributeError stands.
    Raise,
    /// `getattr(obj, name, default)`.
    Default(RuntimeValue<'ctx>),
    /// `hasattr(obj, name)`, which answers with a bool throughout.
    False,
}

/// `getattr`/`hasattr` with a run-time name, in a program where some class
/// defines `__getattr__`. The runtime's lookup (`runtime/protocol.c`) knows
/// slots, `$dict` and class members but not compiled methods, so a miss on an
/// instance of such a class calls the override, as CPython does. Only
/// AttributeError from it means "missing"; any other exception propagates.
fn emit_lookup_with_getattr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    receiver: RuntimeValue<'ctx>,
    name: RuntimeValue<'ctx>,
    miss: AttributeMiss<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let instruction = placeholder_instruction("CALL", 0);
    let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
        .ok_or("attribute lookup outside a function")?;
    let payload_ptr = entry_alloca(state, state.f64_type, "getattr_override_value")?;
    let tag_ptr = entry_alloca(state, state.i32_type, "getattr_override_tag")?;
    let store = |state: &CompilerState<'ctx>, value: RuntimeValue<'ctx>| -> Result<(), String> {
        state.builder.build_store(payload_ptr, value.payload()).map_err(builder_error)?;
        state.builder.build_store(tag_ptr, value.tag()).map_err(builder_error)?;
        Ok(())
    };
    let bool_value = |state: &CompilerState<'ctx>, value: bool| RuntimeValue::new(
        state.f64_type.const_float(f64::from(u8::from(value))), tag_const(state, TAG_BOOL));
    let found_bb = state.context.append_basic_block(function, "getattr_found");
    let missed_bb = state.context.append_basic_block(function, "getattr_missed");
    let class_bb = state.context.append_basic_block(function, "getattr_override_class");
    let hook_bb = state.context.append_basic_block(function, "getattr_override");
    let absent_bb = state.context.append_basic_block(function, "getattr_absent");
    let after_bb = state.context.append_basic_block(function, "getattr_done");

    let found = state.builder.build_call(state.rt.get("pyib_object_hasattr"), &[
        receiver.payload().into(), receiver.tag().into(), name.payload().into(), name.tag().into(),
    ], "getattr_present").map_err(builder_error)?.try_as_basic_value().basic()
        .ok_or("pyib_object_hasattr returned void")?.into_float_value();
    let found = state.builder.build_float_compare(inkwell::FloatPredicate::ONE, found,
        state.f64_type.const_zero(), "getattr_is_present").map_err(builder_error)?;
    state.builder.build_conditional_branch(found, found_bb, missed_bb).map_err(builder_error)?;

    // The ordinary lookup, which can no longer miss.
    let runtime_getattr = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
        let none = none_value(state);
        let out_tag = entry_alloca(state, state.i32_type, "getattr_runtime_tag")?;
        let payload = emit_attribute_call(state, unit, "pyib_object_getattr", &[
            receiver.payload().into(), receiver.tag().into(), name.payload().into(), name.tag().into(),
            state.i32_type.const_zero().into(), none.payload().into(), none.tag().into(), out_tag.into(),
        ])?;
        let tag = state.builder.build_load(state.i32_type, out_tag, "getattr_runtime_tag_value")
            .map_err(builder_error)?.into_int_value();
        Ok(RuntimeValue::new(payload, tag))
    };
    state.builder.position_at_end(found_bb);
    let value = match miss {
        AttributeMiss::False => bool_value(state, true),
        _ => runtime_getattr(state, unit)?,
    };
    store(state, value)?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;

    state.builder.position_at_end(missed_bb);
    let is_object = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
        tag_const(state, TAG_OBJECT), "getattr_on_instance").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_object, class_bb, absent_bb).map_err(builder_error)?;
    state.builder.position_at_end(class_bb);
    let class_id = emit_object_class(state, unit, receiver)?;
    let mut overriding: Vec<u64> = state.classes.iter()
        .filter(|(class, _)| state.resolve_member(class, "__getattr__", false).is_some())
        .map(|(_, info)| info.index)
        .collect();
    overriding.sort_unstable();
    let cases: Vec<_> = overriding.iter().map(|index| (state.i32_type.const_int(*index, false), hook_bb)).collect();
    state.builder.build_switch(class_id, absent_bb, &cases).map_err(builder_error)?;

    state.builder.position_at_end(hook_bb);
    let name_info = StackValueInfo { runtime: name, known_tag: Some(TAG_STRING), known_string_id: None,
        known_argparser_id: None, known_global_name: None };
    push_value(state, unit, receiver)?;
    // An AttributeError from the override is caught below, so the call's own
    // propagation checks must not carry it out of the frame first.
    let catches = !matches!(miss, AttributeMiss::Raise) && state.uses_exceptions;
    let deferred = std::mem::replace(&mut state.defer_propagation, catches);
    let called = emit_method_call(state, unit, &instruction, "__getattr__", &[name_info], None, None);
    state.defer_propagation = deferred;
    called?;
    let supplied = pop_value(state, unit)?;
    let supplied = match miss {
        AttributeMiss::False => bool_value(state, true),
        _ => supplied,
    };
    if matches!(miss, AttributeMiss::Raise) || !state.uses_exceptions {
        emit_propagation_check(state, unit, &instruction)?;
        store(state, supplied)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    } else {
        let pending = state.builder.build_load(state.i32_type, state.exc_type_ptr, "getattr_raised")
            .map_err(builder_error)?.into_int_value();
        let pending = state.builder.build_int_compare(inkwell::IntPredicate::NE, pending,
            state.i32_type.const_zero(), "getattr_did_raise").map_err(builder_error)?;
        let supplied_bb = state.context.append_basic_block(function, "getattr_supplied");
        let raised_bb = state.context.append_basic_block(function, "getattr_raised");
        let other_bb = state.context.append_basic_block(function, "getattr_other_error");
        state.builder.build_conditional_branch(pending, raised_bb, supplied_bb).map_err(builder_error)?;
        state.builder.position_at_end(supplied_bb);
        store(state, supplied)?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
        // AttributeError is "not there"; anything else goes back in flight.
        state.builder.position_at_end(raised_bb);
        let exception = emit_catch_current(state)?;
        let exception = StackValueInfo { runtime: exception, known_tag: Some(TAG_EXCEPTION), known_string_id: None,
            known_argparser_id: None, known_global_name: None };
        let attribute_error = StackValueInfo {
            runtime: RuntimeValue::new(state.f64_type.const_float(EXC_CODE_ATTRIBUTE as f64), tag_const(state, TAG_EXC_CLASS)),
            known_tag: Some(TAG_EXC_CLASS), known_string_id: None, known_argparser_id: None, known_global_name: None,
        };
        let matched = emit_exc_match_info(state, unit, exception, attribute_error)?;
        state.builder.build_conditional_branch(matched, absent_bb, other_bb).map_err(builder_error)?;
        state.builder.position_at_end(other_bb);
        emit_raise_value(state, unit, exception)?;
        emit_propagation_check(state, unit, &instruction)?;
        store(state, none_value(state))?;
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    }

    state.builder.position_at_end(absent_bb);
    let absent = match miss {
        AttributeMiss::False => bool_value(state, false),
        AttributeMiss::Default(default) => default,
        AttributeMiss::Raise => runtime_getattr(state, unit)?,
    };
    store(state, absent)?;
    if !block_has_terminator(state) {
        state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    }
    state.builder.position_at_end(after_bb);
    let payload = state.builder.build_load(state.f64_type, payload_ptr, "getattr_override_result")
        .map_err(builder_error)?.into_float_value();
    let tag = state.builder.build_load(state.i32_type, tag_ptr, "getattr_override_result_tag")
        .map_err(builder_error)?.into_int_value();
    Ok(RuntimeValue::new(payload, tag))
}

pub(crate) fn placeholder_instruction(name: &str, offset: usize) -> PyInstruction {
    PyInstruction {
        opname: name.to_owned(),
        arg: None,
        argval: JsonValue::Null,
        argrepr: String::new(),
        offset,
    }
}

/// Which builtin's method table a receiver's tag settles, if any.
///
/// The tag-settled arms of `emit_load_attr`, in its order. Only the tags the
/// lattice can actually produce are here: a Path, a file and an argparser all
/// arrive as `Top`, so they fall through to the user-method rules exactly as
/// they do in the emitter when the tag is unknown.
/// Whether some builtin type *this program uses* has a member of this name.
///
/// The table knows which types claim a name; only the compile knows which of
/// those types the program can actually produce. Without the second half, a
/// class attribute called `name` would be refused in a program that never
/// touches `pathlib`.
fn ambiguous_builtin_member(state: &CompilerState<'_>, name: &str) -> Option<ir::tags::Tag> {
    use ir::tags::Tag;
    [
        (Tag::Path, state.uses_paths),
        (Tag::File, state.uses_paths),
        (Tag::Exception, state.uses_exceptions),
    ]
    .into_iter()
    .find(|(tag, present)| {
        *present && ir::builtins::attribute_of(*tag, name).is_some()
    })
    .map(|(tag, _)| tag)
}

/// Whether an attribute read on an unsettled receiver has to ask the runtime
/// tag whether it is an ndarray: arrays are in use, the name is one of an
/// array's attributes, and no other builtin kind claims it.
/// Whether a read of `start`, `stop` or `step` on an unsettled receiver may
/// be a slice object's: the lattice has no slice tag, so the bound is read
/// from the row under a run-time tag test (`emit_untyped_slice_attribute`).
fn untyped_slice_attribute(state: &CompilerState<'_>, tag: ir::tags::Tag, name: &str) -> bool {
    matches!(tag, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
        && matches!(name, "start" | "stop" | "step")
        && state.uses_slice_objects()
}

/// `s.start`, `s.stop`, `s.step` where `s` may be a slice object: a slice
/// reads its row's element, anything else takes `other`. In a program
/// without classes there is nothing else such a read can be, so the other
/// arm traps with CPython's complaint.
fn emit_untyped_slice_attribute<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    other: impl FnOnce(&mut CompilerState<'ctx>, &mut UnitState<'ctx>) -> Result<RuntimeValue<'ctx>, String>,
) -> Result<RuntimeValue<'ctx>, String> {
    let position = match name {
        "start" => 0,
        "stop" => 1,
        _ => 2,
    };
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("slice attribute outside a function")?;
    let slice_bb = state.context.append_basic_block(function, "untyped_attr_slice");
    let other_bb = state.context.append_basic_block(function, "untyped_attr_not_slice");
    let after_bb = state.context.append_basic_block(function, "untyped_attr_slice_after");
    let is_slice = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
        tag_const(state, TAG_SLICE), "untyped_attr_is_slice").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_slice, slice_bb, other_bb).map_err(builder_error)?;
    state.builder.position_at_end(slice_bb);
    let bound = emit_list_load_index(state, unit, receiver, state.i32_type.const_int(position, false))?;
    let slice_end = state.builder.get_insert_block().ok_or("no block after slice attribute")?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(other_bb);
    if !state.uses_objects() {
        emit_trap(state, &format!("pyib: '{name}' read on a value that is not a slice"))?;
        state.builder.position_at_end(after_bb);
        return Ok(bound);
    }
    let other = other(state, unit)?;
    let other_end = state.builder.get_insert_block().ok_or("no block after attribute")?;
    state.builder.build_unconditional_branch(after_bb).map_err(builder_error)?;
    state.builder.position_at_end(after_bb);
    let payload = state.builder.build_phi(state.f64_type, "slice_attr_value").map_err(builder_error)?;
    payload.add_incoming(&[(&bound.payload(), slice_end), (&other.payload(), other_end)]);
    let tag = state.builder.build_phi(state.i32_type, "slice_attr_tag").map_err(builder_error)?;
    tag.add_incoming(&[(&bound.tag(), slice_end), (&other.tag(), other_end)]);
    Ok(RuntimeValue::new(payload.as_basic_value().into_float_value(), tag.as_basic_value().into_int_value()))
}

fn untyped_array_attribute(state: &CompilerState<'_>, tag: ir::tags::Tag, name: &str) -> bool {
    matches!(tag, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
        && state.uses_arrays()
        && ir::builtins::attribute_of(ir::tags::Tag::Array, name).is_some()
        && ambiguous_builtin_member(state, name).is_none()
}

/// Whether a method call on an unsettled receiver names both an ndarray
/// method and a user class's method -- the shape of a wrapper class, whose
/// `sum` calls `self.data.sum`. `untyped_array_method` leaves these to the
/// instance dispatch, which on its own would send the ndarray there too.
fn untyped_array_collision(state: &CompilerState<'_>, tag: ir::tags::Tag, name: &str) -> bool {
    matches!(tag, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
        && state.uses_arrays()
        && state.uses_objects()
        && state.is_method_name(name)
        && ir::builtins::has_method(ir::tags::Tag::Array, name)
}

/// Whether `emit_dynamic_load_attr` has an arm for this receiver type.
///
/// It branches Path against instance and traps on anything else, so an
/// Exception whose tag the lattice lost cannot go through it: the emitter reads
/// `args` and `__cause__` off the exception tables from a *known* tag, and the
/// dynamic helper would send it to the attribute storage and trap. Better tags are
/// the fix there, not a wider dispatch.
fn dynamic_attr_covers(claimed: ir::tags::Tag) -> bool {
    matches!(claimed, ir::tags::Tag::Path)
}

fn builtin_method_kind(tag: ir::tags::Tag, name: &str) -> Option<BuiltinMethod> {
    use ir::tags::Tag;
    // Which *type* has the method is the table's answer; which emitter handles
    // it is this function's. Splitting it that way is what keeps the table free
    // of codegen and keeps this from carrying a second copy of every method
    // name -- the copy that drifted and cost `mkdir` an emission failure.
    if !ir::builtins::has_method(tag, name) {
        return None;
    }
    match tag {
        Tag::Str => Some(BuiltinMethod::Str),
        Tag::List | Tag::Tuple => Some(BuiltinMethod::List),
        Tag::Dict => Some(BuiltinMethod::Dict),
        Tag::Set => Some(BuiltinMethod::Set),
        Tag::Path => Some(BuiltinMethod::Path),
        Tag::Bytes => Some(BuiltinMethod::Bytes),
        Tag::File => Some(BuiltinMethod::File),
        Tag::WFile => Some(BuiltinMethod::WFile),
        Tag::CsvWriter => Some(BuiltinMethod::CsvWriter),
        Tag::Pattern => Some(BuiltinMethod::Pattern),
        Tag::Match => Some(BuiltinMethod::Match),
        Tag::Argparser => Some(BuiltinMethod::Argparser),
        Tag::Array => Some(BuiltinMethod::Array),
        Tag::NumpyDtype => Some(BuiltinMethod::NumpyDtype),
        Tag::Widget => Some(BuiltinMethod::Widget),
        Tag::Var => Some(BuiltinMethod::Var),
        Tag::Image => Some(BuiltinMethod::Image),
        Tag::Generator => Some(BuiltinMethod::Generator),
        _ => None,
    }
}

#[derive(Clone, Copy)]
enum BuiltinMethod {
    Str,
    List,
    Dict,
    Set,
    /// `count`/`index`, which both `str` and `list` define: the emitter defers
    /// the choice to a runtime tag test rather than assuming list.
    Shared,
    /// `Path.exists`, `Path.open`, `Path.mkdir`.
    Path,
    /// `b.decode()`.
    Bytes,
    /// `file.read`, `file.close`.
    File,
    /// `file.write`, `file.writelines`, `file.close` on a file open for writing.
    WFile,
    /// `writer.writerow`, `.writerows`, `.writeheader`.
    CsvWriter,
    /// `p.search`, `.match`, `.fullmatch`, `.findall`, `.sub`, `.subn`, `.split`.
    Pattern,
    /// `m.group`, `.groups`, `.start`, `.end`, `.span`.
    Match,
    /// `parser.add_argument`, `parser.parse_args`.
    Argparser,
    /// `a.sum`, `a.mean`, `a.min`, `a.max`, `a.copy`, `a.reshape`.
    Array,
    NumpyDtype,
    /// A Tk widget: `w.pack()`, `w.grid()`, `root.mainloop()`. `DESIGN.md#tkinter`.
    Widget,
    /// A Tk variable: `v.get()`/`v.set(x)`/`v.trace_add(...)`.
    Var,
    /// `g.send(x)`, `g.close()`, `g.throw(E)` on a suspended generator.
    Generator,
    Image,
    /// `"{}".format(x)`. Not a string method in pyib's sense -- it substitutes
    /// into a template that must be a compile-time constant -- so the emitter
    /// gives it its own call target and so does this.
    Format,
}

/// Where `receiver.name(...)` goes when the lattice did *not* settle the
/// receiver -- `emit_load_attr`'s tail, in its order.
///
/// The receiver's tag is unknown here but known at *runtime*, which is the whole
/// reason the emitter has these arms: `def hits(x, n): return x.count(n)` serves
/// a string and a list alike. Reproducing the order matters, because a name a
/// class also defines must not be routed to a builtin.
///
/// `None` means no rule applies and the call is a user method (or a refusal,
/// which `can_emit` decides).
/// A method call whose receiver could be an instance or a builtin container,
/// decided where the answer actually is: at runtime, on the tag.
///
/// Two names meeting is ordinary Python -- a class with an `add` and a `set`
/// with one -- and until this existed the compiler picked the class whenever a
/// class defined the name, whatever the receiver turned out to be. That is a
/// wrong answer rather than a refusal: `self.items.add(x)` inside a class that
/// defines `add` called *itself*, and only ran out of stack because the
/// recursion was infinite. `tests/method_name_collision.py` is that program.
///
/// The shape is the one `emit_object_or_builtin_method`'s two callees already
/// have: each pops the receiver and pushes one result, so each arm pushes its
/// own copy and the merge reads a slot both wrote. `TAG_OBJECT` is the only
/// thing tested, because an instance is the only receiver a *class* method can
/// have; everything else is the builtin's.
#[allow(clippy::too_many_arguments)]
fn emit_object_or_builtin_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    kind: BuiltinMethod,
    receiver: RuntimeValue<'ctx>,
    args: &[StackValueInfo<'ctx>],
    kwnames: Option<&[String]>,
) -> Result<(), String> {
    // The receiver the caller pushed for the single-arm path: this one pushes
    // its own in each branch, so the stack it left has to come back off.
    let _ = pop_value(state, scratch)?;
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "no current function for a method dispatch".to_owned())?;
    let payload_slot = entry_alloca(state, state.f64_type, "method_result")?;
    let tag_slot = entry_alloca(state, state.i32_type, "method_result_tag")?;
    let is_object = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            receiver.tag(),
            tag_const(state, TAG_OBJECT),
            "receiver_is_object",
        )
        .map_err(builder_error)?;
    let is_class = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        receiver.tag(), tag_const(state, TAG_CLASS), "receiver_is_class").map_err(builder_error)?;
    let is_tuple = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        receiver.tag(), tag_const(state, TAG_TUPLE), "receiver_is_tuple").map_err(builder_error)?;
    let is_object = state.builder.build_or(is_object, is_class, "receiver_object_or_class").map_err(builder_error)?;
    let is_object = state.builder.build_or(is_object, is_tuple, "receiver_native_class").map_err(builder_error)?;
    let object_bb = state.context.append_basic_block(function, "method_object");
    let builtin_bb = state.context.append_basic_block(function, "method_builtin");
    let merge_bb = state.context.append_basic_block(function, "method_dispatched");
    state
        .builder
        .build_conditional_branch(is_object, object_bb, builtin_bb)
        .map_err(builder_error)?;

    let arm = |state: &mut CompilerState<'ctx>,
                   scratch: &mut UnitState<'ctx>,
                   block: inkwell::basic_block::BasicBlock<'ctx>,
                   emit: &mut dyn FnMut(
        &mut CompilerState<'ctx>,
        &mut UnitState<'ctx>,
    ) -> Result<(), String>|
     -> Result<(), String> {
        state.builder.position_at_end(block);
        push_value(state, scratch, receiver)?;
        emit(state, scratch)?;
        if block_has_terminator(state) { return Ok(()); }
        let result = pop_value(state, scratch)?;
        state
            .builder
            .build_store(payload_slot, result.payload())
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_slot, result.tag())
            .map_err(builder_error)?;
        // Whichever block the arm ended in -- both callees may have split it.
        state
            .builder
            .build_unconditional_branch(merge_bb)
            .map_err(builder_error)?;
        Ok(())
    };

    let owned: Vec<StackValueInfo<'ctx>> = args.to_vec();
    let kw = kwnames.map(|names| names.to_vec());
    // Whether any class's `name` can take this call. When none can -- a
    // `Loader.get(self, name)` beside a `config.get(key, default)` on a decoded
    // document -- the builtin arm is the call's only meaning, and an instance
    // reaching the object arm is CPython's TypeError at run time rather than
    // a compile error for a branch the program may never take.
    let object_binds = match state.member_binding(name) {
        Ok(binding) => {
            let argc = owned.len() + usize::from(binding != MemberBinding::Static);
            state.member_implementations(name, false).iter().any(|(_, qualname)| {
                crate::compiler::objects::arm_takes_call(state, qualname, argc, kw.as_deref())
            })
        }
        Err(_) => true,
    };
    arm(state, scratch, object_bb, &mut |state, scratch| {
        if object_binds {
            return emit_method_call(state, scratch, instruction, name, &owned, kw.as_deref(), None);
        }
        let message = "method does not take these arguments";
        let _ = pop_value(state, scratch)?;
        if state.uses_exceptions {
            emit_raise_builtin(state, scratch, instruction, EXC_CODE_TYPE, message)?;
        } else {
            emit_trap(state, message)?;
        }
        Ok(())
    })?;
    arm(state, scratch, builtin_bb, &mut |state, scratch| {
        if matches!(kind, BuiltinMethod::Str)
            && kw.as_ref().is_some_and(|names| !names.is_empty())
            && !string_keywords_supported(name, owned.len(), kw.as_deref().unwrap_or(&[]))
        {
            let message = "string method does not accept these keyword arguments";
            let _ = pop_value(state, scratch)?;
            if state.uses_exceptions {
                emit_raise_builtin(state, scratch, instruction, EXC_CODE_TYPE, message)?;
            } else {
                emit_trap(state, message)?;
            }
            return Ok(());
        }
        emit_builtin_method(state, scratch, instruction, name, kind, owned.clone(), kw.as_deref().unwrap_or(&[]))
    })?;

    state.builder.position_at_end(merge_bb);
    let payload = state
        .builder
        .build_load(state.f64_type, payload_slot, "method_result_value")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "method_result_tag_value")
        .map_err(builder_error)?
        .into_int_value();
    push_value(state, scratch, RuntimeValue::new(payload, tag))
}

/// One builtin method emitter, chosen by the kind rather than by the tag.
///
/// The arms are the same ones the `CallMethod` match has; they are here so the
/// dispatch above can reach one without repeating that match.
fn emit_builtin_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    kind: BuiltinMethod,
    args: Vec<StackValueInfo<'ctx>>,
    kwnames: &[String],
) -> Result<(), String> {
    match kind {
        BuiltinMethod::Shared => emit_shared_method(state, scratch, instruction, name, args),
        BuiltinMethod::List => emit_list_method(state, scratch, instruction, name, args),
        BuiltinMethod::Str => emit_string_method(state, scratch, instruction, name, args, kwnames),
        BuiltinMethod::Dict => emit_dict_method(state, scratch, instruction, name, args),
        BuiltinMethod::Set => emit_set_method(state, scratch, instruction, name, args),
        BuiltinMethod::NumpyDtype => emit_numpy_dtype_method(state, scratch, instruction, name, args),
        BuiltinMethod::Array => emit_array_method(state, scratch, instruction, name, args, &[]),
        BuiltinMethod::Bytes => {
            let receiver = pop_value(state, scratch)?;
            emit_receiver_tag_guard(state, scratch, instruction, receiver, TAG_BYTES)?;
            let value = emit_bytes_method(state, scratch, instruction, name, receiver, &args, kwnames)?;
            push_value(state, scratch, value)
        }
        // `sole_builtin_kind` only ever names the six above; a kind that needs
        // more than the receiver and its arguments -- a path, a parser, a
        // widget -- cannot be one arm of a two-way branch, and is refused in
        // `can_emit` before reaching here.
        _ => Err(format!("'{name}' has no runtime-dispatchable builtin emitter")),
    }
}

/// The builtin emitter this *name* picks out on its own, when exactly one does.
///
/// The question `dynamic_method_kind` asks after it has decided no class claims
/// the name; asked separately here because the interesting case is the one where
/// a class *does* claim it and the receiver's type is unknown. Then neither
/// answer can be chosen at compile time and the emitter dispatches on the
/// runtime tag -- which it can only do if it knows which builtin emitter the
/// other arm would be.
///
fn string_keywords_supported(name: &str, argc: usize, names: &[String]) -> bool {
    (name == "encode" && argc <= 2
        && names.iter().all(|n| matches!(n.as_str(), "encoding" | "errors")))
        || (name == "expandtabs" && argc == 1 && names == ["tabsize"])
        || (matches!(name, "split" | "rsplit") && argc <= 2
            && names.iter().all(|n| matches!(n.as_str(), "sep" | "maxsplit")))
}

/// `None` unless *this* call can be sent to a builtin emitter without knowing
/// the receiver's type, which is a narrower question than "does a builtin have
/// this name".
///
/// Two things have to hold, and the second is the reason this is a short list
/// rather than a scan of the registry. **One** builtin in this program can
/// claim the name: a Tk menu has an `add` and so does a set, but a program that
/// never imports tkinter cannot produce a widget, so `add` is not ambiguous in
/// it. And the call's **arity** has to be one that builtin takes — because both
/// arms of the dispatch are emitted, so a builtin emitter that refuses these
/// arguments would fail the compile for a branch the program may never reach.
/// `class_attr_slots.py` is that program: its class has a `get()` and a dict's
/// `get` wants an argument, so the dict arm cannot be built at all.
///
/// The registry records names and result types, not arities, so the arities
/// below are stated here and are the ones checked against their emitters. Every
/// name not in this list keeps the behaviour it has always had — the class
/// method — which is right whenever the receiver is an instance and is what the
/// rest of the corpus depends on.
fn dispatchable_builtin(
    state: &CompilerState<'_>,
    name: &str,
    argc: usize,
) -> Option<BuiltinMethod> {
    // A set's mutators, all of which take exactly the one element. `add` is the
    // one that matters: `self.items.add(x)` inside a class that also defines
    // `add` is ordinary Python, and it used to call itself.
    if matches!(name, "add" | "discard") && argc == 1 && !tk_types_reachable(state) {
        return Some(BuiltinMethod::Set);
    }
    // A class can define these names too. For an unsettled receiver, retain
    // both the class and string arms instead of calling the class on a string.
    if (matches!(name, "removeprefix" | "removesuffix") && argc == 1)
        || (matches!(name, "casefold" | "isidentifier") && argc == 0)
        || (name == "expandtabs" && argc <= 1)
        || (matches!(name, "split" | "rsplit") && argc <= 2)
        || (name == "replace" && (2..=3).contains(&argc))
        || (matches!(name, "find" | "rfind" | "rindex") && (1..=3).contains(&argc))
        // A tokenizer class has an `encode` and a `decode` of its own, and
        // calls `piece.encode("utf-8")` on a str it got from a list -- which
        // used to call the class's `encode` on the str, recursing until the
        // stack ran out.
        || (name == "encode" && argc <= 2)
    {
        return Some(BuiltinMethod::Str);
    }
    if name == "decode" && argc <= 2 {
        return Some(BuiltinMethod::Bytes);
    }
    // A dict's readers. The receiver is unsettled whenever it came out of
    // `json.loads`, and a class with a `get` of its own -- a weight loader,
    // a cache -- is common enough that `config.get("key", default)` used to
    // be bound to it and refused. Tk's `get` is the other claimant (an
    // `Entry` or `Text`), so not when Tk types can exist.
    if ((name == "get" && (1..=2).contains(&argc))
        || (matches!(name, "keys" | "values" | "items") && argc == 0))
        && !tk_types_reachable(state)
    {
        return Some(BuiltinMethod::Dict);
    }
    None
}

fn dynamic_method_kind(state: &CompilerState<'_>, name: &str) -> Option<BuiltinMethod> {
    if state.uses_objects() && state.is_method_name(name) {
        return None;
    }
    builtin_method_kind_by_name(state, name)
}

/// The builtin method kind a name picks out when the receiver's type is
/// unknown and no class claims the name as a method, but some class stores an
/// *attribute* of that name (`self.lower = True` beside `text.lower()`): the
/// attribute puts the name among the runtime method names, which made every
/// such call go to instance dispatch and fail on a str. `None` unless the
/// kind is one `emit_builtin_method` can emit.
fn attribute_shadowed_builtin_kind(state: &CompilerState<'_>, name: &str) -> Option<BuiltinMethod> {
    if !state.runtime_method_names.contains(name)
        || state.classes.keys().any(|class| state.resolve_member(class, name, false).is_some())
    {
        return None;
    }
    builtin_method_kind_by_name(state, name).filter(|kind| matches!(kind,
        BuiltinMethod::Shared | BuiltinMethod::List | BuiltinMethod::Str | BuiltinMethod::Dict
            | BuiltinMethod::Set | BuiltinMethod::Bytes))
}

fn builtin_method_kind_by_name(state: &CompilerState<'_>, name: &str) -> Option<BuiltinMethod> {
    if name == "format" {
        return Some(BuiltinMethod::Format);
    }
    if is_shared_string_method(name) {
        return Some(BuiltinMethod::Shared);
    }
    // A match or a pattern, before the string and list arms: `re.search` answers
    // a match *or* `None`, so its receiver is never settled and every
    // `m.group()` arrives here. `group`, `groups`, `span` and `fullmatch` are
    // names nothing else in this list claims, and `match`/`sub`/`subn` are
    // claimed by nothing but a pattern -- `split` and `findall` are left to the
    // string and list arms, which is why a pattern's are only reached through a
    // settled `Tag::Pattern` receiver.
    if re_types_reachable(state) {
        for (tag, kind) in [
            (ir::tags::Tag::Match, BuiltinMethod::Match),
            (ir::tags::Tag::Pattern, BuiltinMethod::Pattern),
        ] {
            if ir::builtins::has_method(tag, name)
                && !is_shared_string_method(name)
                && !is_list_method(name)
                && !is_string_method(name)
            {
                return Some(kind);
            }
        }
    }
    if is_list_method(name) {
        return Some(BuiltinMethod::List);
    }
    if is_string_method(name) {
        return Some(BuiltinMethod::Str);
    }
    // The tkinter types, and only in a program that imports tkinter. Without
    // the guard a *set* attribute's `s.add(x)` was emitted as a Tk menu's
    // `add`: `add` is not a list or string method, so the widget arm was the
    // first to claim it, and the answer came back wrong in a program with no
    // GUI in it at all.
    if tk_types_reachable(state) {
        for (tag, kind) in [
            (ir::tags::Tag::Widget, BuiltinMethod::Widget),
            (ir::tags::Tag::Var, BuiltinMethod::Var),
            (ir::tags::Tag::Image, BuiltinMethod::Image),
        ] {
            if ir::builtins::has_method(tag, name) {
                return Some(kind);
            }
        }
    }
    // Then the two container types the order above never reached. Last,
    // deliberately: a name `list` claims as well -- `pop`, `remove`, `clear`,
    // `update` -- keeps resolving the way it always has, so nothing that
    // compiles today changes its mind. What this adds is the names *only* a
    // set or a dict has.
    for (tag, kind) in [
        (ir::tags::Tag::Set, BuiltinMethod::Set),
        (ir::tags::Tag::Dict, BuiltinMethod::Dict),
        // A path or bytes reached through an untyped parameter --
        // `def load(path): path.open()`. Their emitters read the payload as
        // a string or list id, so the call site checks the tag first
        // (`emit_receiver_tag_guard`).
        (ir::tags::Tag::Path, BuiltinMethod::Path),
        (ir::tags::Tag::Bytes, BuiltinMethod::Bytes),
    ] {
        if ir::builtins::has_method(tag, name) {
            return Some(kind);
        }
    }
    None
}

/// Before a builtin emitter that reads its receiver's payload as one table's
/// id, check that an unsettled receiver really carries `tag`: AttributeError
/// otherwise, as CPython raises for a method the object does not have.
fn emit_receiver_tag_guard<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    receiver: RuntimeValue<'ctx>,
    tag: u64,
) -> Result<(), String> {
    if receiver.tag().get_zero_extended_constant() == Some(tag) {
        return Ok(());
    }
    let other = state
        .builder
        .build_int_compare(inkwell::IntPredicate::NE, receiver.tag(), tag_const(state, tag), "receiver_other_tag")
        .map_err(builder_error)?;
    let status = state
        .builder
        .build_int_z_extend(other, state.i32_type, "receiver_tag_status")
        .map_err(builder_error)?;
    emit_runtime_status_check(state, scratch, instruction, status, 1, EXC_CODE_ATTRIBUTE, "object has no such attribute")
}

/// Whether a Tk widget, variable or image can exist in this program at all.
///
/// Asked of the *imports*, not of `known_modules`, which holds every builtin
/// module name whatever the program did with them.
/// Whether this program imports `re`, which is what lets a method name below
/// resolve to a pattern or a match.
///
/// The same guard `tk_types_reachable` is, and for the same reason: `match`,
/// `group` and `split` are ordinary words, and claiming them in a program with
/// no regular expressions in it would take a name away from something else.
fn re_types_reachable(state: &CompilerState<'_>) -> bool {
    state
        .import_names
        .values()
        .any(|module| module == "re")
}

fn tk_types_reachable(state: &CompilerState<'_>) -> bool {
    state
        .import_names
        .values()
        .any(|module| module == "tkinter" || module.starts_with("tkinter."))
}

/// Which emitter a method call reaches: the tag-settled arms first, then the
/// runtime-dispatch ones. One function so `can_emit` and emission cannot
/// disagree about a call they both have to classify.
fn method_kind(
    state: &CompilerState<'_>,
    tag: ir::tags::Tag,
    name: &str,
) -> Option<BuiltinMethod> {
    // `format` is reached whatever the receiver's tag says, because the emitter
    // reaches it after every tag-settled arm has declined -- a string receiver
    // included, since `format` is not in `is_string_method`.
    if name == "format" && !(state.uses_objects() && state.is_method_name(name)) {
        return Some(BuiltinMethod::Format);
    }
    builtin_method_kind(tag, name).or_else(|| match known_tag_of(tag) {
        // A settled tag that reached no arm above is not a builtin receiver at
        // all -- an object, a number -- so the runtime rules must not apply.
        Some(_) => None,
        None => dynamic_method_kind(state, name),
    })
}

/// Whether a method call on an untyped receiver goes through
/// `emit_untyped_array_method`: the program has arrays, the name is an array
/// method, and no user class claims it (that keeps its own class-or-builtin
/// dispatch). The other arm -- what the name resolves to without an array --
/// must be a kind `emit_builtin_method` can emit, or nothing.
fn untyped_array_method(state: &CompilerState<'_>, tag: ir::tags::Tag, name: &str) -> bool {
    matches!(tag, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
        && state.uses_arrays()
        && ir::builtins::has_method(ir::tags::Tag::Array, name)
        && !(state.uses_objects() && state.is_method_name(name))
        && match method_kind(state, tag, name) {
            None => true,
            Some(kind) => matches!(kind, BuiltinMethod::Shared | BuiltinMethod::List
                | BuiltinMethod::Str | BuiltinMethod::Dict | BuiltinMethod::Set),
        }
}

/// An array method on a receiver the compiler could not type. Resolving by
/// name alone sent `x.copy()` on an array to the *set* emitter, which read the
/// set tables with an array id. Test the tag instead: an array takes the
/// array emitter; anything else takes what the name resolved to before, or
/// stops with a message when nothing claims it. Pushes the result.
fn emit_untyped_array_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    receiver: RuntimeValue<'ctx>,
    args: Vec<StackValueInfo<'ctx>>,
    kwnames: &[String],
    other: Option<BuiltinMethod>,
) -> Result<(), String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("method call outside a function")?;
    let payload_slot = entry_alloca(state, state.f64_type, "untyped_method_result")?;
    let tag_slot = entry_alloca(state, state.i32_type, "untyped_method_result_tag")?;
    let array_bb = state.context.append_basic_block(function, "untyped_method_array");
    let other_bb = state.context.append_basic_block(function, "untyped_method_other");
    let merge_bb = state.context.append_basic_block(function, "untyped_method_merge");
    let is_array = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
        tag_const(state, TAG_ARRAY), "untyped_method_is_array").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_array, array_bb, other_bb).map_err(builder_error)?;
    for (block, array) in [(array_bb, true), (other_bb, false)] {
        state.builder.position_at_end(block);
        if !array && other.is_none() {
            emit_trap(state, &format!("pyib: '{name}' called on a value that is not an array"))?;
            continue;
        }
        // The name chose `other` without seeing the value. Confirm the tag
        // before using that emitter: a list reaching the set's `copy` read the
        // set tables with a list id. Shared names already branch inside.
        // `copy()`/`clear()` are a list's, a set's and a dict's alike, and the
        // name alone picked one: test the tag and take whichever it is.
        if !array && args.is_empty() && matches!(name, "copy" | "clear")
            && matches!(other, Some(BuiltinMethod::Set | BuiltinMethod::List | BuiltinMethod::Dict))
        {
            let bad_bb = state.context.append_basic_block(function, "untyped_container_bad");
            let mut cases = Vec::new();
            let kinds = [(BuiltinMethod::List, TAG_LIST, ir::tags::Tag::List),
                (BuiltinMethod::Set, TAG_SET, ir::tags::Tag::Set), (BuiltinMethod::Dict, TAG_DICT, ir::tags::Tag::Dict)];
            for (kind, tag, lattice) in kinds {
                if ir::builtins::has_method(lattice, name) {
                    cases.push((kind, tag, state.context.append_basic_block(function, "untyped_container_kind")));
                }
            }
            let switch_cases: Vec<_> = cases.iter().map(|(_, tag, block)| (tag_const(state, *tag), *block)).collect();
            state.builder.build_switch(receiver.tag(), bad_bb, &switch_cases).map_err(builder_error)?;
            state.builder.position_at_end(bad_bb);
            emit_trap(state, &format!(
                "pyib: '{name}' on a value whose type pyib could not determine is not supported"))?;
            for (kind, tag, block) in cases {
                state.builder.position_at_end(block);
                push_value(state, scratch, RuntimeValue::new(receiver.payload(), tag_const(state, tag)))?;
                emit_builtin_method(state, scratch, instruction, name, kind, Vec::new(), kwnames)?;
                if block_has_terminator(state) { continue; }
                let result = pop_value(state, scratch)?;
                state.builder.build_store(payload_slot, result.payload()).map_err(builder_error)?;
                state.builder.build_store(tag_slot, result.tag()).map_err(builder_error)?;
                state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
            }
            continue;
        }
        if !array {
            let expected: &[u64] = match other {
                Some(BuiltinMethod::Set) => &[TAG_SET],
                Some(BuiltinMethod::Dict) => &[TAG_DICT],
                Some(BuiltinMethod::List) => &[TAG_LIST, TAG_TUPLE],
                Some(BuiltinMethod::Str) => &[TAG_STRING],
                _ => &[],
            };
            if !expected.is_empty() {
                let mut matches = state.context.bool_type().const_zero();
                for tag in expected {
                    let same = state.builder.build_int_compare(inkwell::IntPredicate::EQ, receiver.tag(),
                        tag_const(state, *tag), "untyped_method_other_tag").map_err(builder_error)?;
                    matches = state.builder.build_or(matches, same, "untyped_method_other_ok")
                        .map_err(builder_error)?;
                }
                let ok_bb = state.context.append_basic_block(function, "untyped_method_other_ok");
                let bad_bb = state.context.append_basic_block(function, "untyped_method_other_bad");
                state.builder.build_conditional_branch(matches, ok_bb, bad_bb).map_err(builder_error)?;
                state.builder.position_at_end(bad_bb);
                emit_trap(state, &format!(
                    "pyib: '{name}' on a value whose type pyib could not determine is not supported"))?;
                state.builder.position_at_end(ok_bb);
            }
        }
        push_value(state, scratch, receiver)?;
        if array {
            emit_array_method(state, scratch, instruction, name, args.clone(), kwnames)?;
        } else {
            emit_builtin_method(state, scratch, instruction, name, other.unwrap_or(BuiltinMethod::Array),
                args.clone(), kwnames)?;
        }
        if block_has_terminator(state) { continue; }
        let result = pop_value(state, scratch)?;
        state.builder.build_store(payload_slot, result.payload()).map_err(builder_error)?;
        state.builder.build_store(tag_slot, result.tag()).map_err(builder_error)?;
        state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
    }
    state.builder.position_at_end(merge_bb);
    let payload = state.builder.build_load(state.f64_type, payload_slot, "untyped_method_value")
        .map_err(builder_error)?.into_float_value();
    let tag = state.builder.build_load(state.i32_type, tag_slot, "untyped_method_tag")
        .map_err(builder_error)?.into_int_value();
    push_value(state, scratch, RuntimeValue::new(payload, tag))
}

/// The class a value names, where it is a `ClassRef` this function built.
///
/// `C.m()` lowers the class to a value so both call forms meet in one place;
/// this reads the name back out, which is what lets the member be resolved from
/// the class the call named rather than dispatched over every class defining
/// it.
fn class_ref_name(func: &ir::Func, value: ir::ValueId) -> Option<String> {
    func.blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .find_map(|inst| match inst {
            ir::Inst::ClassRef { dst, name } if *dst == value => Some(name.clone()),
            _ => None,
        })
}

/// The qualified enum class a `Class`-tagged value names, where it is one.
///
/// A `ClassRef` carries the bare source name (`Color`), so it is resolved
/// against the defining module exactly as the `Construct` and `ClassRef`
/// codegen arms do. A class that reached here any other way -- through a
/// variable holding it -- has no `ClassRef` to read, and no name to resolve,
/// so this answers `None` rather than guess: a `Top` receiver may equally be
/// the list `Color.__members__` produced, and treating that as its class would
/// answer `len()` with the wrong count.
fn enum_receiver_class(
    state: &CompilerState<'_>,
    func: &ir::Func,
    obj: ir::ValueId,
) -> Option<String> {
    if !state.classes.values().any(|info| info.enum_kind.is_some()) {
        return None;
    }
    for block in &func.blocks {
        for inst in &block.insts {
            if let ir::Inst::ClassRef { dst, name } = inst {
                if *dst == obj {
                    let module = func
                        .name
                        .split_once(':')
                        .map(|(m, _)| m)
                        .unwrap_or("__main__");
                    let mut qual = resolve_ir_name(state, module, name);
                    if !state.classes.contains_key(&qual) {
                        qual = format!("{module}:{name}");
                    }
                    return state.is_enum(&qual).then_some(qual);
                }
            }
        }
    }
    None
}

/// The emitter's compile-time tag for a lattice tag, where there is one.
///
/// This is the bridge that lets an emitter helper take the *same* decision it
/// would have taken on its own path. `emit_binary_subscr` routes on
/// `known_tag`, falling back to a runtime dispatch when there is none -- so
/// handing it what the lattice proved is the difference between the IR path
/// emitting the same code and emitting a slower shape that merely agrees.
fn known_tag_of(tag: ir::tags::Tag) -> Option<u64> {
    use ir::tags::Tag;
    match tag {
        Tag::Str => Some(TAG_STRING),
        Tag::Bytes => Some(TAG_BYTES),
        Tag::BigInt => Some(TAG_BIGINT),
        Tag::List => Some(TAG_LIST),
        Tag::Tuple => Some(TAG_TUPLE),
        Tag::Dict => Some(TAG_DICT),
        Tag::Set => Some(TAG_SET),
        Tag::Array => Some(TAG_ARRAY),
        Tag::NumpyDtype => Some(TAG_NUMPY_DTYPE),
        Tag::Object => Some(TAG_OBJECT),
        Tag::Bool => Some(TAG_BOOL),
        Tag::Range => Some(TAG_RANGE),
        Tag::None => Some(TAG_NONE),
        Tag::Int => Some(TAG_INT),
        Tag::Float => Some(TAG_FLOAT),
        Tag::Complex => Some(TAG_COMPLEX),
        // Numeric but of unknown kind, so there is no single tag to hand out.
        // All three answered TAG_FLOAT while that was the only number tag.
        Tag::Number => None,
        // What routes `e.args` to the exception tables rather than to an
        // attribute slot, and what makes a `CALL` on a class build an exception
        // rather than an object -- both decisions the emitter takes off exactly
        // these two tags.
        Tag::Exception => Some(TAG_EXCEPTION),
        Tag::ExcClass => Some(TAG_EXC_CLASS),
        // What a `CallValue`'s runtime dispatch reads to tell a class value
        // from anything else -- the same tag the emitter checks first.
        Tag::Class | Tag::BuiltinType => Some(TAG_CLASS),
        // What a `CallValue`'s runtime dispatch switches on to run a function
        // held as a value, the same shape a class value uses.
        Tag::Function => Some(TAG_FUNCTION),
        Tag::Closure => Some(TAG_CLOSURE),
        // What `emit_get_iter` reads to drive a generator rather than count.
        Tag::Generator => Some(TAG_GENERATOR),
        // What routes `p.name` to the path emitters rather than to an attribute
        // slot, and what lets `with` see the file it requires.
        Tag::Path => Some(TAG_PATH),
        Tag::File => Some(TAG_FILE),
        // The payload is a handle in runtime/files.c rather than the contents,
        // so this is what keeps `.write()` off the read-file arm.
        Tag::WFile => Some(TAG_WFILE),
        // What routes `.writerow()` to the csv emitters rather than to a user
        // method, the same way the argparser tag routes `add_argument`.
        Tag::CsvWriter => Some(TAG_CSVWRITER),
        Tag::Pattern => Some(TAG_PATTERN),
        Tag::Match => Some(TAG_MATCH),
        Tag::Argparser => Some(TAG_ARGPARSER),
        Tag::Widget => Some(TAG_WIDGET),
        Tag::Var => Some(TAG_VAR),
        Tag::Enum => Some(TAG_ENUM),
        Tag::Image => Some(TAG_IMAGE),
        // Either an inline int or a heap BigInt: the tag is read at runtime.
        Tag::Integer | Tag::Top | Tag::Bottom => None,
    }
}

/// Resolve a name the IR carries, honouring the qualified-name convention.
///
/// A name containing `:` came from a module reference and already names its
/// module (`shapes.base:Rect`); anything else is bare and resolves against the
/// unit reading it. Without the split, `resolve_symbol` would qualify an
/// already-qualified name and produce `__main__:shapes.base:Rect`, which matches
/// nothing and would fall back for every cross-module reference.
/// The composite marker bit in a Flag member's low half (DESIGN.md#enums Stage 4).
///
/// A declared member's index sits below it; a folded combination (`P.R |
/// `P.W`) carries the *value bitmask* of its set members above it. That keeps
/// `is` a bare payload compare -- two identical combinations pack identically
/// -- without allocating rows for combinations the source never named. Fifteen
/// bits cap a class at fifteen flags worth of foldable combinations; beyond
/// that the bitwise arms decline and the generic path answers.
const ENUM_FLAG_COMPOSITE: u64 = 0x8000;

/// The value bits of a compile-time `Flag`/`IntFlag` constant, with its class.
///
/// A declared member contributes its own value (validated as a power of two
/// that fits the mask); a composite carries its mask directly. `None` for
/// every non-flag shape, which is what lets each caller fall through.
fn enum_flag_const(
    state: &CompilerState<'_>,
    value: RuntimeValue<'_>,
) -> Option<(String, u64)> {
    if value.tag().get_zero_extended_constant() != Some(TAG_ENUM) {
        return None;
    }
    let (payload, _) = value.payload().get_constant()?;
    let packed = payload as u64;
    let class_index = packed >> 16;
    let low = packed & 0xFFFF;
    let (qual, info) = state
        .classes
        .iter()
        .find(|(_, info)| info.index == class_index)?;
    match info.enum_kind.as_ref()? {
        crate::compiler::EnumKind::Flag | crate::compiler::EnumKind::IntFlag => {}
        _ => return None,
    }
    if low & ENUM_FLAG_COMPOSITE != 0 {
        return Some((qual.clone(), low & (ENUM_FLAG_COMPOSITE - 1)));
    }
    let member = info.enum_members.get(low as usize)?;
    let member_value = match &member.value {
        JsonValue::Number(number) => number.as_u64()?,
        _ => return None,
    };
    if member_value == 0 || member_value >= ENUM_FLAG_COMPOSITE || !member_value.is_power_of_two()
    {
        return None;
    }
    Some((qual.clone(), member_value))
}

/// The full claimed bitset of a flag class: the union of every canonical
/// member's value. This is what `~` inverts within -- CPython masks the
/// complement to the bits the class claims, so `~P.R` names the *other*
/// members rather than an infinite field of ones.
fn enum_flag_claimed_bits(state: &CompilerState<'_>, qual: &str) -> u64 {
    state
        .classes
        .get(qual)
        .map(|info| {
            info.enum_members
                .iter()
                .filter_map(|m| match &m.value {
                    JsonValue::Number(n) => n.as_u64(),
                    _ => None,
                })
                .fold(0u64, |acc, v| acc | v)
        })
        .unwrap_or(0)
}

/// Fold `lhs op rhs` between two compile-time flag constants of one class.
///
/// The result is a composite pseudo-member: `(class << 16) | COMPOSITE |
/// mask`, whose value *is* the mask. `None` when either side is not a flag
/// constant or the classes differ -- the generic paths answer those.
fn emit_enum_flag_bitop<'ctx>(
    state: &CompilerState<'ctx>,
    op: ir::types::BinOp,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let (Some((lq, lbits)), Some((rq, rbits))) = (
        enum_flag_const(state, lhs),
        enum_flag_const(state, rhs),
    ) else {
        return Ok(None);
    };
    if lq != rq {
        return Ok(None);
    }
    let mask = match op {
        ir::types::BinOp::BitOr => lbits | rbits,
        ir::types::BinOp::BitAnd => lbits & rbits,
        ir::types::BinOp::BitXor => lbits ^ rbits,
        _ => return Ok(None),
    };
    let class_index = state
        .classes
        .get(&lq)
        .ok_or_else(|| format!("enum class '{lq}' vanished"))?
        .index;
    let packed = (class_index << 16) | ENUM_FLAG_COMPOSITE | mask;
    Ok(Some(RuntimeValue::new(
        state.f64_type.const_float(packed as f64),
        tag_const(state, TAG_ENUM),
    )))
}

fn resolve_ir_name(state: &CompilerState<'_>, module: &str, name: &str) -> String {
    match name.contains(':') {
        true => state.resolve_symbol_key(name),
        false => state.resolve_symbol(module, name),
    }
}

/// The member value behind a compile-time enum constant of an `IntEnum` /
/// `StrEnum` (or Flag family), with its kind.
///
/// `DESIGN.md#enums` Stage 3: an `IntEnum`/`StrEnum` member *is* its value wherever a
/// value is consumed -- arithmetic, concatenation, comparison against a bare
/// number or string -- while a plain `Enum` member equals nothing but itself,
/// so a plain member never unwraps and `Color.RED == 1` stays `False`. This
/// recovers the value from the folded payload, which is why it only answers
/// for constants; a member read out of a list has no class to consult here
/// and stays tagged, which the runtime registry handles.
///
/// `None` means "not unwrappable": plain kind, or a non-constant payload.
fn enum_const_member<'ctx>(
    state: &CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Option<(crate::compiler::EnumKind, RuntimeValue<'ctx>)> {
    if value.tag().get_zero_extended_constant() != Some(TAG_ENUM) {
        return None;
    }
    let (payload, _) = value.payload().get_constant()?;
    let packed = payload as u64;
    let class_index = packed >> 16;
    let member_index = (packed & 0xFFFF) as usize;
    let (_, info) = state
        .classes
        .iter()
        .find(|(_, info)| info.index == class_index)?;
    let kind = info.enum_kind.as_ref()?.clone();
    // Only the value-carrying kinds unwrap: a plain `Enum` member equals
    // nothing but itself, and a `Flag` member answers bitwise operators
    // rather than arithmetic (`enum_flag_const` handles those).
    if !matches!(
        kind,
        crate::compiler::EnumKind::Int | crate::compiler::EnumKind::Str
    ) {
        return None;
    }
    let member = info.enum_members.get(member_index)?;
    let unwrapped = match &member.value {
        JsonValue::Number(number) => {
            let tag = if number.is_f64() { TAG_FLOAT } else { TAG_INT };
            RuntimeValue::new(
                state.f64_type.const_float(number.as_f64()?),
                tag_const(state, tag),
            )
        }
        JsonValue::Bool(flag) => RuntimeValue::new(
            state.f64_type.const_float(i64::from(*flag) as f64),
            tag_const(state, TAG_BOOL),
        ),
        JsonValue::Null => RuntimeValue::new(
            state.f64_type.const_float(0.0),
            tag_const(state, TAG_NONE),
        ),
        JsonValue::String(text) => {
            let id = *state.string_ids.get(text)?;
            RuntimeValue::new(
                state.f64_type.const_float(id as f64),
                tag_const(state, TAG_STRING),
            )
        }
        _ => return None,
    };
    Some((kind, unwrapped))
}

/// The absolute module an `IMPORT_NAME` names.
///
/// `collect_import_names` resolved it once, against the importing module, and
/// everything else reads that map -- which is what stops the alias pass and the
/// lowering from disagreeing about which module `from .api import X` means. The
/// written name is the fallback for an import the map does not carry, exactly as
/// in the emitter.
fn import_source(state: &CompilerState<'_>, unit_name: &str, module: &str, offset: usize) -> String {
    state
        .import_names
        .get(&(unit_name.to_owned(), offset))
        .cloned()
        .unwrap_or_else(|| module.to_owned())
}

/// Whether `emit_to_string` has an answer for a value the lattice settled.
///
/// Its known-tag arms, read the other way round. `None` from `known_tag_of` is a
/// tag it does not carry, which routes to the runtime dispatch -- and that
/// handles every tag, so it is safe rather than merely unproven.
/// Whether this builtin reads its argument by walking it, which is what decides
/// whether a set has to be materialised into a list before the call.
///
/// `len` is deliberately not here: a set's length is a field, so converting for
/// it would allocate a list to throw away.
fn walks_a_sequence(builtin: &ir::Builtin) -> bool {
    matches!(
        builtin,
        ir::Builtin::Sorted
            | ir::Builtin::Any
            | ir::Builtin::All
            | ir::Builtin::Enumerate
            | ir::Builtin::Zip
            | ir::Builtin::Sum
            | ir::Builtin::Min
            | ir::Builtin::Max
            | ir::Builtin::List
            | ir::Builtin::Reversed
            | ir::Builtin::Map
            | ir::Builtin::Set
            | ir::Builtin::Frozenset
    )
}

fn can_stringify(_state: &CompilerState<'_>, tag: ir::tags::Tag) -> bool {
    // A class value renders as `<class '...'>` (`pyib_class_display_name`).
    if matches!(tag, ir::tags::Tag::BuiltinType | ir::tags::Tag::Class) {
        return true;
    }
    match known_tag_of(tag) {
        // An instance stringifies when some class defines `__str__` or
        // `__repr__`; the dispatch function is emitted only then.
        // An instance renders through `__str__`/`__repr__`, or as
        // `<module.Class object at 0x...>` when its class defines neither.
        Some(TAG_STRING) | Some(TAG_PATH) | Some(TAG_BOOL) | Some(TAG_FLOAT) | Some(TAG_INT)
        | Some(TAG_BIGINT) | Some(TAG_NONE) | Some(TAG_EXCEPTION) | Some(TAG_ENUM) | Some(TAG_LIST)
        | Some(TAG_TUPLE) | Some(TAG_DICT) | Some(TAG_SET) | Some(TAG_RANGE) | Some(TAG_OBJECT)
        | Some(TAG_BYTES) | Some(TAG_ARRAY) | Some(TAG_COMPLEX) => true,
        Some(_) => false,
        None => true,
    }
}

fn format_spec_text<'a>(func: &'a ir::Func, id: ir::ValueId) -> Option<&'a str> {
    func.blocks.iter().flat_map(|block| block.insts.iter()).find_map(|inst| {
        match inst {
            ir::Inst::Const { dst, value: ir::Const::Str(text) } if *dst == id => Some(text.as_str()),
            // CPython 3.12 encodes the empty spec in f"{value:}" as
            // BUILD_STRING 0, not LOAD_CONST "". It is still a constant spec.
            ir::Inst::BuildString { dst, parts } if *dst == id && parts.is_empty() => Some(""),
            _ => None,
        }
    })
}

/// A value carrying whatever the lattice proved about it.
fn tagged_by<'ctx>(
    runtime: RuntimeValue<'ctx>,
    tags: &ir::tags::TagInfo,
    id: ir::ValueId,
) -> StackValueInfo<'ctx> {
    StackValueInfo {
        runtime,
        known_string_id: None,
        known_tag: known_tag_of(tags.tag(id)),
        known_global_name: None,
        // An argparser's payload is a compile-time id, and the methods are
        // emitted from the registry it indexes -- so it has to survive the trip
        // through an SSA value the same way it survives the emitter's stack,
        // which is by reading it back off the constant.
        known_argparser_id: match known_tag_of(tags.tag(id)) {
            Some(TAG_ARGPARSER) => runtime.payload().get_constant().map(|(raw, _)| raw as usize),
            _ => None,
        },
    }
}

/// Call the native-integer variant of `qualname`, when one exists and this site
/// can prove every argument is an integer or a list handle.
///
/// `None` means "no variant applies here", and the caller falls through to the
/// ordinary tagged call. The conversions are the price of the boundary: the
/// caller holds doubles, the variant wants `i64`s, and one `fptosi` per
/// argument plus one `sitofp` on the result buys native arithmetic for the
/// whole callee -- including, for a recursive function, every call beneath it.
#[allow(clippy::too_many_arguments)]
fn emit_int_variant_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    qualname: &str,
    args: &[ir::ValueId],
    kwnames: &[String],
    values: &HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    tags: &ir::tags::TagInfo,
    unit: &str,
) -> Result<Option<RuntimeValue<'ctx>>, String> {
    let Some(variant) = state.int_functions.get(qualname) else {
        return Ok(None);
    };
    if !kwnames.is_empty() || args.len() != variant.params {
        return Ok(None);
    }
    // A list argument travels as its id, which is an integer under 2^53 -- the
    // same `fptosi` an int takes below recovers it exactly, so the variant needs
    // no second parameter kind. `plan` has already established this callee
    // treats that parameter as a list and nothing else.
    if !args.iter().all(|arg| {
        matches!(tags.tag(*arg), ir::tags::Tag::Int | ir::tags::Tag::List)
    }) {
        return Ok(None);
    }
    let function = variant.function;
    let i64_type = state.context.i64_type();
    let mut arguments: Vec<inkwell::values::BasicMetadataValueEnum> = Vec::new();
    for arg in args {
        let value = lookup(values, *arg, unit)?;
        arguments.push(
            state
                .builder
                .build_float_to_signed_int(value.payload(), i64_type, "int_arg")
                .map_err(builder_error)?
                .into(),
        );
    }
    let raw = state
        .builder
        .build_call(function, &arguments, "int_call")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{qualname}'s i64 variant returned void"))?
        .into_int_value();
    // A bool-returning variant answers `i1`; widen it to the 0/1 i64 the
    // tagged path's bools are, and tag the result `bool`.
    let raw = if variant.returns_bool {
        state
            .builder
            .build_int_z_extend(raw, i64_type, "int_result")
            .map_err(builder_error)?
    } else {
        raw
    };
    let payload = state
        .builder
        .build_signed_int_to_float(raw, state.f64_type, "int_result")
        .map_err(builder_error)?;
    // Nothing in the subset raises -- no handlers, no allocation, no calls out
    // of it -- so there is no propagation check to emit here.

    let tag = variant.return_tag;
    Ok(Some(RuntimeValue::new(payload, tag_const(state, tag))))
}

/// Fill in the constant string id `tagged_by` cannot know about.
///
/// `tagged_by` reads the *lattice*, which says a value is a string without
/// saying which one; `push_value` reads the *payload*, which names the constant
/// but only when the tag operand is itself constant. An operand that has to be
/// recognised as a particular string literal -- a `%` format template is the
/// one -- needs both.
fn with_const_string<'ctx>(
    state: &CompilerState<'ctx>,
    mut info: StackValueInfo<'ctx>,
) -> StackValueInfo<'ctx> {
    if info.known_string_id.is_none() && is_const_string_tag(state, info.runtime.tag()) {
        info.known_string_id = const_string_id(state, info.runtime.payload());
    }
    info
}

fn tagged(runtime: RuntimeValue<'_>) -> StackValueInfo<'_> {
    StackValueInfo {
        runtime,
        known_string_id: None,
        known_tag: None,
        known_argparser_id: None,
            known_global_name: None,
    }
}

/// Whether `value` is where an argparser was built, and built early enough.
///
/// Two questions, and the second one is only a question because blocks are
/// emitted in index order: the registry entry a use reads is written when the
/// construction is emitted, so a construction in a *later* block would not be
/// there yet. Nothing in the corpus builds a parser after using it -- it would
/// have to be a loop that used one before creating it -- but the difference
/// between refusing and not asking is a hard failure during emission, which this
/// path cannot take.
fn builds_argparser(func: &ir::Func, value: ir::ValueId, used_in: usize) -> bool {
    func.blocks
        .iter()
        .enumerate()
        .take(used_in + 1)
        .any(|(_, block)| {
            block.insts.iter().any(|inst| {
                matches!(
                    inst,
                    ir::Inst::CallStdlib { dst, member, .. }
                        if *dst == value && member == "argparse.ArgumentParser"
                )
            })
        })
}

/// The registry index `ArgumentParser()` handed back, off the payload it is
/// still a constant in.
fn argparser_id(value: RuntimeValue<'_>) -> Option<usize> {
    if value.tag().get_zero_extended_constant() != Some(TAG_ARGPARSER) {
        return None;
    }
    let (raw, _) = value.payload().get_constant()?;
    (raw >= 0.0 && raw.fract() == 0.0).then_some(raw as usize)
}

/// Everything this codegen would refuse, checked before a single block is
/// appended.
///
/// Emission cannot be abandoned halfway: the blocks are already on the LLVM
/// function, and falling back would leave the emitter's own entry block behind
/// a half-built IR one. So every refusal is decided here, and `emit_func_from_ir`
/// only fails on what would be an outright bug.
fn can_emit(
    state: &CompilerState<'_>,
    func: &ir::Func,
    module: &str,
    tags: &ir::tags::TagInfo,
    origins: &ir::origin::Origins,
    range_dsts: &HashSet<ir::ValueId>,
) -> Result<(), String> {
    // A generator body reaches its frame through the id it was called with, and
    // the layout it reads has to be the one the *call site* built -- which is
    // `state.generators`, filled from the bytecode before any of this. A unit the
    // IR calls a generator and that table does not is the two disagreeing, and
    // the body would read a frame nobody allocated.
    if func.is_generator && !state.generators.contains_key(&func.name) {
        return Err("a generator body with no frame layout".to_owned());
    }
    for (index, block) in func.blocks.iter().enumerate() {
        // A raise reaches its handler through `pyib_exc_type`, and that flag is
        // only tested in a program that uses exception constructs somewhere --
        // `uses_exceptions` is what gates every check the emitter emits. A
        // handler in a program without it would never be entered.
        if block.handler.is_some() && !state.uses_exceptions {
            return Err("a handler in a program with no exception constructs".to_owned());
        }
        for inst in &block.insts {
            match inst {
                // The emitter supports exactly two star-unpacked calls, and
                // `can_emit` has to agree with it rather than discover the
                // difference during emission.
                ir::Inst::CallStar { callee, .. } => match callee {
                    ir::StarCallee::Stdlib(member) if member == "os.path.join" => {}
                    ir::StarCallee::Stdlib(member) => {
                        return Err(format!("'{member}(*xs)' is not supported"));
                    }
                    ir::StarCallee::Static(name) => {
                        let qualname = resolve_ir_name(state, module, name);
                        if !state.function_params.contains_key(&qualname) {
                            return Err(format!("'{name}(*xs)' has no known signature"));
                        }
                    }
                },
                // pyib models no `__enter__`/`__exit__`, so its only context
                // manager is a file -- what `BEFORE_WITH` checks in the emitter.
                // The lowerer runs before the lattice, so the check lands here,
                // on the tag `Path.open()` carries.
                ir::Inst::ContextExit { manager, .. } => {
                    // Both file tags: a read file's `__exit__` has nothing to
                    // release, a write file's closes the handle, and `with` is
                    // the one place the two are treated alike.
                    let instance = matches!(tags.tag(*manager),
                        ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                        && !state.member_implementations("__exit__", false).is_empty();
                    if !instance && !matches!(
                        tags.tag(*manager),
                        ir::tags::Tag::File | ir::tags::Tag::WFile
                    ) {
                        return Err(format!(
                            "`with` on a {:?}, which has no __exit__",
                            tags.tag(*manager)
                        ));
                    }
                }
                // The class code is assigned over the whole compile, and a name
                // that reaches none is a compile error rather than a fallback --
                // so it is decided here, before a block is appended.
                ir::Inst::ExcClass { name, .. } => {
                    if exception_class_code(state, module, name).is_none() {
                        return Err(format!("'{name}' is not an exception class here"));
                    }
                }
                // A range carries start, end and step in a row of the range table, and its
// payload is that row's id -- so `GetIter` reads them back out wherever the
// value arrived from, and a loop over `nums = range(2, 10, 3)` counts the
// real numbers even when the range crossed an edge to get there. The
// refusal below is the gate that used to stand in for the missing bounds:
// a range that crossed an edge carried only its stop, and iterating it
// silently started at zero with a step of one, so `range(2, 10, 3)` would
// iterate the wrong numbers rather than fail. The table is what replaced
// the need for that gate, and the refusal is kept for the one shape that
// still has no row to read -- a value tagged a range that no `MakeRange`
// minted. It cannot be reached, because `MakeRange` is the sole producer
// of `Range` tags and it mints a row for every value it tags; if a future
// path ever produces one without, refusing is still cheaper than iterating
// a half-represented range.
ir::Inst::GetIter { iterable, .. } => {
    if tags.tag(*iterable) == ir::tags::Tag::Range
        && !has_range_row(range_dsts, func, origins, *iterable)
    {
        return Err("a range whose bounds were built elsewhere".to_owned());
    }
}
                ir::Inst::CallMethod { name, args, kwnames, .. }
                    if is_attribute_store_call(name, args.len(), kwnames.len()) => {}
                ir::Inst::CallMethod { obj, name, args, kwnames, .. }
                    if is_context_call(name, args.len(), kwnames.len()) && tags.tag(*obj) != ir::tags::Tag::Object => {
                    if !matches!(tags.tag(*obj), ir::tags::Tag::File | ir::tags::Tag::WFile
                        | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                    {
                        return Err(format!("`with` on a {:?}, which has no {name}", tags.tag(*obj)));
                    }
                }
                ir::Inst::CallMethod { obj, name, args, kwnames, .. } => {
                    if matches!(tags.tag(*obj), ir::tags::Tag::Tuple | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                        && ((matches!(name.as_str(), "count" | "index") && has_namedtuple_field(state, name))
                            || name == "__init__" && state.classes.values().any(|info| info.native_tuple_fields.is_some())) {
                        return Err("NamedTuple field calls, shadowed tuple methods, and explicit initialization are not supported".to_owned());
                    }
                    if name.starts_with("$pyib$set$") || name.starts_with("$pyib$del$") {
                        let count = usize::from(name.starts_with("$pyib$set$"));
                        if args.len() != count || !kwnames.is_empty() ||
                            !(tags.tag(*obj).could_be_object() || tags.tag(*obj) == ir::tags::Tag::Tuple) {
                            return Err("invalid property assignment receiver or arguments".to_owned());
                        }
                        continue;
                    }
                    // `format` substitutes into a template that has to be a
                    // compile-time constant, and validates the whole template
                    // -- the placeholder count, the refusal of positional
                    // `{0}` and named `{name}` -- with the same checker the
                    // emitter uses. Both are `emit_string_format`'s errors,
                    // which on this path would be fatal rather than a
                    // fallback.
                    if matches!(method_kind(state, tags.tag(*obj), name), Some(BuiltinMethod::Format))
                    {
                        let template = block.insts.iter().find_map(|earlier| {
                            match earlier {
                                ir::Inst::Const { dst, value: ir::Const::Str(text) }
                                    if dst == obj =>
                                {
                                    Some(text.as_str())
                                }
                                _ => None,
                            }
                        });
                        let Some(template_text) = template else {
                            return Err("format on a template that is not a constant".to_owned());
                        };
                        check_format_template(template_text, args.len())?;
                    }
                    // A settled tag wins over the user-method rules, which is
                    // the order `emit_load_attr` uses -- and it has to be: a
                    // known string receiver settles `count` and `index`, which
                    // would otherwise fall through and index the *list* tables
                    // with a string id.
                    // An argparser's methods are emitted from a compile-time
                    // registry indexed by the parser's *id*, not from its tag,
                    // and the id is minted where the parser is built. So the
                    // question is not what the receiver's payload holds -- by
                    // the time `parser = ArgumentParser()` has been through a
                    // global it is a memory read -- but which definition the
                    // receiver names, which is what `origins` answers.
                    if tags.tag(*obj) == ir::tags::Tag::Argparser
                        && !origins
                            .of(*obj)
                            .is_some_and(|origin| builds_argparser(func, origin, index))
                    {
                        return Err(format!("'{name}' on an argparser built somewhere unsettled"));
                    }
                    if untyped_array_method(state, tags.tag(*obj), name) {
                        continue;
                    }
                    if let Some(kind) = method_kind(state, tags.tag(*obj), name) {
                        // Only a user method reaches `bind_call_arguments`; a
                        // builtin method's emitter takes its arguments
                        // positionally and would drop the names silently. The
                        // one exception is a path method, whose helper reads the
                        // names itself -- `mkdir(parents=True, exist_ok=True)`
                        // *only* takes them that way.
                        if !kwnames.is_empty()
                            && !(matches!(kind, BuiltinMethod::Str)
                                && string_keywords_supported(name, args.len(), kwnames))
                            // `move_to_end(key, last=False)`, `popitem(last=False)`:
                            // the one keyword is the next positional slot.
                            && !(matches!(kind, BuiltinMethod::Dict)
                                && matches!(name.as_str(), "move_to_end" | "popitem")
                                && kwnames.len() == 1
                                && kwnames[0] == "last")
                            && !matches!(
                                kind,
                                BuiltinMethod::Path
                                    | BuiltinMethod::Bytes
                                    | BuiltinMethod::Array
                                    | BuiltinMethod::Argparser
                                    | BuiltinMethod::Widget
                                    | BuiltinMethod::Var
                                    | BuiltinMethod::Image
                            )
                        {
                            return Err(format!("'{name}' is a builtin method with keywords"));
                        }
                        continue;
                    }
                    if dict_base_method(state, tags.tag(*obj), name)
                        || list_base_method(state, tags.tag(*obj), name)
                        || name == "__delitem__"
                        || (name == "fromkeys" && class_ref_name(func, *obj).as_deref() == Some("$builtins:dict")) {
                        continue;
                    }
                    if !state.uses_objects() || !state.is_method_name(name) {
                        return Err(format!("'{name}' is not a method of any class here"));
                    }
                    if state.runtime_method_names.contains(name) && matches!(tags.tag(*obj),
                        ir::tags::Tag::Class | ir::tags::Tag::Object | ir::tags::Tag::Tuple | ir::tags::Tag::Enum |
                        ir::tags::Tag::Top | ir::tags::Tag::Bottom) { continue; }

                    // A *class* is a legitimate receiver for the two members
                    // that do not take an instance: `C.s()` on a static method
                    // and `C.m()` on a classmethod are the ordinary spellings.
                    // Everything else on a class receiver is an unbound method
                    // call, which pyib does not model.
                    let binding = state
                        .member_binding(name)
                        .map_err(|msg| format!("{msg}"))?;
                    let class_receiver = tags.tag(*obj) == ir::tags::Tag::Class
                        && (matches!(binding, MemberBinding::Static | MemberBinding::Class)
                            || class_ref_name(func, *obj).is_some() && state.symbols.is_opaque_method(name));
                    if tags.tag(*obj) == ir::tags::Tag::Enum {
                        let is_enum_method = state.classes.iter().any(|(cls, info)| {
                            info.enum_kind.is_some()
                                && state.resolve_member(cls, name, false).is_some()
                        });
                        if is_enum_method {
                            continue;
                        }
                        return Err(format!(
                            "'{name}' on a receiver inferred as {:?}",
                            tags.tag(*obj)
                        ));
                    }
                    if !class_receiver && !tags.tag(*obj).could_be_object() && tags.tag(*obj) != ir::tags::Tag::Tuple {
                        return Err(format!(
                            "'{name}' on a receiver inferred as {:?}",
                            tags.tag(*obj)
                        ));
                    }
                }
                ir::Inst::Construct { class, .. } => {
                    let qualname = resolve_ir_name(state, module, class);
                    if !state.classes.contains_key(&qualname) {
                        return Err(format!("'{class}' is not a class this program defines"));
                    }
                    if let Some(info) = state.classes.get(&qualname) {
                        if info.enum_kind.is_some()
                            && (info.methods.contains_key("_missing_")
                                || info.unsupported.contains("_missing_"))
                        {
                            return Err(format!(
                                "enum '{}' defines '_missing_', which pyib cannot model (lookup would call it)"
                            , class));
                        }
                    }
                }
                ir::Inst::CallStatic { func: callee, .. } => {
                    let qualname = resolve_ir_name(state, module, callee);
                    // Arguments that cannot bind are emitted as the TypeError
                    // CPython raises when the call runs (`call_bind_error`).
                    if qualname == "enum:Enum"
                        || qualname.ends_with(":Enum")
                        || qualname.ends_with(".Enum")
                        || callee == "Enum"
                    {
                        return Err("functional enum creation is not supported (use class syntax)".to_owned());
                    }
                    if !state.functions.contains_key(&qualname) {
                        return Err(format!("call target '{callee}' is not a compiled unit"));
                    }
                    // A generator is *built* rather than called, and the lowerer
                    // says so with `MakeGenerator`. One reaching here means the
                    // two disagree about which units are generators.
                    if state.generators.contains_key(&qualname) {
                        return Err(format!("'{callee}' is a generator lowered as a call"));
                    }
                }
                // A class carried as a value resolves the same way `Construct`
                // does; a name that reaches no class here is a compile error the
                // emitter would also raise, so it has to refuse rather than emit.
                ir::Inst::ClassRef { name, .. } => {
                    if ir::builtin_types::BuiltinType::from_ref(name).is_some() {
                        continue;
                    }
                    let qualname = resolve_ir_name(state, module, name);
                    if !state.classes.contains_key(&qualname) {
                        return Err(format!("'{name}' is not a class this program defines"));
                    }
                }
                // The same three questions codegen asks, asked where refusing
                // is still an option: is this a method of a class, does that
                // class have a base, and does any base define the member.
                // `C.name(obj, ...)`: `C`'s own implementation, or the one it
                // inherits, has to be a compiled method.
                ir::Inst::CallSuper { name, class: Some(class), .. } => {
                    let qualname = resolve_ir_name(state, module, class);
                    match state.resolve_member(&qualname, name, false) {
                        Some(target) if state.functions.contains_key(&target) => {}
                        Some(target) => {
                            return Err(format!("'{class}.{name}' resolves to '{target}', which is not compiled"));
                        }
                        None => return Err(format!("'{class}.{name}(...)': '{class}' has no method '{name}'")),
                    }
                }
                ir::Inst::CallSuper { name, args, kwnames, .. }
                    if raw_super_setattr(state, func, name, args.len(), kwnames.len()) => {}
                ir::Inst::CallSuper { name, .. } => {
                    let Some(class) = func.name.rsplit_once('.').map(|(class, _)| class) else {
                        return Err(format!("super().{name}() outside a method"));
                    };
                    let Some(info) = state.classes.get(class) else {
                        return Err(format!("super() in '{class}', which is not a class here"));
                    };
                    if info.bases.is_empty() {
                        return Err(format!("super() in '{class}', which has no base class"));
                    }
                    if state.runtime_method_names.contains(name) { continue; }
                    // `dict.__init__` of a dict subclass fills its base dict.
                    if (info.dict_base || info.list_base) && name == "__init__" { continue; }
                    if builtin_base_super(info, name).is_some()
                        && !info.bases.iter().any(|base| state.resolve_member(base, name, false).is_some())
                    {
                        continue;
                    }
                    if !info
                        .bases
                        .iter()
                        .any(|base| state.resolve_member(base, name, false).is_some())
                    {
                        return Err(format!("super().{name}(): no base of '{class}' defines it"));
                    }
                }
                ir::Inst::CallValue { callee, kwnames, .. } => {
                    // A value callee dispatches at runtime, and every shape
                    // that dispatch has an arm for is allowed through here. A
                    // callee the lattice *settled* as something that is not
                    // callable at all -- a string, a list -- is a trap in the
                    // emitter, in a module body a compile error, so refusing
                    // here sends the unit back to that exact behaviour rather
                    // than inventing a third.
                    match tags.tag(*callee) {
                        ir::tags::Tag::NumpyDtype => {}
                        ir::tags::Tag::Class | ir::tags::Tag::BuiltinType => {}
                        ir::tags::Tag::ExcClass => {}
                        // A function held as a value, dispatched by a switch
                        // over the program's functions.
                        ir::tags::Tag::Function => {}
                        // A closure: the same switch, with the cells handed
                        // over beside it.
                        ir::tags::Tag::Closure => {}
                        // Unsettled, from either end of the lattice: `Top`
                        // because two paths disagreed about it, `Bottom`
                        // because nothing ever widened it -- which is what a
                        // value read out of a cell looks like, and so what
                        // every decorator looks like. Emission dispatches on
                        // the tag the value carries, so what this needs is that
                        // the program has something such a tag could name.
                        ir::tags::Tag::Top | ir::tags::Tag::Bottom
                            if !state.classes.is_empty()
                                || !state.function_indices.is_empty()
                                || kwnames.is_empty() => {}
                        // An instance whose class defines `__call__`. Settled
                        // as an object here, so there is nothing to dispatch on
                        // -- the call is `obj.__call__(...)` and goes straight
                        // to the method.
                        ir::tags::Tag::Object
                            if !state
                                .member_implementations("__call__", false)
                                .is_empty() => {}
                        other => {
                            return Err(format!("calling a value inferred as {other:?}"));
                        }
                    }
                    // Native functions, closures, instances and classes bind
                    // keyword names at their concrete dispatch arm.
                    if !kwnames.is_empty() && !matches!(tags.tag(*callee), ir::tags::Tag::Class
                        | ir::tags::Tag::Function | ir::tags::Tag::Closure | ir::tags::Tag::Object
                        | ir::tags::Tag::Top | ir::tags::Tag::Bottom) {
                        return Err("keywords on a value callee that is not a class".to_owned());
                    }
                }
                // A global only has storage if `collect_module_globals` gave it
                // any -- functions, classes and imported names are deliberately
                // excluded, because they resolve at their load site instead.
                // The emitter falls through to a local alloca for those; the IR
                // has no such fallback, so the unit goes back to the emitter.
                ir::Inst::LoadGlobal { name, .. } => {
                    let key = resolve_ir_name(state, module, name);
                    if key == "enum:Enum" || key.ends_with(":Enum") || key.ends_with(".Enum") {
                        return Err("functional enum creation is not supported (use class syntax)".to_owned());
                    }
                    if !state.module_globals.contains_key(&key) {
                        return Err(format!("'{name}' has no module-global storage"));
                    }
                }
                // A *store* with no storage is a `def` or a class binding its
                // own name, which codegen drops -- see the arm that does it. A
                // load of the same name would be a genuine gap, which is why
                // only the load arm above refuses.
                ir::Inst::StoreGlobal { .. } => {}
                // Attributes reach the *instance* path, which traps at runtime
                // on a receiver that is not an object. Nothing here can confirm
                // one -- `self` is a parameter, so it arrives as `Top` -- but the
                // lattice can rule one out, and a receiver known to be a string
                // or a list must not get that far.
                ir::Inst::GetAttr { obj, name, .. } | ir::Inst::SetAttr { obj, name, .. } => {
                    let receiver = tags.tag(*obj);
                    let is_read = matches!(inst, ir::Inst::GetAttr { .. });
                    if !is_read && receiver == ir::tags::Tag::Class && state.runtime_method_names.contains(name) { continue; }
                    if receiver == ir::tags::Tag::Tuple && is_read && state.is_method_name(name)
                        && !state.is_property_name(name) && !has_namedtuple_field(state, name) {
                        return Err("bound NamedTuple method values are not supported".to_owned());
                    }
                    if receiver == ir::tags::Tag::Tuple && state.classes.values().any(|info| info.native_tuple_fields.is_some()) {
                        continue;
                    }
                    if matches!(receiver, ir::tags::Tag::Top | ir::tags::Tag::Bottom) && has_namedtuple_field(state, name) {
                        continue;
                    }
                    if native_class_attribute(state, receiver, name) && is_read {
                        continue;
                    }
                    if name == "__class__" && is_read && matches!(receiver, ir::tags::Tag::Top | ir::tags::Tag::Bottom) {
                        return Err("ambiguous native __class__ attribute and user descriptor".to_owned());
                    }
                    if receiver == ir::tags::Tag::BuiltinType {
                        if is_read && builtin_type_attribute(name).is_some() {
                            continue;
                        }
                        return Err(format!("unsupported built-in type attribute '{name}'"));
                    }
                    if receiver == ir::tags::Tag::Class && is_read && name == "__name__" {
                        continue;
                    }
                    // A builtin's attributes live in that builtin's own tables
                    // -- an exception's in the exception tables, a path's in its
                    // string id -- nowhere near an attribute storage. Read through
                    // the emitter that owns them; never written, which is what
                    // the emitter refuses too.
                    if ir::builtins::attribute_of(receiver, name).is_some() {
                        if is_read {
                            continue;
                        }
                        return Err(format!("'{name}' on a {receiver:?} cannot be assigned"));
                    }
                    // A settled builtin receiver that has no such member at all.
                    if ir::builtins::type_of(receiver).is_some() {
                        return Err(format!("'{name}' on a {receiver:?}"));
                    }
                    // Unsettled, and some builtin in this program claims the
                    // name. This is where the lattice's whole-program join is
                    // weaker than the emitter's flow-sensitive tag -- at module
                    // level `except E as e` also stores `None` to `e` in its
                    // cleanup, so the join is `Top` where the emitter knows
                    // `Exception`.
                    //
                    // Guessing either way would be a wrong answer rather than a
                    // slow one, but there is a third option for a *read*: the
                    // emitter, in this same position, dispatches on the tag at
                    // runtime. Routing to that helper cannot make the two paths
                    // disagree, because it is the same helper -- so the refusal
                    // is only needed where the helper has no arm, which is
                    // everything but a Path.
                    //
                    // A *write* needs no such arm: `emit_store_attr` assumes an
                    // instance whenever the tag is unknown, so the emitter, on
                    // this same receiver, already writes the attribute storage.
                    // Refusing here only sends the unit back to that identical
                    // code. It inherits the assumption warts and all -- a Path
                    // reaching it writes the object tables with a string id --
                    // but that is the emitter's bug to fix in one place, not a
                    // reason for the two paths to differ.
                    if let Some(claimed) = ambiguous_builtin_member(state, name) {
                        if is_read && !dynamic_attr_covers(claimed) {
                            return Err(format!("'{name}' read on a receiver that may be a {claimed:?}"));
                        }
                    }
                    // Stage 0/1 of `DESIGN.md#enums` — a class-level constant (`class C: RED = 1`)
                    // or an enum member (`class Color(Enum): RED = 1`) is reachable
                    // on a `Class` receiver and, via fallback, on an instance.
                    // The `Class` tag is not `could_be_object`, so the check below
                    // would refuse it. Allow it here when the name is known to be
                    // a class const or an enum member somewhere; codegen will trap
                    // if the concrete class at runtime has no such member.
                    if matches!(
                        receiver,
                        ir::tags::Tag::Class | ir::tags::Tag::Top | ir::tags::Tag::Bottom
                    ) && (state.has_class_const(name)
                        || state.has_enum_member(name)
                        || (name == "__members__"
                            && state.has_enums())
                        || (matches!(name.as_str(), "name" | "value")
                            && state.has_enums()
                            && state.enum_attr_unambiguous(name))) {
                        // For a write, the emitter still refuses `C.ATTR = value`
                        // (a `STORE_ATTR` on a `Class`), because a folded constant
                        // has no storage to mutate. Keep the read path only.
                        if is_read {
                            continue;
                        }
                    }
                    if receiver == ir::tags::Tag::Enum {
                        if matches!(name.as_str(), "name" | "value") {
                            if is_read {
                                continue;
                            }
                            return Err(format!("'{name}' on a {receiver:?} cannot be assigned"));
                        }
                        let is_enum_property = state.classes.iter().any(|(cls, info)| {
                            info.enum_kind.is_some()
                                && state.resolve_member(cls, name, true).is_some()
                        });
                        if is_enum_property {
                            if is_read {
                                continue;
                            }
                            return Err(format!("'{name}' is a @property, which cannot be assigned"));
                        }
                        return Err(format!("'{name}' on a {receiver:?}"));
                    }
                    // An array attribute on a receiver the lattice could not
                    // type: emission tests the runtime tag (see
                    // `emit_untyped_array_attribute`).
                    if is_read && matches!(receiver, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                        && state.uses_arrays()
                        && ir::builtins::attribute_of(ir::tags::Tag::Array, name).is_some()
                        && ambiguous_builtin_member(state, name).is_none()
                    {
                        continue;
                    }
                    // A function attribute (`wrapper.calls`): emission tests
                    // the runtime tag and reads the function-attribute table.
                    if matches!(receiver, ir::tags::Tag::Function | ir::tags::Tag::Closure) {
                        continue;
                    }
                    if matches!(receiver, ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                        && (!is_read || state.runtime_method_names.contains(name.as_str()))
                    {
                        if !state.uses_objects() { continue; }
                    }
                    if is_read && untyped_slice_attribute(state, receiver, name) {
                        continue;
                    }
                    if !state.uses_objects() {
                        return Err(format!("'{name}' on a program with no classes"));
                    }
                    if !receiver.could_be_object() {
                        return Err(format!("'{name}' on a receiver inferred as {receiver:?}"));
                    }
                    // A `@property` read looks exactly like a data load and
                    // *runs a body*, so it is emitted as the call it is rather
                    // than sent to the attribute storage, where it would find no
                    // slot and trap. Only a *read*: the emitter refuses
                    // assigning to one, and so does this.
                    if state.is_property_name(name) && !is_read {
                        return Err(format!("'{name}' is a @property, which cannot be assigned"));
                    }
                    if let Some(class_name) = state.unsupported_member(name) {
                        return Err(format!("'{class_name}.{name}' is not a plain attribute"));
                    }
                }
                // The registry's own refusals -- an unavailable member, a wrong
                // arity, a table the program did not switch on -- asked here,
                // because reaching them at emission would be past the point of
                // no return where the emitter would still have fallen back.
                ir::Inst::ModuleMember { qualified, .. } => {
                    check_member(state, qualified, None, &[])?;
                }
                ir::Inst::CallStdlib { member, args, kwnames, .. } => {
                    check_member(state, member, Some(args.len()), kwnames)?;
                }
                // A module pyib cannot build binds nothing, and reading one of
                // its names traps where it is used -- that much the emitter
                // does too. A module it has never heard of is a compile error
                // there, and this has to *refuse* rather than reproduce it: a
                // failure here is fatal, while the same failure on the emitter's
                // path leaves a non-`__main__` module droppable.
                ir::Inst::Import { module, offset, .. } => {
                    let source = import_source(state, &func.name, module, *offset);
                    if !state.unavailable_modules.contains(&source)
                        && !state.known_modules.contains(&source)
                    {
                        return Err(format!("'{source}' is not a module pyib can build"));
                    }
                }
                // Check formatting before emission so unsupported conversions
                // and specs can still make an imported module unavailable.
                ir::Inst::FormatValue { val, spec, conversion, .. } => {
                    if *conversion > 2 {
                        return Err("f-string !a conversion is not supported".to_owned());
                    }
                    let spec_text = match spec {
                        Some(id) => Some(format_spec_text(func, *id).ok_or_else(|| {
                            "computed f-string format spec is not supported".to_owned()
                        })?),
                        None => None,
                    };
                    if let Some(text) = spec_text {
                        validate_fstring_spec(text)?;
                    } else if *conversion == 2 {
                        // repr() is defined for containers and runtime-tagged
                        // values, so no compile-time str() gate is needed.
                    } else if !can_stringify(state, tags.tag(*val)) {
                        return Err(format!("str() of a {:?}", tags.tag(*val)));
                    }
                }
                ir::Inst::BuildString { parts, .. } => {
                    for part in parts {
                        if !can_stringify(state, tags.tag(*part)) {
                            return Err(format!("an f-string part inferred as {:?}", tags.tag(*part)));
                        }
                    }
                }
                ir::Inst::CallBuiltin { builtin, args, .. } => {
                    // `print` is variadic; the rest take exactly one argument.
                    // Checked here rather than at emission because a wrong
                    // arity has to fall back, and by then the blocks are built.
                    // `exit` takes a status or nothing, and the emitter refuses
                    // more than one, so this refuses the same shape.
                    if matches!(builtin, ir::Builtin::Exit) && args.len() > 1 {
                        return Err(format!(
                            "exit takes at most one argument, got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Bytes) && args.len() > 1 {
                        return Err(format!(
                            "bytes() takes at most one argument here (no encoding form), got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Dict) && args.len() > 1 {
                        return Err(format!(
                            "dict takes at most one positional argument, got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Tuple) && args.len() > 1 {
                        return Err(format!("tuple takes at most one argument, got {}", args.len()));
                    }
                    // `input()` takes a prompt or nothing, like `exit` takes a
                    // status or nothing.
                    if matches!(builtin, ir::Builtin::Input) && args.len() > 1 {
                        return Err(format!(
                            "input takes at most one argument, got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Next) && !(1..=2).contains(&args.len()) {
                        return Err(format!(
                            "next expected 1 or 2 arguments, got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Next)
                        && !matches!(
                            tags.tag(args[0]),
                            ir::tags::Tag::Generator
                                | ir::tags::Tag::Top
                                | ir::tags::Tag::Bottom
                        )
                    {
                        return Err(format!("next() of a {:?}", tags.tag(args[0])));
                    }
                    if matches!(builtin, ir::Builtin::Round) && !(1..=2).contains(&args.len()) {
                        return Err(format!(
                            "round takes one or two arguments, got {}",
                            args.len()
                        ));
                    }
                    if matches!(
                        builtin,
                        ir::Builtin::Pow | ir::Builtin::DivMod | ir::Builtin::Zip | ir::Builtin::Map
                    ) && args.len() != 2
                    {
                        return Err(format!(
                            "{} takes two arguments, got {}",
                            builtin.name(),
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::IsInstance) && args.len() != 2 {
                        return Err(format!(
                            "isinstance takes two arguments, got {}",
                            args.len()
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Complex) && args.len() != 2 {
                        return Err(format!(
                            "complex() takes two arguments, got {}",
                            args.len()
                        ));
                    }
                    // `min`/`max` take a sequence or two values, and the two
                    // forms emit differently (`emit_pair_min_max` vs
                    // `emit_list_min_max`), so the arity is checked and then
                    // branched on at emission.
                    if matches!(builtin, ir::Builtin::Min | ir::Builtin::Max)
                        && !(1..=2).contains(&args.len())
                    {
                        return Err(format!(
                            "{} takes one or two arguments, got {}",
                            builtin.name(),
                            args.len()
                        ));
                    }
                    if !matches!(
                        builtin,
                        ir::Builtin::Print
                            | ir::Builtin::Exit
                            | ir::Builtin::Open
                            | ir::Builtin::Dict
                            | ir::Builtin::Input
                            // `set()` is empty, `set(xs)` is from a sequence;
                            // frozenset has both forms too.
                            | ir::Builtin::Set
                            | ir::Builtin::Frozenset
                            | ir::Builtin::Bytes
                            | ir::Builtin::Round
                            | ir::Builtin::Pow
                            | ir::Builtin::DivMod
                            | ir::Builtin::Zip
                            | ir::Builtin::IsInstance
                            | ir::Builtin::Min
                            | ir::Builtin::Max
                            | ir::Builtin::Map
                            | ir::Builtin::Next
                            | ir::Builtin::GetAttr
                            | ir::Builtin::SetAttr
                            | ir::Builtin::HasAttr
                            | ir::Builtin::IsSubclass
                            | ir::Builtin::Tuple
                            | ir::Builtin::Slice
                            // `complex(re, im)`: the two-argument form only.
                            | ir::Builtin::Complex
                    ) && args.len() != 1
                    {
                        return Err(format!(
                            "{} takes one argument, got {}",
                            builtin.name(),
                            args.len()
                        ));
                    }
                    if matches!(
                        builtin,
                        ir::Builtin::Set | ir::Builtin::Frozenset
                    ) && args.len() > 1
                    {
                        return Err(format!(
                            "{} takes at most one argument, got {}",
                            builtin.name(),
                            args.len()
                        ));
                    }
                    // `open` takes a path and an optional literal mode.
                    if matches!(builtin, ir::Builtin::Open) && !(1..=2).contains(&args.len()) {
                        return Err(format!(
                            "open takes a path and an optional mode, got {}",
                            args.len()
                        ));
                    }
                    // Keep str()'s supported tags in sync with runtime dispatch.
                    if matches!(builtin, ir::Builtin::Str) && !can_stringify(state, tags.tag(args[0]))
                    {
                        return Err(format!("str() of a {:?}", tags.tag(args[0])));
                    }
                    // The sequence builtins walk the list tables, so they need
                    // a list or a tuple. `sorted` and `enumerate` are the ones
                    // CPython would accept a string for, which is why the
                    // message names the tag -- and a string *is* accepted now:
                    // it converts at emission the way a set or a range does,
                    // so it belongs in this set.
                    // A set is accepted wherever a sequence is, and reaches
                    // the same emitters: `walks_a_sequence` below materialises
                    // its members into a list first, so nothing downstream has
                    // to know a set can arrive. A generator is drained the
                    // same way -- `any(x > 3 for x in xs)` is one of the
                    // shapes genexps exist for. A range materialises too: its
                    // payload indexes the range table, and before it converted
                    // it went to the list emitters as a row id there --
                    // trapping when no list existed yet, reading a stranger's
                    // row once one did.
                    //
                    // An *unsettled* tag -- `xs` arrived through a parameter
                    // or an unpacking, so the lattice has no answer -- is
                    // accepted too: `walks_a_sequence` dispatches on the
                    // value's runtime tag and materialises whatever it turns
                    // out to be. The trap for a genuinely non-iterable moves
                    // to run time with the dispatch.
                    let sequence = |tag: ir::tags::Tag| {
                        matches!(
                            tag,
                            ir::tags::Tag::List
                                | ir::tags::Tag::Tuple
                                | ir::tags::Tag::Dict
                                | ir::tags::Tag::Set
                                | ir::tags::Tag::Generator
                                | ir::tags::Tag::Range
                                | ir::tags::Tag::Str
                                // Through the protocol (`pyib_value_iter_list`):
                                // bytes and arrays iterate, and the rest raise
                                // CPython's TypeError at run time.
                                | ir::tags::Tag::Bytes
                                | ir::tags::Tag::Array
                                | ir::tags::Tag::Int
                                | ir::tags::Tag::Float
                                | ir::tags::Tag::Bool
                                | ir::tags::Tag::None
                                | ir::tags::Tag::Object
                        ) || known_tag_of(tag).is_none()
                    };
                    // An enum class is a sequence for everything that walks it
                    // (DESIGN.md#enums Stage 2): `GetIter` materialises its members.
                    let is_enum_arg = |arg: ir::ValueId| {
                        enum_receiver_class(state, func, arg).is_some()
                    };
                    if matches!(
                        builtin,
                        ir::Builtin::Sorted
                            | ir::Builtin::Any
                            | ir::Builtin::All
                            | ir::Builtin::Enumerate
                    ) && !sequence(tags.tag(args[0]))
                        && !is_enum_arg(args[0])
                    {
                        return Err(format!(
                            "{}() of a {:?}",
                            builtin.name(),
                            tags.tag(args[0])
                        ));
                    }
                    if matches!(builtin, ir::Builtin::Zip)
                        && (!sequence(tags.tag(args[0])) || !sequence(tags.tag(args[1])))
                    {
                        return Err(format!(
                            "zip() of a {:?} and a {:?}",
                            tags.tag(args[0]),
                            tags.tag(args[1])
                        ));
                    }
                    // The numeric builtins need numbers, and `round`'s ndigits
                    // refuses a float the way CPython does -- checked first so
                    // its message is about the right argument.
                    if matches!(builtin, ir::Builtin::Round)
                        && args.len() == 2
                        && !matches!(tags.tag(args[1]), ir::tags::Tag::Int | ir::tags::Tag::Bool)
                    {
                        return Err(format!(
                            "round() ndigits must be an int, got a {:?}",
                            tags.tag(args[1])
                        ));
                    }
                    let number = |tag: ir::tags::Tag| {
                        matches!(
                            tag,
                            ir::tags::Tag::Int | ir::tags::Tag::Float | ir::tags::Tag::Number | ir::tags::Tag::Bool
                        )
                    };
                    // An untyped `round()` operand is checked at run time
                    // (`pyib_value_round_operand`).
                    let number = |tag: ir::tags::Tag| number(tag)
                        || (matches!(builtin, ir::Builtin::Round) && known_tag_of(tag).is_none());
                    if matches!(builtin, ir::Builtin::Round | ir::Builtin::Pow)
                        && (!number(tags.tag(args[0]))
                            || (args.len() == 2 && !number(tags.tag(args[1]))))
                    {
                        let bad = if !number(tags.tag(args[0])) {
                            tags.tag(args[0])
                        } else {
                            tags.tag(args[1])
                        };
                        return Err(format!(
                            "{}() of a {:?}",
                            builtin.name(),
                            bad
                        ));
                    }
                    if matches!(builtin, ir::Builtin::DivMod) {
                        for arg in args {
                            if !matches!(tags.tag(*arg), ir::tags::Tag::Int | ir::tags::Tag::Bool
                                | ir::tags::Tag::BigInt | ir::tags::Tag::Integer | ir::tags::Tag::Float | ir::tags::Tag::Number
                                | ir::tags::Tag::Top | ir::tags::Tag::Bottom) {
                                return Err(format!("divmod() of a {:?}", tags.tag(*arg)));
                            }
                        }
                    }
                    if matches!(builtin, ir::Builtin::Hex)
                        && !matches!(tags.tag(args[0]), ir::tags::Tag::Int | ir::tags::Tag::Bool)
                    {
                        return Err(format!(
                            "{}() of a {:?}",
                            builtin.name(),
                            tags.tag(args[0])
                        ));
                    }
                    // isinstance validates runtime classes and nested tuples,
                    // including exception classes, in pyib_isinstance. Invalid
                    // arguments raise TypeError at the call site.
                    // A generator can only be driven by a `for` loop, so the
                    // builtins that would otherwise consume one are refused --
                    // the same rule `emit_call` applies. The IR has no tags, so
                    // this cannot tell whether the argument *is* a generator;
                    // what saves it is that the lowerer refuses any unit that
                    // can produce one, since building a generator needs a call
                    // shape the IR has no form for.
                }
                _ => {}
            }
        }
    }
    Ok(())
}

/// Emit `unit` from the IR the `Program` already holds for it.
///
/// `Ok(false)` means "not this one" -- the caller emits it the old way. Only a
/// genuine failure after the point of no return is an `Err`.
///
/// `skipped` collects why a unit that *lowered* was still not emitted. Only
/// those are worth reporting: a unit the lowerer refused is already accounted
/// for by `Program::refusals`, while one that got past it and failed here is the
/// list to work down.
/// Emit `unit` from the IR the whole program lowered it to.
///
/// `Ok(None)` means it was emitted. `Ok(Some(reason))` means it did not lower,
/// or `can_emit` refused it, and `reason` is what the stub should report.
/// `Err` is a codegen failure that must propagate rather than fall back.
pub(crate) fn try_emit_from_ir<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &CodeUnit,
    spec: &SpecializationInfo,
    program: &ir::Program,
    facts: &CodegenFacts,
) -> Result<Option<String>, String> {
    // Lowering, verification and tag inference all happened once, for the whole
    // program, before this loop -- a unit's parameters cannot be inferred from
    // the unit alone. So this reads the answer rather than recomputing it, which
    // is also what stops a second consumer computing a different one.
    let (Some(func), Some(tags)) = (program.func(&unit.name), program.tags(&unit.name)) else {
        // The unit refused to lower; its reason is the stub's reason. A unit
        // that never lowered at all (a class body) never reaches here -- the
        // compile loop skips those before the emission loop.
        let reason = program
            .refusals()
            .find(|(name, _)| *name == unit.name)
            .map(|(_, refusal)| refusal.to_string())
            .unwrap_or_else(|| "it did not lower".to_owned());
        return Ok(Some(reason));
    };
    // A compile-time id -- an argparser's, so far -- is recovered by asking
    // which definition a use sees, so the answer is a third thing the program
    // hands out beside the IR and its tags.
    let empty_origins = ir::origin::Origins::default();
    let origins = program.origins(&unit.name).unwrap_or(&empty_origins);
    if let Err(reason) = can_emit(state, func, &unit.module, tags, origins, &facts.range_dsts) {
        return Ok(Some(reason));
    }
    // Call dispatch inside a function goes through the shared per-shape
    // helpers; a module body keeps it inline (see `outline`).
    let outline = std::mem::replace(&mut state.outline_calls, !func.is_module_body);
    let emitted = emit_func_from_ir(
        state,
        func,
        &unit.module,
        spec,
        tags,
        origins,
        program.degen(&unit.name),
        program.receivers(),
        program.fresh(),
        program.keeps_exceptions(),
        program.global_tags(),
    );
    state.outline_calls = outline;
    emitted?;
    Ok(None)
}

/// Whether a range-tagged value has a row in the range table to read its
/// bounds from.
///
/// `MakeRange` is the sole producer of `Range` tags and mints a row for every
/// value it tags, so a row exists for the whole set the analysis ever marks
/// `Range`; this is how `can_emit` proves the refusal above unreachable without
/// having to name the row itself. The shapes that reach a `GetIter`:
///
///  * the value *is* a `MakeRange` result -- anywhere in the program, since
///    `range_dsts` is collected from every unit. A value is one `ValueId` for
///    its whole function, and `emit_range_bounds` / the `ranges` map key off
///    it, so the block doesn't matter;
///  * a use that `origins` can follow back to such a result -- a load of a
///    sole-written global (its store could be in another function), a phi that
///    folded to one path, anything that crossed an edge as a value rather than
///    a parameter;
///  * a parameter. Its row was minted at a call site this function cannot see;
///    the tag could only have come from a `Range` argument, so the row exists;
///  * a local or global load. It reads a slot, which `origins` does not follow;
///    the slot held a `Range` the analysis already proved row-backed.
fn has_range_row(
    range_dsts: &HashSet<ir::ValueId>,
    func: &ir::Func,
    origins: &ir::origin::Origins,
    value: ir::ValueId,
) -> bool {
    // `range_dsts` is every `MakeRange` result in the whole program, so a
    // result minted in another function -- a module body a global was read back
    // from -- is in it. The `origins` hop is what gets from the *use* to that
    // result: a load of a sole-written global, a phi that folded to one path.
    //
    // A parameter, a local or global load, and an element read out of a
    // container are the shapes `origins` does not resolve: a `load items` reads
    // a slot, a `load global nums` reads a store that lives in a different
    // function, and `xs[1]` reads a buffer. All four are still row-backed --
    // the tag could only have come from a `Range` argument, or from a
    // `MakeRange` whose result something put in the container, and the payload
    // that reaches the loop is that row's id.
    //
    // The subscript arm was added when the element type of a global list built
    // by `append` started being inferred: `for n in xs[1]` over a list of
    // ranges had read as unknown and taken the runtime path, and the moment the
    // lattice could see it was a range this refusal was the only thing standing
    // in the way of the better one.
    range_dsts.contains(&value)
        || origins.of(value).is_some_and(|src| range_dsts.contains(&src))
        || func.blocks.iter().any(|block| block.params.contains(&value))
        || func.blocks.iter().any(|block| {
            block.insts.iter().any(|inst| match inst {
                ir::Inst::LoadLocal { dst, .. }
                | ir::Inst::LoadGlobal { dst, .. }
                | ir::Inst::Subscript { dst, .. } => *dst == value,
                _ => false,
            })
        })
}

/// The `enumerate`/`zip` calls this function consumes directly as a `for`
/// target, keyed by the call's result; and, keyed by the consuming `ForIter`'s
/// `iter` value, the call each loop reads.
///
/// Three structural facts, each checked rather than assumed: the call's result
/// is read by exactly one instruction and that instruction is a `GetIter`
/// (`list(enumerate(xs))` and a stored result need the materialised list); that
/// iterator drives a plain `for` and not a `yield from` (delegation hands the
/// *tuple* to the caller); and the loop element is read by exactly the two
/// constant subscripts an `UNPACK_SEQUENCE 2` lowers to (a single-target
/// `for pair in enumerate(xs)` wants the tuple itself).
///
/// Everything the builtin accepts reaches its call already materialised to a
/// list -- `walks_a_sequence` converts a string, a range, a set and a
/// generator, and a list or a tuple passes through -- so iterating that list by
/// index and reading `sources[k]` per unpacked position is exactly what
/// `pyib_enumerate` would have built, without building it.
///
/// A **generator** is refused outright, and that is worth stating: its loop
/// body is re-entered from the resume switch without running the block that
/// built the call, so a source the body loads (a converted string, a drained
/// generator) would be read on a path that never produced it. Spilling the
/// source to a frame slot the way `degen` does for iterators would admit the
/// shape again; until then the materialising path serves, which is what it did
/// before.
fn enumerate_index_loops(
    func: &ir::Func,
) -> (
    HashMap<ir::ValueId, Vec<ir::ValueId>>,
    HashMap<ir::ValueId, ir::ValueId>,
) {
    use ir::Inst as I;

    if func.is_generator {
        return (HashMap::new(), HashMap::new());
    }

    // Every instruction reads, keyed by the value read, plus the one GetIter
    // per iterable -- the two tables the checks below join.
    let mut readers: HashMap<ir::ValueId, usize> = HashMap::new();
    let mut getiters: HashMap<ir::ValueId, ir::ValueId> = HashMap::new();
    let mut consts: HashMap<ir::ValueId, i64> = HashMap::new();
    let mut candidates: Vec<(ir::ValueId, Vec<ir::ValueId>)> = Vec::new();
    let mut subscripts: Vec<(ir::ValueId, ir::ValueId)> = Vec::new();
    for block in &func.blocks {
        for inst in &block.insts {
            for value in inst.used_values() {
                *readers.entry(value).or_default() += 1;
            }
            match inst {
                I::CallBuiltin { dst, builtin, args, .. }
                    if matches!(builtin, ir::Builtin::Enumerate | ir::Builtin::Zip) =>
                {
                    candidates.push((*dst, args.clone()));
                }
                I::GetIter { dst, iterable } => {
                    getiters.insert(*iterable, *dst);
                }
                I::Const { dst, value: ir::Const::Int(number) } => {
                    consts.insert(*dst, *number);
                }
                I::Subscript { container, index, .. } => {
                    subscripts.push((*container, *index));
                }
                _ => {}
            }
        }
    }

    // The call whose result feeds exactly one GetIter, keyed by that GetIter's
    // own result -- the value the loop header receives over its entry edge.
    let mut loop_calls: HashMap<ir::ValueId, (ir::ValueId, Vec<ir::ValueId>)> = HashMap::new();
    for (dst, args) in candidates {
        if readers.get(&dst).copied() != Some(1) {
            continue;
        }
        let Some(&gi) = getiters.get(&dst) else {
            continue;
        };
        loop_calls.insert(gi, (dst, args));
    }
    if loop_calls.is_empty() {
        return (HashMap::new(), HashMap::new());
    }

    // The loop element read by exactly the two constant subscripts an
    // `UNPACK_SEQUENCE 2` lowers to: position 1 (the element) first, position 0
    // (the index) on top, which is the order the `STORE_FAST`s consume. A
    // single-target `for pair in enumerate(xs)` reads the element directly and
    // keeps the materialised list.
    let unpacked: HashMap<ir::ValueId, ()> = subscripts
        .iter()
        .filter(|(container, index)| {
            readers.get(container).copied() == Some(2)
                && matches!(consts.get(index), Some(0) | Some(1))
        })
        .filter(|(container, _)| {
            subscripts
                .iter()
                .filter(|(other, _)| other == container)
                .map(|(_, index)| consts.get(index).copied())
                .collect::<std::collections::BTreeSet<_>>()
                == std::collections::BTreeSet::from([Some(0), Some(1)])
        })
        .map(|(container, _)| (*container, ()))
        .collect();

    // Which `ForIter`s the surviving iterators drive. `iter` is the loop
    // header's parameter for the iterator, so the GetIter result reaches it
    // over an edge -- the entry edge carries the GetIter's own result in the
    // position this header's parameter occupies -- or is it directly, when the
    // two share a block.
    let mut for_iter_call: HashMap<ir::ValueId, ir::ValueId> = HashMap::new();
    for (index, block) in func.blocks.iter().enumerate() {
        let ir::Terminator::ForIter { iter, element, exhausted: None, .. } = &block.term else {
            continue;
        };
        if !unpacked.contains_key(element) {
            continue;
        }
        let carried = match loop_calls.get(iter) {
            Some((call, _)) => Some(*call),
            None => {
                // `iter` is this header's parameter for the iterator; the entry
                // edge lands the GetIter's result in exactly that position.
                let position = func.blocks[index]
                    .params
                    .iter()
                    .position(|param| param == iter);
                let entry = position.and_then(|position| {
                    func.blocks
                        .iter()
                        .flat_map(|source| source.term.edges())
                        .find(|(target, edge_args)| {
                            let carried = edge_args.get(position).copied();
                            carried.is_some_and(|carried| loop_calls.contains_key(&carried))
                                && target.0 as usize == index
                        })
                        .and_then(|(_, edge_args)| edge_args.get(position).copied())
                });
                entry.and_then(|gi| loop_calls.get(&gi).map(|(call, _)| *call))
            }
        };
        if let Some(call) = carried {
            for_iter_call.insert(*iter, call);
        }
    }

    let call_loops: HashMap<ir::ValueId, Vec<ir::ValueId>> = for_iter_call
        .values()
        .filter_map(|call| {
            loop_calls
                .values()
                .find(|(candidate, _)| candidate == call)
                .map(|(_, args)| (*call, args.clone()))
        })
        .collect();
    (call_loops, for_iter_call)
}

/// The complex values this function computes without ever building a row.
///
/// A complex is a row in the runtime's table, and every arithmetic step mints
/// one: `z**2 + c` is two rows a pass, which is where mandelbrot's inner loop
/// spends its time. A value whose readers all want the two *parts* rather than
/// the row -- more complex arithmetic, `.real`, `.imag`, `abs()` -- never needs
/// the row at all, so the emitter carries `(re, im)` as two SSA doubles and
/// mints nothing.
///
/// Two facts, both checked and both conservative:
///
/// 1. the producer is arithmetic this emitter can do in registers -- `+`, `-`,
///    `*`, `**`, a negation, a `complex()` call or a complex constant -- with
///    every operand's tag settled, or a load of a global that *is* two parts
///    (`parts_globals`). Division stays in the runtime (its Smith branch is a
///    branch, not an expression), and an unsettled operand needs the coercion
///    branch `as_complex_checked` emits, so both keep the row.
/// 2. every reader is one of those same arithmetic sites, `.real`, `.imag`,
///    `abs()`, or a store into one of those same globals. A reader outside that
///    set wants the row -- and so, decisively, does a *terminator*: a value that
///    leaves through an edge is a block parameter on the other side, and a
///    parameter has no parts.
///
/// Fact 2 is what makes this safe without a dominance analysis. Parts live in
/// the emitter's own map, keyed by the value that produced them; every use is
/// in the same block as that producer, because the only way out of a block is
/// an edge, and an edge disqualifies the value.
///
/// `parts_globals` is the names, as this unit's IR spells them, of the globals
/// `entry.rs` gave a second slot to. They are what closes the loop the two
/// facts above leave open: the carrier a loop assigns is read at the top of the
/// body and written at the bottom, so with a global load producing parts and a
/// global store consuming them, `z = z**2 + c` builds no row at all.
fn unboxed_complexes(
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
    parts_globals: &HashSet<String>,
) -> HashSet<ir::ValueId> {
    use ir::Inst as I;
    use ir::tags::Tag;

    // A tag the parts path can turn into `(re, im)` with no branch: a complex
    // reads its row, and a number the lattice proved is `(x, 0)` -- the lift
    // `coerce_complex` pays a row for.
    //
    // `Number` counts, and it is the one member of this set with no runtime tag
    // of its own: it is `Int` joined with `Float`, so the emitter cannot say
    // *which* the value is, but both carry the number itself in the payload and
    // `(x, 0)` is the same answer for both. That is what `coerce_complex`'s
    // branch computes for either arm. Without it a `complex(scale(...), ...)`
    // whose arguments are a function's joined `int`/`float` return keeps its
    // row, which is a row per pixel in `mandelbrot`'s outer loop.
    let settled = |id: ir::ValueId| {
        matches!(
            tags.tag(id),
            Tag::Complex | Tag::Int | Tag::Float | Tag::Bool | Tag::Number
        )
    };
    // The operators whose result the emitter can compute in registers. `Div` is
    // absent on purpose; see the doc comment.
    let in_registers = |op: &ir::types::BinOp| {
        matches!(
            op,
            ir::types::BinOp::Add
                | ir::types::BinOp::Sub
                | ir::types::BinOp::Mul
                | ir::types::BinOp::Pow
        )
    };
    // Whether this instruction is the *complex* arithmetic path at all: the
    // emitter picks it when either operand is a complex.
    let complex_binary = |lhs: &ir::ValueId, rhs: &ir::ValueId, op: &ir::types::BinOp| {
        in_registers(op)
            && (tags.tag(*lhs) == Tag::Complex || tags.tag(*rhs) == Tag::Complex)
            && settled(*lhs)
            && settled(*rhs)
    };

    let mut produces: HashSet<ir::ValueId> = HashSet::new();
    for block in &func.blocks {
        for inst in &block.insts {
            match inst {
                I::Bin { dst, op, lhs, rhs, .. } if complex_binary(lhs, rhs, op) => {
                    produces.insert(*dst);
                }
                I::Un { dst, op: ir::UnOp::Neg, val } if tags.tag(*val) == Tag::Complex => {
                    produces.insert(*dst);
                }
                I::Const { dst, value: ir::Const::Complex(..) } => {
                    produces.insert(*dst);
                }
                I::CallBuiltin { dst, builtin: ir::Builtin::Complex, args, .. }
                    if args.len() == 2 && args.iter().all(|arg| settled(*arg)) =>
                {
                    produces.insert(*dst);
                }
                // A two-slot global reads back as its two doubles. The tag is
                // asked as well as the slot, because a load through an *import*
                // alias reaches the same slots with no whole-program tag of its
                // own -- the lattice keys globals by the importing module -- and
                // a value the arithmetic below would not recognise as a complex
                // must not be carried as one.
                I::LoadGlobal { dst, name }
                    if parts_globals.contains(name) && tags.tag(*dst) == Tag::Complex =>
                {
                    produces.insert(*dst);
                }
                _ => {}
            }
        }
    }
    if produces.is_empty() {
        return HashSet::new();
    }

    // Every reader of every value, split into the ones that take parts and the
    // ones that want the row. A value with no reader keeps its row: nothing is
    // saved by unboxing it, and the region still has a temporary to free.
    let mut takes_parts: HashMap<ir::ValueId, usize> = HashMap::new();
    let mut wants_row: HashSet<ir::ValueId> = HashSet::new();
    for block in &func.blocks {
        for inst in &block.insts {
            let friendly: Vec<ir::ValueId> = match inst {
                I::Bin { op, lhs, rhs, .. } if complex_binary(lhs, rhs, op) => {
                    // `**` reads its exponent as a number, never as parts.
                    match op {
                        ir::types::BinOp::Pow => vec![*lhs],
                        _ => vec![*lhs, *rhs],
                    }
                }
                I::Un { op: ir::UnOp::Neg, val, .. } if tags.tag(*val) == Tag::Complex => {
                    vec![*val]
                }
                I::GetAttr { obj, name, .. }
                    if tags.tag(*obj) == Tag::Complex
                        && matches!(name.as_str(), "real" | "imag") =>
                {
                    vec![*obj]
                }
                I::CallBuiltin { builtin: ir::Builtin::Abs, args, .. }
                    if args.len() == 1 && tags.tag(args[0]) == Tag::Complex =>
                {
                    vec![args[0]]
                }
                // Storing into a two-slot global is two `store double`s, so it
                // takes parts like the arithmetic does. `settled` for the same
                // reason it guards an operand: a value whose tag the lattice
                // never pinned reaches the slots through `coerce_complex`'s
                // branch, and a branch is not the parts path.
                I::StoreGlobal { name, val } if parts_globals.contains(name) && settled(*val) => {
                    vec![*val]
                }
                _ => Vec::new(),
            };
            for value in inst.used_values() {
                if friendly.contains(&value) {
                    *takes_parts.entry(value).or_default() += 1;
                } else {
                    wants_row.insert(value);
                }
            }
        }
        for value in block.term.used_values() {
            wants_row.insert(value);
        }
    }

    produces
        .into_iter()
        .filter(|dst| takes_parts.contains_key(dst) && !wants_row.contains(dst))
        .collect()
}

/// The globals `func` names that are carried as two doubles, as *this* unit
/// spells them.
///
/// `complex_globals` is keyed by the resolved `module:name`, and an instruction
/// carries the name as written -- which an import alias makes a different
/// string. The pre-scan reads instructions, so it needs this side of the map.
fn parts_global_names(state: &CompilerState<'_>, module: &str, func: &ir::Func) -> HashSet<String> {
    func.blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .filter_map(|inst| match inst {
            ir::Inst::LoadGlobal { name, .. } | ir::Inst::StoreGlobal { name, .. } => Some(name),
            _ => None,
        })
        .filter(|name| {
            state
                .complex_globals
                .contains_key(&resolve_ir_name(state, module, name))
        })
        .cloned()
        .collect()
}

/// `unboxed_complexes` for a unit the compile is emitting, with the two-slot
/// globals already decided.
///
/// The emitter and the growth report both ask this, and they have to get the
/// same answer: a row the emitter never builds is not an allocation to warn
/// about.
pub(crate) fn unboxed_complexes_in(
    state: &CompilerState<'_>,
    module: &str,
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
) -> HashSet<ir::ValueId> {
    unboxed_complexes(func, tags, &parts_global_names(state, module, func))
}

/// Which module globals are carried as two doubles rather than as a row id.
///
/// DESIGN.md#complex-values, *the carrier*. The candidates are the names the whole-program
/// join says only ever hold a `complex`; what this adds is the second condition,
/// and it is a *whole-program* one because the representation is:
///
/// > every load of the name, in every unit, is one `unboxed_complexes` can
/// > answer with parts.
///
/// Without it the win comes with a loss attached. Two slots make a store free --
/// no row is minted to hold what the registers already have -- but they make a
/// load that genuinely wants the row, `print(z)` or `xs.append(z)`, *mint* one
/// where before it read the id out of the slot. That trade is worth refusing:
/// a `print` in a loop would start allocating per iteration in a program that
/// allocated nothing, which is a regression however much the arithmetic gained.
/// So a name with even one such reader keeps the one-slot representation and
/// this changes nothing about it.
///
/// The loop is a fixpoint because the conditions refer to each other: a store
/// into a two-slot global is itself a parts reader, so dropping one name can
/// box a value in another name's loop and cost that name its own place. It only
/// ever removes, so it settles in at most one round per candidate, and the
/// common program has no candidates at all.
pub(crate) fn complex_parts_globals(
    state: &CompilerState<'_>,
    program: &ir::Program,
) -> HashSet<String> {
    let mut candidates: HashSet<String> = program
        .global_tags()
        .iter()
        .filter(|(_, tag)| **tag == ir::tags::Tag::Complex)
        .map(|((module, name), _)| qualify(module, name))
        // A name with no storage is a `def`, a class or an import: it resolves
        // at its load site rather than through a slot, so there is no slot to
        // give a second half to.
        .filter(|key| state.module_globals.contains_key(key))
        .collect();
    if candidates.is_empty() {
        return candidates;
    }

    let units: Vec<(&str, &ir::Func, &ir::tags::TagInfo)> = program
        .units()
        .filter_map(|(name, lowered)| match lowered {
            crate::ir::program::Lowered::Ok { func, tags, .. } => {
                Some((split_unit_name(name).0, func, tags))
            }
            crate::ir::program::Lowered::Refused { .. }
            | crate::ir::program::Lowered::Skipped { .. } => None,
        })
        .collect();

    loop {
        let mut rejected: HashSet<String> = HashSet::new();
        for (module, func, tags) in &units {
            // The candidates as *this* unit spells them: `unboxed_complexes`
            // reads the name in the instruction, which an import alias makes
            // different from the resolved key.
            let names: HashSet<String> = func
                .blocks
                .iter()
                .flat_map(|block| block.insts.iter())
                .filter_map(|inst| match inst {
                    ir::Inst::LoadGlobal { name, .. } | ir::Inst::StoreGlobal { name, .. } => {
                        Some(name)
                    }
                    _ => None,
                })
                // `parts_global_names` asks `state`, which cannot answer yet:
                // the set being decided here is what will go into it.
                .filter(|name| candidates.contains(&resolve_ir_name(state, module, name)))
                .cloned()
                .collect();
            if names.is_empty() {
                continue;
            }
            let unboxed = unboxed_complexes(func, tags, &names);
            for inst in func.blocks.iter().flat_map(|block| block.insts.iter()) {
                let ir::Inst::LoadGlobal { dst, name } = inst else {
                    continue;
                };
                let key = resolve_ir_name(state, module, name);
                if candidates.contains(&key) && !unboxed.contains(dst) {
                    rejected.insert(key);
                }
            }
        }
        if rejected.is_empty() {
            return candidates;
        }
        candidates.retain(|key| !rejected.contains(key));
        if candidates.is_empty() {
            return candidates;
        }
    }
}

pub(crate) fn emit_func_from_ir<'ctx>(
    state: &mut CompilerState<'ctx>,
    func: &ir::Func,
    module: &str,
    spec: &SpecializationInfo,
    tags: &ir::tags::TagInfo,
    origins: &ir::origin::Origins,
    degen: Option<&ir::degen::Degen>,
    // Whether a method keeps the receiver it was called on -- a whole-program
    // fact, and the only thing the region's escape analysis reads from outside
    // this function. Without it an instance passed to any method at all has to
    // be assumed to have left.
    receivers: &ir::escape::Receivers,
    // Whether a method hands back an allocation of its own, so a call result
    // can be owned by the caller rather than by nobody. The second
    // whole-program fact, and what makes `p = p.shifted(...)` reclaimable.
    fresh: &ir::escape::Fresh,
    // Whether any unit in the program keeps an exception past the handler that
    // caught it, which is what decides whether a finished handler may release
    // one -- see `escape::keeps_exceptions`.
    keeps_exceptions: bool,
    // What the whole program stores into each module global. A native-integer
    // loop promotes a global into a register for the length of the loop, which
    // is only exact where every unit agrees the name holds an int -- see
    // `int_loops`.
    global_tags: &ir::tags::GlobalTags,
) -> Result<(), String> {
    let function = *state
        .functions
        .get(&func.name)
        .ok_or_else(|| format!("missing function for IR unit {}", func.name))?;

    let entry = state.context.append_basic_block(function, "ir_entry");
    state.builder.position_at_end(entry);
    // Every generated return (including propagation from a helper) restores
    // these marks below. A direct module caller supplies the persistent roots.
    let gc_mark = if state.function_gc {
        Some(
            state
                .builder
                .build_call(state.rt.get("pyib_gc_roots_mark"), &[], "gc_frame_mark")
                .map_err(builder_error)?
                .try_as_basic_value()
                .unwrap_basic()
                .into_int_value(),
        )
    } else {
        None
    };
    let gc_depth = if state.function_gc && !func.is_module_body {
        Some(
            state
                .builder
                .build_call(
                    state.rt.get("pyib_gc_function_enter"),
                    &[],
                    "gc_frame_depth",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .unwrap_basic()
                .into_int_value(),
        )
    } else {
        None
    };

    // A generator's frame outlives the call, so it is heap memory reached
    // through the id this step was called with -- the only parameter it has.
    // `degen` is what makes a body emittable at all, so the two travel together.
    let (generator, degen) = match func.is_generator {
        true => {
            let info = state
                .generators
                .get(&func.name)
                .cloned()
                .ok_or_else(|| format!("{} is a generator with no frame layout", func.name))?;
            let id = function
                .get_nth_param(0)
                .ok_or_else(|| format!("generator {} has no id parameter", func.name))?
                .into_int_value();
            let degen =
                degen.ok_or_else(|| format!("{} suspends but degen did not run", func.name))?;
            (Some((info, emit_generator_frame(state, id)?)), Some(degen))
        }
        false => (None, None),
    };

    // Every local gets a pair of allocas in the entry block, which is what lets
    // mem2reg promote them. This is the SSA construction the lowerer skipped.
    //
    // Except in a generator, where the whole point is that the locals *survive*:
    // they are slots in the heap frame, at their `LocalId` -- which is also
    // where the call site stored the arguments, since the parameters are the
    // first locals. `degen`'s spills and iterator slots are locals like any
    // other, so they land in the frame for free, which is the entire reason a
    // spill was made an ordinary local rather than a construct of its own.
    let mut slots: Vec<Slot<'ctx>> = Vec::with_capacity(func.locals.len());
    let checked_locals: HashSet<&str> = func
        .blocks
        .iter()
        .flat_map(|block| &block.insts)
        .filter_map(|inst| match inst {
            ir::Inst::CheckBound { name, .. } => name.strip_prefix(ir::lower::UNBOUND_LOCAL_PREFIX),
            _ => None,
        })
        .collect();
    for (index, name) in func.locals.iter().enumerate() {
        let ident = sanitize_ident(name);
        if let Some((_, frame)) = &generator {
            slots.push(Slot {
                value: emit_frame_slot(
                    state,
                    frame.values,
                    state.f64_type.into(),
                    index,
                    &format!("{ident}_slot"),
                )?,
                tag: emit_frame_slot(
                    state,
                    frame.tags,
                    state.i32_type.into(),
                    index,
                    &format!("{ident}_tag_slot"),
                )?,
                tag_from_lattice: false,
            });
            continue;
        }
        let value = entry_alloca(state, state.f64_type, &format!("{ident}_value"))?;
        let tag = entry_alloca(state, state.i32_type, &format!("{ident}_tag"))?;
        // Zeroed so a local read before its first store is a deterministic
        // `0`/TAG_FLOAT rather than whatever the frame held -- except a local
        // some read checks (`CheckBound` on `$local:name`, from CPython's
        // LOAD_FAST_CHECK), whose tag starts as TAG_UNSET so that read raises
        // UnboundLocalError until a store reaches it. Only those: TAG_UNSET in
        // every slot would be one more tag for every consumer of a slot to
        // tolerate, for reads CPython proved need no check.
        //
        // A generator's cannot be initialised here: this block runs again on
        // every resume, so it would wipe the state the frame exists to keep.
        // `emit_make_generator` zeroes every local's tag when it builds the
        // frame, and the checked ones are set to TAG_UNSET on the way into
        // resume point 0 (`unset_generator_locals` below).
        state
            .builder
            .build_store(value, state.f64_type.const_zero())
            .map_err(builder_error)?;
        let initial = if checked_locals.contains(name.as_str()) { TAG_UNSET } else { 0 };
        state
            .builder
            .build_store(tag, state.i32_type.const_int(initial, false))
            .map_err(builder_error)?;
        slots.push(Slot { value, tag, tag_from_lattice: !checked_locals.contains(name.as_str()) });
    }

    // Parameters arrive as one `(value, tag)` pair each, in declaration order --
    // but not for a generator, which has none. Its arguments were written into
    // the frame's first slots when it was *built*, which is where the loop above
    // just pointed the parameter locals.
    if generator.is_none() {
        for index in 0..func.param_count {
            let value = function
                .get_nth_param((index * 2) as u32)
                .ok_or_else(|| format!("{} is missing parameter {index}", func.name))?
                .into_float_value();
            let tag = function
                .get_nth_param((index * 2 + 1) as u32)
                .ok_or_else(|| format!("{} is missing parameter tag {index}", func.name))?
                .into_int_value();
            state
                .builder
                .build_store(slots[index].value, value)
                .map_err(builder_error)?;
            state
                .builder
                .build_store(slots[index].tag, tag)
                .map_err(builder_error)?;
        }
        // `*args` is the pair after the named ones, carrying the tuple the call
        // site packed. It is bound here rather than in the loop because it is
        // not a parameter the lattice should treat as one.
        if let Some(local) = func.vararg {
            let index = func.param_count;
            let value = function
                .get_nth_param((index * 2) as u32)
                .ok_or_else(|| format!("{} is missing its *args pair", func.name))?
                .into_float_value();
            let tag = function
                .get_nth_param((index * 2 + 1) as u32)
                .ok_or_else(|| format!("{} is missing its *args tag", func.name))?
                .into_int_value();
            let slot = &slots[local.0 as usize];
            state.builder.build_store(slot.value, value).map_err(builder_error)?;
            state.builder.build_store(slot.tag, tag).map_err(builder_error)?;
        }
        if let Some(local) = func.kwarg {
            let index = func.param_count + usize::from(func.vararg.is_some());
            let value = function
                .get_nth_param((index * 2) as u32)
                .ok_or_else(|| format!("{} is missing its **kwargs pair", func.name))?
                .into_float_value();
            let tag = function
                .get_nth_param((index * 2 + 1) as u32)
                .ok_or_else(|| format!("{} is missing its **kwargs tag", func.name))?
                .into_int_value();
            let slot = &slots[local.0 as usize];
            state.builder.build_store(slot.value, value).map_err(builder_error)?;
            state.builder.build_store(slot.tag, tag).map_err(builder_error)?;
        }
    }

    // This frame's region, opened in the entry block so its mark dominates
    // every `Return` and needs no alloca to reach one.
    //
    // Two kinds of unit deliberately get none. A **module body**'s frame is the
    // program, so exiting it frees nothing that was not about to die anyway,
    // and its bindings are globals the analysis already reports as escaping. A
    // **generator**'s frame outlives each step by construction: a value the
    // analysis calls frame-local is still reachable from a local after the next
    // resume, so freeing at the step's return would be a use-after-free. Both
    // are exclusions of the region, not of the analysis -- see DESIGN.md#memory.
    // The `enumerate`/`zip` calls this function consumes directly as a `for`
    // target, found by the pre-scan in `enumerate_index_loops`. A call that
    // qualifies is never built: the loop below iterates its (already
    // materialised) source list by index, so the region must not free what the
    // call's dst names either -- that is the *source*, which the caller holds.
    let (call_loops, for_iter_call) = enumerate_index_loops(func);
    // The complex values whose readers all take the two parts, so no row is
    // built for them at all -- see `unboxed_complexes`.
    let unboxed_complex = unboxed_complexes_in(state, module, func, tags);
    // Where a finished handler may hand its exception's row back. DESIGN.md#memory's
    // first open leak; `escape::handled_exceptions` carries the proof.
    let released_exceptions =
        ir::escape::handled_exceptions(func, tags, receivers, keeps_exceptions);
    let mut region = frame_region(state, func, tags, receivers, fresh, module)?;
    for call in call_loops.keys() {
        region.temporaries.remove(call);
    }
    // Function safepoints additionally require a rooted direct module caller
    // at runtime. Keep the previous module-only behavior in the control mode.
    let safepoints = if func.is_module_body || state.function_gc {
        safepoint_blocks(func, tags)
    } else {
        BTreeSet::new()
    };

    // Before the branch below, not after: `helper_unit_state` builds its
    // allocas at the builder's current position, and appending them once the
    // entry block already had its terminator left the block malformed --
    // "does not have terminator", because the last instruction was an alloca.
    let mut scratch = scratch_unit(state, &func.name)?;
    // Preserve analysis facts for the scratch unit. Checked arithmetic now
    // uses the result tag (or native integer proof), independently of offsets.
    scratch.integer_ops = spec.integer_ops.clone();

    // The loops in this function that can run on `i64` even where the function
    // as a whole cannot -- `int_loops`, and DESIGN.md#performance finding 9. Planned before
    // the blocks exist, because the plan is what decides whose parameters get
    // tagged phis: a region carries its own in allocas instead.
    let int_regions = int_loops::plan(func, tags, &for_iter_call, module, global_tags);
    let int_iterators = int_loops::iterator_values(func);
    let mut int_slots: HashMap<ir::BlockId, int_loops::IntLoopSlots<'ctx>> = HashMap::new();
    for (header, region) in &int_regions {
        int_slots.insert(
            *header,
            int_loops::build_slots(state, func, region, &int_iterators)?,
        );
    }
    // Which region each block belongs to, by its header. A region's blocks are
    // emitted twice: tagged, here, as any other block, and as `i64` by
    // `int_loops::emit` -- the tagged loop runs whenever the native one cannot
    // be entered or has to be replayed.
    let int_region_of: HashMap<ir::BlockId, ir::BlockId> = int_regions
        .iter()
        .flat_map(|(header, region)| region.blocks.iter().map(move |id| (*id, *header)))
        .collect();

    // An iterator's state is three allocas, exactly as the emitter keeps it.
    // Keyed by the IR value naming the iterator, and propagated along edges in
    // `wire_edge` -- that value crosses a block boundary as a *parameter*, so
    // the header and the body call the same iterator by different names, and
    // without the propagation the body would step a fresh unwritten one and
    // loop forever.
    let mut iters: HashMap<ir::ValueId, IteratorSlots<'ctx>> = HashMap::new();
    // A range's real bounds, in the same block. Every `MakeRange` also mints a
    // row in the runtime range table (its payload is the row id), so these
    // compile-time values are only a shortcut for the common case -- a range
    // that crossed an edge arrives as a different value and reads its bounds
    // back out of the table instead. `can_emit` has already checked the value
    // is iterable here.
    let mut ranges: HashMap<ir::ValueId, (FloatValue<'ctx>, FloatValue<'ctx>, FloatValue<'ctx>)> =
        HashMap::new();
    // The parser ids this function mints, keyed by the value that built each.
    // Unlike the two above it is not read through the value a use holds but
    // through the *definition* that value resolves to, which is what lets it
    // survive an edge and a global -- see `ir::origin`.
    let mut argparsers: HashMap<ir::ValueId, usize> = HashMap::new();
    // The delimiter a `csv.writer(f, delimiter=...)` / `csv.DictWriter` was built
    // with, keyed by the value that built it, so a later `writerow` on that value
    // writes with the same delimiter. Tracked here rather than in the runtime
    // writer row, which holds only the file.
    let mut csv_delimiters: HashMap<ir::ValueId, u64> = HashMap::new();
    // The `enumerate`/`zip` calls this function consumes directly as a `for`
    // target, lowered as index loops. `enumerate_sources` carries the
    // (already-materialised) source lists from the call's own block to the loop
    // header, where they subscript; `index_loops` carries the counter from the
    // loop header to the body's unpacking subscripts.
    let mut enumerate_sources: HashMap<ir::ValueId, Vec<RuntimeValue<'ctx>>> = HashMap::new();
    let mut index_loops: HashMap<ir::ValueId, (FloatValue<'ctx>, Vec<RuntimeValue<'ctx>>)> =
        HashMap::new();
    // `(re, im)` for every complex the pre-scan proved needs no row. Keyed by
    // the value that produced them, and read only inside that value's own
    // block: a value that crosses an edge is not in `unboxed_complex`.
    let mut complex_parts: HashMap<ir::ValueId, (FloatValue<'ctx>, FloatValue<'ctx>)> =
        HashMap::new();

    // Blocks up front, so a jump can name one that has not been emitted.
    let blocks: Vec<BasicBlock<'ctx>> = (0..func.blocks.len())
        .map(|index| {
            state
                .context
                .append_basic_block(function, &format!("ir_bb{index}"))
        })
        .collect();
    // A generator re-enters where it left off, which is the one thing `degen`
    // deliberately did *not* turn into IR: the switch is keyed on resume points
    // rather than on values, so a `Switch` terminator over blocks would say the
    // same thing as this list and cost a construct. Every resume block takes no
    // parameters -- the pass emptied them -- so the switch lands at the top of
    // one with nothing to supply.
    // Resume point 0 is the body's first step, and the one place a generator
    // can start the locals its checked reads look at as unset: in a block of
    // its own, between the dispatch and the body. Parameters are skipped --
    // the call site already stored the arguments in their slots.
    let body_start = |degen: &ir::degen::Degen| blocks[degen.resume_blocks.first().map_or(0, |b| b.0 as usize)];
    let unset_generator_locals: Vec<usize> = match &generator {
        Some(_) => func.locals.iter().enumerate()
            .filter(|(index, name)| checked_locals.contains(name.as_str())
                && *index >= func.param_count
                && func.vararg.map_or(true, |local| local.0 as usize != *index)
                && func.kwarg.map_or(true, |local| local.0 as usize != *index))
            .map(|(index, _)| index)
            .collect(),
        None => Vec::new(),
    };
    let first_step = match (&generator, degen) {
        (Some(_), Some(degen)) if !unset_generator_locals.is_empty() => {
            let entry = state.builder.get_insert_block().ok_or("no generator entry block")?;
            let init = state.context.append_basic_block(function, "ir_gen_unset_locals");
            state.builder.position_at_end(init);
            for index in &unset_generator_locals {
                state.builder.build_store(slots[*index].tag, tag_const(state, TAG_UNSET))
                    .map_err(builder_error)?;
            }
            state.builder.build_unconditional_branch(body_start(degen)).map_err(builder_error)?;
            state.builder.position_at_end(entry);
            Some(init)
        }
        _ => None,
    };
    match (&generator, degen) {
        (Some((_, frame)), Some(degen)) if degen.resume_blocks.len() > 1 => {
            let resume = state
                .builder
                .build_load(state.i32_type, frame.state_ptr, "ir_gen_resume")
                .map_err(builder_error)?
                .into_int_value();
            let cases: Vec<(IntValue<'ctx>, BasicBlock<'ctx>)> = degen
                .resume_blocks
                .iter()
                .enumerate()
                .map(|(index, block)| {
                    let target = match (index, first_step) {
                        (0, Some(init)) => init,
                        _ => blocks[block.0 as usize],
                    };
                    (state.i32_type.const_int(index as u64, false), target)
                })
                .collect();
            state
                .builder
                .build_switch(resume, blocks[0], &cases)
                .map_err(builder_error)?;
        }
        // A generator with no suspension at all -- `if False: yield 1` is one --
        // has a single resume point, and a switch of one case is a branch.
        _ => {
            state
                .builder
                .build_unconditional_branch(first_step.unwrap_or(blocks[0]))
                .map_err(builder_error)?;
        }
    }
    // Block parameters become phi nodes, one pair each: a value and a tag.
    //
    // Created for every block before any is filled, because an incoming edge can
    // arrive from a block emitted later -- a loop's back edge always does. Phis
    // must also be the first instructions in their block, and building them all
    // now is what guarantees it: `position_at_end` below appends after them.
    let mut phis: Vec<Vec<(PhiValue<'ctx>, PhiValue<'ctx>)>> = Vec::with_capacity(blocks.len());
    let mut int_entered: HashMap<ir::BlockId, PhiValue<'ctx>> = HashMap::new();
    for (index, block) in func.blocks.iter().enumerate() {
        state.builder.position_at_end(blocks[index]);
        let mut block_phis = Vec::with_capacity(block.params.len());
        for param in &block.params {
            let value = state
                .builder
                .build_phi(state.f64_type, &format!("ir_p{}_value", param.0))
                .map_err(builder_error)?;
            let tag = state
                .builder
                .build_phi(state.i32_type, &format!("ir_p{}_tag", param.0))
                .map_err(builder_error)?;
            block_phis.push((value, tag));
        }
        phis.push(block_phis);
        // A native loop's header also asks whether this entry came from
        // outside the loop. Its incomings are filled once every block is
        // emitted, from the header's predecessors (see below).
        if int_regions.contains_key(&ir::BlockId(index as u32)) {
            let entered = state
                .builder
                .build_phi(state.context.bool_type(), &format!("ir_bb{index}_entered"))
                .map_err(builder_error)?;
            int_entered.insert(ir::BlockId(index as u32), entered);
        }
    }

    // One landing pad per block that has a handler -- not per raise site and not
    // per exception-table target, which is what the emitter keys them on.
    //
    // The pad is the single LLVM predecessor of the handler for this block, so
    // the handler's phis take exactly one incoming per raising block however
    // many raises it contains. It is created here and filled below, because a
    // raise can be emitted from inside a helper long before the block ends.
    let pads: Vec<Option<BasicBlock<'ctx>>> = func
        .blocks
        .iter()
        .enumerate()
        .map(|(index, block)| {
            block
                .handler
                .as_ref()
                .map(|_| state.context.append_basic_block(function, &format!("ir_pad{index}")))
        })
        .collect();

    // The LLVM blocks the *tagged* emission of each native loop produced, by
    // header: an edge into the header from one of them is a back edge, and
    // every other edge is an entry. Blocks are only ever appended, so what one
    // IR block added is everything after the last block seen before it.
    let mut int_tagged_blocks: HashMap<ir::BlockId, HashSet<BasicBlock<'ctx>>> = int_regions
        .iter()
        .map(|(header, region)| {
            (
                *header,
                region
                    .blocks
                    .iter()
                    .map(|id| blocks[id.0 as usize])
                    .collect(),
            )
        })
        .collect();
    let mut int_replays: HashSet<BasicBlock<'ctx>> = HashSet::new();
    let mut last_seen = function.get_last_basic_block();
    let mut open_region: Option<ir::BlockId> = None;
    let absorb = |last_seen: &mut Option<BasicBlock<'ctx>>,
                  into: Option<&mut HashSet<BasicBlock<'ctx>>>| {
        let mut next = match last_seen {
            Some(block) => block.get_next_basic_block(),
            None => function.get_first_basic_block(),
        };
        let mut into = into;
        while let Some(block) = next {
            if let Some(set) = into.as_mut() {
                set.insert(block);
            }
            *last_seen = Some(block);
            next = block.get_next_basic_block();
        }
    };

    for (index, block) in func.blocks.iter().enumerate() {
        let id = ir::BlockId(index as u32);
        if !int_regions.is_empty() {
            absorb(
                &mut last_seen,
                open_region.and_then(|header| int_tagged_blocks.get_mut(&header)),
            );
            open_region = int_region_of.get(&id).copied();
        }
        // A native-integer loop's `i64` copy is emitted from its header: the
        // header's block dispatches between it and the tagged loop, whose header
        // continues in a block of its own.
        let mut start = blocks[index];
        if let Some(region) = int_regions.get(&id) {
            let region_slots = int_slots
                .get_mut(&id)
                .ok_or_else(|| format!("{}: {id} has no i64 loop slots", func.name))?;
            let entered = *int_entered
                .get(&id)
                .ok_or_else(|| format!("{}: {id} has no entry phi", func.name))?;
            let entry = int_loops::emit(
                state,
                &scratch,
                func,
                tags,
                region,
                region_slots,
                &blocks,
                &phis,
                &slots,
                &int_iterators,
                &origins,
                &iters,
                function,
                entered,
            )?;
            // The `i64` copy is not the tagged loop: none of its blocks is a
            // back edge, and its replays are marked as such below.
            absorb(&mut last_seen, None);
            int_replays.extend(entry.replays);
            if let Some(set) = int_tagged_blocks.get_mut(&id) {
                set.insert(entry.tagged);
            }
            start = entry.tagged;
        }
        state.builder.position_at_end(start);
        // The emitter's raise machinery finds its landing pad through the unit's
        // exception table, so this block's pad is installed as a table of one
        // covering every offset. Every propagation check and every transfer the
        // helpers emit while this block is being built then lands there, without
        // any of them knowing about the IR.
        //
        // An empty table for a block with no handler is exactly right: that is
        // what makes `covering_entry` answer `None`, and the helpers return out
        // of the function with the exception still in flight.
        scratch.exc_table.clear();
        scratch.exc_landing_pads.clear();
        scratch.exc_handler_info.clear();
        if let (Some(handler), Some(pad)) = (block.handler.as_ref(), pads[index]) {
            scratch.exc_table.push(ExceptionEntry {
                start: 0,
                end: usize::MAX,
                target: handler.block.0 as usize,
                depth: 0,
                lasti: false,
            });
            scratch
                .exc_landing_pads
                .insert(handler.block.0 as usize, pad);
        }
        // A value never escapes its block: whatever a successor needs arrives as
        // that successor's parameter. So the map is per block, seeded with the
        // phis, and a stale entry cannot be reached.
        let mut values: HashMap<ir::ValueId, RuntimeValue<'ctx>> = HashMap::new();
        for (param, (value, tag)) in block.params.iter().zip(&phis[index]) {
            values.insert(
                *param,
                RuntimeValue::new(
                    value.as_basic_value().into_float_value(),
                    tag.as_basic_value().into_int_value(),
                ),
            );
        }
        // Before the block's own instructions, so the free covers everything
        // the previous iteration allocated and the mark covers everything this
        // one is about to.
        region.begin_iteration(state, ir::BlockId(index as u32))?;
        // The collector's turn at a supported loop header. Index-loop sources ride
        // beside the params: only the first is the iterator the params name,
        // and the rest are read by the body alone (see the GC-stress find in
        // `enumerate_index_loops`).
        if safepoints.contains(&ir::BlockId(index as u32)) {
            let mut extra: Vec<RuntimeValue<'ctx>> = Vec::new();
            if let ir::Terminator::ForIter { iter, .. } = &block.term {
                if let Some(call) = for_iter_call.get(iter) {
                    if let Some(sources) = enumerate_sources.get(call) {
                        extra = sources.clone();
                    }
                }
            }
            emit_safepoint(
                state,
                &values,
                &block.params,
                &extra,
                &slots,
                func.is_module_body,
            )?;
        }

        let dict_updates = ir::dict_updates::plan(
            &block.insts,
            |value| tags.tag(value) == ir::tags::Tag::Dict,
            state.uses_objects(),
        );
        let mut dict_indices = HashMap::new();
        let array_fusions = if state.new_optimizations && !func.is_generator && block.handler.is_none() {
            ir::numpy_fusion::plan(&block.insts, |value| tags.tag(value), block.term.used_values())
        } else { HashMap::new() };
        let fused_products: HashSet<_> = array_fusions.values().map(|plan| plan.multiply_at).collect();
        let element_reads = if state.new_optimizations && !func.is_generator && block.handler.is_none() {
            ir::numpy_fusion::plan_elements(&block.insts, |value| tags.tag(value), block.term.used_values())
        } else { HashMap::new() };
        let fused_subscripts: HashSet<_> = element_reads.values().map(|plan| plan.subscript_at).collect();
        for (at, inst) in block.insts.iter().enumerate() {
            if fused_products.contains(&at) || fused_subscripts.contains(&at) { continue; }
            if let Some(plan) = element_reads.get(&at) {
                let array = lookup(&values, plan.array, &func.name)?;
                let index = lookup(&values, plan.index, &func.name)?;
                refuse_bigint(state, index, "indexing")?;
                let result = emit_array_element_number(state, &mut scratch, array, index, plan.want_int)?;
                values.insert(plan.dst, result);
                continue;
            }
            if let Some(plan) = array_fusions.get(&at) {
                let array = lookup(&values, plan.array, &func.name)?;
                let scale = lookup(&values, plan.scale, &func.name)?;
                let addend = lookup(&values, plan.addend, &func.name)?;
                let result = emit_array_scale_add(state, array, scale, addend)?;
                region.track(state, plan.dst, result)?;
                values.insert(plan.dst, result);
                continue;
            }
            // Only direct module calls grant collection in the callee. Other
            // call paths may have unenumerated function or C runtime frames.
            let root_call = state.function_gc
                && func.is_module_body
                && call_loops.is_empty()
                && matches!(inst, ir::Inst::CallStatic { .. });
            if root_call {
                // A scalar marker distinguishes an authorized call with no
                // heap roots from a callback with no registered caller.
                state
                    .builder
                    .build_call(
                        state.rt.get("pyib_gc_root_push"),
                        &[
                            state.f64_type.const_zero().into(),
                            state.i32_type.const_int(TAG_NONE, false).into(),
                        ],
                        "",
                    )
                    .map_err(builder_error)?;
                // IR values are block-local: successor uses arrive through
                // edge arguments, which the terminator includes in its uses.
                let mut live = BTreeSet::new();
                live.extend(block.term.used_values());
                live.extend(block.handler.iter().flat_map(|h| h.args.iter().copied()));
                for later in block.insts[at..].iter().rev() {
                    if let Some(dst) = later.defined_value() {
                        live.remove(&dst);
                    }
                    live.extend(later.used_values());
                }
                for id in live {
                    push_gc_root(state, lookup(&values, id, &func.name)?)?;
                }
                push_gc_slots(state, &slots)?;
                state
                    .builder
                    .build_call(state.rt.get("pyib_gc_roots_preserve"), &[], "")
                    .map_err(builder_error)?;
            }
            emit_inst(
                state,
                &mut scratch,
                func,
                inst,
                (ir::BlockId(index as u32), at),
                &region,
                &slots,
                &mut values,
                &dict_updates,
                &mut dict_indices,
                &mut iters,
                &mut ranges,
                &mut argparsers,
                &mut csv_delimiters,
                &call_loops,
                &mut enumerate_sources,
                &mut index_loops,
                &unboxed_complex,
                &mut complex_parts,
                &released_exceptions,
                origins,
                tags,
                degen,
            )?;
            // The scalar side of a comparison that branched on an array
            // operand: store its answer beside the array side's and join.
            if let Some((join, payload, tag)) = state.pending_compare_join.take() {
                if let ir::Inst::SetAttr { .. } = inst {
                    if !block_has_terminator(state) {
                        state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                    }
                    state.builder.position_at_end(join);
                }
                if let ir::Inst::Cmp { dst, .. } | ir::Inst::GetAttr { dst, .. } | ir::Inst::CallMethod { dst, .. } = inst {
                    if !block_has_terminator(state) {
                        let scalar = lookup(&values, *dst, &func.name)?;
                        state.builder.build_store(payload, scalar.payload()).map_err(builder_error)?;
                        state.builder.build_store(tag, scalar.tag()).map_err(builder_error)?;
                        state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                    }
                    state.builder.position_at_end(join);
                    let payload = state.builder.build_load(state.f64_type, payload, "untyped_cmp_merged")
                        .map_err(builder_error)?.into_float_value();
                    let tag = state.builder.build_load(state.i32_type, tag, "untyped_cmp_merged_tag")
                        .map_err(builder_error)?.into_int_value();
                    values.insert(*dst, RuntimeValue::new(payload, tag));
                }
            }
            if matches!(inst, ir::Inst::BuildMap { .. } | ir::Inst::BuildConstKeyMap { .. }
                | ir::Inst::BuildSet { .. } | ir::Inst::SetAdd { .. } | ir::Inst::SetUpdate { .. }) {
                emit_propagation_check(state, &scratch, &placeholder_instruction("CALL", 0))?;
            }
            if root_call {
                state
                    .builder
                    .build_call(
                        state.rt.get("pyib_gc_roots_restore"),
                        &[gc_mark.unwrap().into()],
                        "",
                    )
                    .map_err(builder_error)?;
            }
        }
        emit_terminator(
            state,
            &mut scratch,
            func,
            &block.term,
            &blocks,
            &phis,
            &values,
            &mut iters,
            &func.name,
            generator.as_ref().map(|(_, frame)| frame.state_ptr),
            degen,
            &region,
            &slots,
            &for_iter_call,
            &enumerate_sources,
            &mut index_loops,
        )?;

        // The pad, once the block that raises into it is complete: it hands the
        // handler what the exception table said it inherits and branches there.
        // Filled last because its arguments are this block's values, and the
        // values map is only complete now.
        if let (Some(handler), Some(pad)) = (block.handler.as_ref(), pads[index]) {
            state.builder.position_at_end(pad);
            if let Some(mark) = gc_mark {
                state
                    .builder
                    .build_call(state.rt.get("pyib_gc_roots_restore"), &[mark.into()], "")
                    .map_err(builder_error)?;
            }
            wire_edge(
                state,
                func,
                &phis,
                handler.block,
                &handler.args,
                &values,
                &mut iters,
                &func.name,
            )?;
            state
                .builder
                .build_unconditional_branch(blocks[handler.block.0 as usize])
                .map_err(builder_error)?;
        }
    }

    if !int_regions.is_empty() {
        absorb(
            &mut last_seen,
            open_region.and_then(|header| int_tagged_blocks.get_mut(&header)),
        );
    }
    // Each native loop's `entered` phi: true on an edge from outside the loop,
    // false on the tagged loop's back edges and on a replay. Read off the
    // header's uses, which are exactly its predecessors' branches -- one per
    // edge, as a phi wants.
    for (header, entered) in &int_entered {
        let inside = &int_tagged_blocks[header];
        let mut next = blocks[header.0 as usize].get_first_use();
        while let Some(edge) = next {
            next = edge.get_next_use();
            let inkwell::values::AnyValueEnum::InstructionValue(branch) = edge.get_user() else {
                continue;
            };
            let Some(from) = branch.get_parent() else {
                continue;
            };
            let outside = !inside.contains(&from) && !int_replays.contains(&from);
            entered.add_incoming(&[(
                &state.context.bool_type().const_int(outside as u64, false),
                from,
            )]);
        }
    }

    // Helpers can emit early returns for pending exceptions. Inspect the
    // completed LLVM function so none can leave a root scope or depth behind.
    if let Some(mark) = gc_mark {
        for block in function.get_basic_blocks() {
            if let Some(end) = block.get_terminator() {
                if end.get_opcode() == inkwell::values::InstructionOpcode::Return {
                    state.builder.position_before(&end);
                    state
                        .builder
                        .build_call(state.rt.get("pyib_gc_roots_restore"), &[mark.into()], "")
                        .map_err(builder_error)?;
                    if let Some(depth) = gc_depth {
                        state
                            .builder
                            .build_call(state.rt.get("pyib_gc_function_leave"), &[depth.into()], "")
                            .map_err(builder_error)?;
                    }
                }
            }
        }
    }

    Ok(())
}

/// Wire one edge's arguments into its target's phis.
///
/// The incoming block is read from the builder rather than assumed to be the
/// one this started in: emitting an instruction can split the block -- `+` on
/// unknown tags branches to choose between string concatenation and a float add
/// -- so by the time the terminator is reached, control may be leaving a
/// different block than it entered.
fn wire_edge<'ctx>(
    state: &CompilerState<'ctx>,
    func: &ir::Func,
    phis: &[Vec<(PhiValue<'ctx>, PhiValue<'ctx>)>],
    target: ir::BlockId,
    args: &[ir::ValueId],
    values: &HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    iters: &mut HashMap<ir::ValueId, IteratorSlots<'ctx>>,
    func_name: &str,
) -> Result<(), String> {
    let incoming = state
        .builder
        .get_insert_block()
        .ok_or_else(|| format!("{func_name}: no current block while wiring an edge"))?;
    let params = &func.blocks[target.0 as usize].params;
    for (index, arg) in args.iter().enumerate() {
        let (value_phi, tag_phi) = phis[target.0 as usize][index];
        let runtime = lookup(values, *arg, func_name)?;
        value_phi.add_incoming(&[(&runtime.payload(), incoming)]);
        tag_phi.add_incoming(&[(&runtime.tag(), incoming)]);
        // An iterator arriving as a parameter is the same iterator, so it keeps
        // the same slots. Without this the body would step a fresh, unwritten
        // one and loop forever.
        if let (Some(state_slots), Some(param)) = (iters.get(arg).copied(), params.get(index)) {
            iters.insert(*param, state_slots);
        }
    }
    Ok(())
}

/// The shared `(value, tag)` pointers backing a module global.
///
/// Resolved through the alias map, so `from m import LIMIT` reaches *m*'s
/// storage rather than a same-named one here. `can_emit` has already checked
/// the key exists, which is what makes the miss unreachable.
pub(crate) fn global_slot<'ctx>(
    state: &CompilerState<'ctx>,
    scratch: &UnitState<'ctx>,
    name: &str,
) -> Result<(PointerValue<'ctx>, PointerValue<'ctx>), String> {
    let key = resolve_ir_name(state, &scratch.module, name);
    state
        .module_globals
        .get(&key)
        .copied()
        .ok_or_else(|| format!("no module global '{key}' after can_emit accepted it"))
}

/// The imaginary-part slot of a global carried as two doubles, or `None` for an
/// ordinary one-slot global.
///
/// The set is the whole program's -- see `complex_globals` in `entry.rs` -- so
/// every load and store of a name gets the same answer, in whatever unit it is
/// emitted. That is the invariant the representation rests on: a slot pair is
/// only ever written as parts and only ever read as parts.
fn complex_global_slot<'ctx>(
    state: &CompilerState<'ctx>,
    scratch: &UnitState<'ctx>,
    name: &str,
) -> Option<PointerValue<'ctx>> {
    let key = resolve_ir_name(state, &scratch.module, name);
    state.complex_globals.get(&key).copied()
}

fn lookup<'ctx>(
    values: &HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    id: ir::ValueId,
    func_name: &str,
) -> Result<RuntimeValue<'ctx>, String> {
    values
        .get(&id)
        .copied()
        .ok_or_else(|| format!("{func_name}: {id} is not defined in this block"))
}

/// Candidate loop headers with no hidden live SSA values. At runtime module
/// headers require no active function frame; function headers require exactly
/// one active frame and a rooted direct module caller. The active function's
/// local slots and header parameters are spilled only when collection is due.
/// Deeper calls, callbacks without a registered caller, generator steps, and
/// a function's loops that run an optimized enumerate/zip index loop (see
/// `index_loop_blocks`) retain region-only reclamation until their suspended
/// values can be rooted.
fn safepoint_blocks(func: &ir::Func, tags: &ir::tags::TagInfo) -> BTreeSet<ir::BlockId> {
    if func.is_generator {
        return BTreeSet::new();
    }
    let headers = ir::escape::loop_headers(func);
    let Some(tainted) = index_loop_blocks(func, &headers) else {
        return BTreeSet::new();
    };
    headers
        .into_iter()
        .filter(|header| {
            live_across_is_only_parameters(func, *header)
                && loop_can_allocate(func, tags, *header)
                && loop_body_blocks(func, *header).is_disjoint(&tainted)
        })
        .collect()
}

/// The blocks of every loop, in a function, that runs an `enumerate`/`zip`
/// index loop: the index loop itself and every loop around it.
///
/// An index loop's body reads its sources straight from the call's arguments
/// rather than from its block parameters, so a function safepoint anywhere in
/// such a body would not root them. A module safepoint pushes them as extras
/// (see the caller of `emit_safepoint`) and needs no exclusion. Every other
/// value the IR keeps live across a header is a block parameter, so a loop
/// that neither contains an index loop nor sits inside one keeps its
/// safepoint. `None` asks for no safepoint at all: an index loop's `ForIter`
/// that no loop body covers is a shape this reasoning does not account for.
fn index_loop_blocks(func: &ir::Func, headers: &BTreeSet<ir::BlockId>) -> Option<BTreeSet<ir::BlockId>> {
    let mut tainted = BTreeSet::new();
    if func.is_module_body {
        return Some(tainted);
    }
    let (_, for_iter_call) = enumerate_index_loops(func);
    let drivers: Vec<ir::BlockId> = func
        .blocks
        .iter()
        .enumerate()
        .filter(|(_, block)| {
            matches!(&block.term, ir::Terminator::ForIter { iter, .. } if for_iter_call.contains_key(iter))
        })
        .map(|(index, _)| ir::BlockId(index as u32))
        .collect();
    for driver in drivers {
        let mut covered = false;
        for header in headers {
            let body = loop_body_blocks(func, *header);
            if body.contains(&driver) {
                covered = true;
                tainted.extend(body);
            }
        }
        if !covered {
            return None;
        }
    }
    Some(tainted)
}

pub(crate) fn has_function_safepoints(func: &ir::Func, tags: &ir::tags::TagInfo) -> bool {
    !safepoint_blocks(func, tags).is_empty()
}

/// The blocks a loop can run between visits to its header: the header itself,
/// up to and including the source of every back edge that lands on it.
///
/// The same `target <= source` rule `escape::loop_headers` uses, read back
/// into a set of blocks. Bodies are contiguous in offset order because Python
/// has no `goto`; a nested loop sits inside its enclosing body and is covered
/// by it.
fn loop_body_blocks(func: &ir::Func, header: ir::BlockId) -> BTreeSet<ir::BlockId> {
    let mut body = BTreeSet::new();
    for (index, block) in func.blocks.iter().enumerate() {
        let source = index as u32;
        if source < header.0 {
            continue;
        }
        if block.term.edges().iter().any(|(target, _)| *target == header) {
            for id in header.0..=source {
                body.insert(ir::BlockId(id));
            }
        }
    }
    body
}

/// Whether a loop can grow the collector's allocation counter, at an
/// allocation site in its body or inside something the body calls.
///
/// A module body's safepoint exists only to run the collector once
/// `pyib_gc_allocated` has grown past the threshold, and `collect()` is
/// reachable from nowhere else. So a loop with neither can never collect: its
/// safepoint is two opaque calls that cannot fire, and omitting it lets LLVM
/// fold, hoist and vectorise the body whole. DESIGN.md#performance finding 1.
fn loop_can_allocate(func: &ir::Func, tags: &ir::tags::TagInfo, header: ir::BlockId) -> bool {
    loop_body_blocks(func, header).iter().any(|block| {
        let block = &func.blocks[block.0 as usize];
        block
            .insts
            .iter()
            .any(|inst| inst_can_allocate(tags, inst))
            // Stepping a generator runs its body, which is a different unit and
            // may allocate there -- and the driving loop is the one place a
            // collection can run while the generator is suspended, so the
            // safepoint is what keeps the generator's own roots honest.
            || matches!(block.term, ir::Terminator::StepGen { .. })
    })
}

/// Whether an instruction can grow `pyib_gc_allocated`, directly or through a
/// call it makes. Conservative on shapes the tag lattice cannot prove:
/// anything unknown stays a may-allocate, so a safepoint survives exactly the
/// loops this cannot prove safe.
fn inst_can_allocate(tags: &ir::tags::TagInfo, inst: &ir::Inst) -> bool {
    match inst {
        // Container literals, instances, exceptions, generator frames,
        // closures and ranges all take a fresh row (or bump the counter
        // themselves, as `MakeRange` does in the runtime).
        ir::Inst::BuildSeq { .. }
        | ir::Inst::BuildConstKeyMap { .. }
        | ir::Inst::BuildMap { .. }
        | ir::Inst::BuildSet { .. }
        | ir::Inst::Construct { .. }
        | ir::Inst::MakeExc { .. }
        | ir::Inst::MakeGenerator { .. }
        | ir::Inst::MakeClosure { .. }
        | ir::Inst::MakeRange { .. }
        // A complex constant is a row in the complex table -- the same
        // allocation a `MakeRange` is, one column wider.
        | ir::Inst::Const { value: ir::Const::Complex(..), .. }
        | ir::Inst::Const { value: ir::Const::BigInt(_), .. }
        | ir::Inst::Const { value: ir::Const::Tuple(_), .. }
        | ir::Inst::FormatValue { .. }
        | ir::Inst::BuildString { .. }
        | ir::Inst::Slice { .. }
        // A view is a fresh descriptor row.
        | ir::Inst::IndexTuple { .. }
        // `raise ValueError` with no call constructs an instance at the site.
        | ir::Inst::Raise { .. }
        // A call to anything but a proved-non-allocating builtin may allocate
        // inside the callee.
        | ir::Inst::CallSuper { .. }
        | ir::Inst::CallStatic { .. }
        | ir::Inst::CallValue { .. }
        | ir::Inst::CallMethod { .. }
        | ir::Inst::CallStar { .. }
        | ir::Inst::CallStdlib { .. } => true,
        ir::Inst::CallBuiltin { builtin: ir::Builtin::Bool, args, .. }
            if args.first().is_some_and(|arg| matches!(tags.tag(*arg),
                ir::tags::Tag::Bool | ir::tags::Tag::Int | ir::tags::Tag::Float | ir::tags::Tag::Number |
                ir::tags::Tag::Str | ir::tags::Tag::None)) => false,
        ir::Inst::CallBuiltin { builtin, .. } => builtin_can_allocate(*builtin),
        // Iterating a generator (or an enum class, whose members are
        // materialised as a list) runs another unit's body or builds a fresh
        // container, so it counts as a call that may allocate.
        ir::Inst::GetIter { iterable, .. } => matches!(
            tags.tag(*iterable),
            ir::tags::Tag::Generator | ir::tags::Tag::Class | ir::tags::Tag::Enum
        ),
        // A string subscript returns a fresh one-character string; the pointer
        // containers return the element itself.
        ir::Inst::Subscript { container, .. } => !matches!(
            tags.tag(*container),
            ir::tags::Tag::List
                | ir::tags::Tag::Tuple
                | ir::tags::Tag::Dict
                | ir::tags::Tag::Set
        ),
        // Array views/scalars and dtype text allocate at attribute reads too.
        ir::Inst::GetAttr { dst, obj, .. } => matches!(
            tags.tag(*obj), ir::tags::Tag::Array | ir::tags::Tag::NumpyDtype
        ) && matches!(tags.tag(*dst), ir::tags::Tag::Str | ir::tags::Tag::Tuple | ir::tags::Tag::Array),
        // String concatenation and set/array/complex algebra build a fresh
        // container. A result the lattice proves numeric is the one shape that
        // cannot.
        //
        // `Number` counts as numeric, and leaving it out was expensive: it is
        // the join of `Int` and `Float`, so it is what an accumulator settles
        // to -- `total = 0.0` then `total += 1.0` in a module body reads
        // `Number`, not `Float`. Without it the loop was "may allocate", kept
        // its safepoint, and the safepoint's opaque calls pinned the
        // accumulator in memory: a store and a load per iteration where a
        // register would do. Finding 1's whole mechanism, still firing on the
        // most ordinary loop there is. DESIGN.md#performance finding 14.
        ir::Inst::Bin { dst, lhs, rhs, .. } => {
            !matches!(
                tags.tag(*dst),
                ir::tags::Tag::Int
                    | ir::tags::Tag::Float
                    | ir::tags::Tag::Number
                    | ir::tags::Tag::Bool
            ) || matches!(
                tags.tag(*lhs),
                ir::tags::Tag::Str
                    | ir::tags::Tag::Set
                    | ir::tags::Tag::Array
                    | ir::tags::Tag::Complex
            ) || matches!(
                tags.tag(*rhs),
                ir::tags::Tag::Str
                    | ir::tags::Tag::Set
                    | ir::tags::Tag::Array
                    | ir::tags::Tag::Complex
            )
        }
        ir::Inst::Un { op: ir::UnOp::Neg, val, .. } => matches!(
            tags.tag(*val), ir::tags::Tag::Array | ir::tags::Tag::Complex | ir::tags::Tag::BigInt | ir::tags::Tag::Integer | ir::tags::Tag::Int | ir::tags::Tag::Number | ir::tags::Tag::Top | ir::tags::Tag::Bottom
        ),
        // An array comparison yields an array of bools.
        ir::Inst::Cmp { lhs, rhs, .. } => {
            tags.tag(*lhs) == ir::tags::Tag::Array || tags.tag(*rhs) == ir::tags::Tag::Array
        }
        _ => false,
    }
}

/// The non-negative constant an IR value is, if it is one.
///
/// Read out of the IR rather than out of the emitted LLVM constant, because two
/// places have to agree about it: the `abs` arm decides whether to emit the
/// `hypot` call at all, and the `Cmp` arm decides whether to replace it. A
/// disagreement would leave a comparison reading a value nothing produced.
fn const_threshold(func: &ir::Func, value: ir::ValueId) -> Option<f64> {
    func.blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .find_map(|inst| match inst {
            ir::Inst::Const { dst, value: ir::Const::Int(number) } if *dst == value => {
                Some(*number as f64)
            }
            ir::Inst::Const { dst, value: ir::Const::Float(number) } if *dst == value => {
                Some(*number)
            }
            _ => None,
        })
        .filter(|number| *number >= 0.0)
}

/// The complex whose magnitude `value` is, when `value` is `abs(z)` on one.
fn magnitude_of(func: &ir::Func, tags: &ir::tags::TagInfo, value: ir::ValueId) -> Option<ir::ValueId> {
    func.blocks
        .iter()
        .flat_map(|block| block.insts.iter())
        .find_map(|inst| match inst {
            ir::Inst::CallBuiltin { dst, builtin, args, .. }
                if *dst == value
                    && matches!(builtin, ir::Builtin::Abs)
                    && args.len() == 1
                    && tags.tag(args[0]) == ir::tags::Tag::Complex =>
            {
                Some(args[0])
            }
            _ => None,
        })
}

/// `abs(z) <= 2` and its three siblings, as the parts and the threshold.
///
/// `None` when this comparison is not that shape, which is every other
/// comparison in the program.
fn squared_compare(
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
    op: ir::CmpOp,
    lhs: ir::ValueId,
    rhs: ir::ValueId,
) -> Option<(ir::ValueId, f64, ir::CmpOp)> {
    if !matches!(op, ir::CmpOp::Lt | ir::CmpOp::Le | ir::CmpOp::Gt | ir::CmpOp::Ge) {
        return None;
    }
    match (magnitude_of(func, tags, lhs), magnitude_of(func, tags, rhs)) {
        (Some(z), None) => const_threshold(func, rhs).map(|limit| (z, limit, op)),
        (None, Some(z)) => const_threshold(func, lhs).map(|limit| (z, limit, op.flipped())),
        _ => None,
    }
}

/// The builtins that never allocate, so a loop calling only them stays
/// safepoint-free. Anything not listed allocates -- `str`, `sorted`,
/// `enumerate` and the rest all build a fresh object.
fn builtin_can_allocate(builtin: ir::Builtin) -> bool {
    !matches!(
        builtin,
        ir::Builtin::Len
            | ir::Builtin::Abs
            | ir::Builtin::Min
            | ir::Builtin::Max
            | ir::Builtin::Int
            | ir::Builtin::Float
            | ir::Builtin::Round
            | ir::Builtin::Pow
            | ir::Builtin::IsInstance
            | ir::Builtin::Ord
            // `next` steps a generator when its argument is one, running the
            // body -- a different unit that may allocate.
            | ir::Builtin::Exit
    )
}

/// Whether the header's parameters are the *whole* live set there.
///
/// The claim this rests on: in a module body every binding is a global, and an
/// expression cannot span a statement, so the only SSA values that cross a loop
/// header are the ones the header takes as parameters -- the iterator, and
/// whatever the loop carries. That is an argument, so it is checked rather than
/// trusted: a value defined before the header and used at or after it would be
/// live in a register the collector cannot see, and finding one drops the
/// safepoint instead of guessing.
fn live_across_is_only_parameters(func: &ir::Func, header: ir::BlockId) -> bool {
    let parameters: BTreeSet<ir::ValueId> = func.blocks[header.0 as usize]
        .params
        .iter()
        .copied()
        .collect();
    let mut defined_before: BTreeSet<ir::ValueId> = BTreeSet::new();
    for block in &func.blocks[..header.0 as usize] {
        defined_before.extend(block.params.iter().copied());
        defined_before.extend(block.insts.iter().filter_map(|inst| inst.defined_value()));
    }
    for block in &func.blocks[header.0 as usize..] {
        let used = block
            .insts
            .iter()
            .flat_map(|inst| inst.used_values())
            .chain(block.term.used_values())
            .chain(block.handler.iter().flat_map(|h| h.args.iter().copied()));
        for value in used {
            if defined_before.contains(&value) && !parameters.contains(&value) {
                return false;
            }
        }
    }
    true
}

/// Spill the live values and ask the collector whether to run.
///
/// One push per block parameter and one call, once per iteration. That is the
/// whole of the "spill only what the analysis already computed" idea: a
/// statepoint would spill every live value at every call, and this spills a
/// handful at one instruction per loop.
///
/// All of it now sits under an inlined `pyib_gc_allocated >= pyib_gc_threshold`.
/// The pushes exist only so that a collection can see what is live, so on an
/// iteration that cannot collect they are pure cost -- and `pyib_gc_safepoint`
/// on such an iteration is a call that loads, compares and resets a stack that
/// nothing pushed to. What is left in the common case is a load, a compare and
/// a branch that is not taken.
///
/// DESIGN.md#performance finding 1 names this as the weaker fallback and takes the stronger
/// one instead: drop the safepoint entirely from a loop whose body cannot
/// allocate. That is `loop_can_allocate`, and it still runs first. This is for
/// the loops it leaves behind -- the ones that *can* allocate, and so pay in
/// full on every iteration for a collection that happens on almost none.
///
/// Two facts make the guard sound. The threshold is a real variable rather than
/// a compile-time constant, so `PYIB_GC_STRESS` still collects at every
/// safepoint by pinning it at 0, and a collector that has disabled itself puts
/// it out of reach; both are collect.c's doing, and neither needs the emitted
/// test to know anything. And nothing allocates between the test and the pushes
/// -- they are adjacent in the same block -- so a counter that has not reached
/// the threshold here cannot have reached it by the time the roots would have
/// mattered.
fn emit_safepoint<'ctx>(
    state: &CompilerState<'ctx>,
    values: &HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    params: &[ir::ValueId],
    extra: &[RuntimeValue<'ctx>],
    slots: &[Slot<'ctx>],
    module: bool,
) -> Result<(), String> {
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "safepoint emitted outside a function".to_owned())?;
    let take = state.context.append_basic_block(function, "safepoint_take");
    let after = state.context.append_basic_block(function, "safepoint_after");

    let allocated = state
        .builder
        .build_load(state.i32_type, state.gc_allocated_ptr, "gc_allocated")
        .map_err(builder_error)?
        .into_int_value();
    let threshold = state
        .builder
        .build_load(state.i32_type, state.gc_threshold_ptr, "gc_threshold")
        .map_err(builder_error)?
        .into_int_value();
    // Signed: the threshold reaches INT32_MAX when the collector gives up, and
    // both operands are `int32_t` in the runtime.
    let due = state
        .builder
        .build_int_compare(inkwell::IntPredicate::SGE, allocated, threshold, "gc_due")
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(due, take, after)
        .map_err(builder_error)?;
    state.builder.position_at_end(take);
    if state.function_gc {
        let allowed = state
            .builder
            .build_call(
                state.rt.get("pyib_gc_can_collect"),
                &[state
                    .context
                    .bool_type()
                    .const_int(u64::from(module), false)
                    .into()],
                "gc_allowed",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .unwrap_basic()
            .into_int_value();
        let rooted = state
            .context
            .append_basic_block(function, "safepoint_rooted");
        state
            .builder
            .build_conditional_branch(allowed, rooted, after)
            .map_err(builder_error)?;
        state.builder.position_at_end(rooted);
    }
    if !module {
        push_gc_slots(state, slots)?;
    }

    for param in params {
        let Some(value) = values.get(param) else {
            continue;
        };
        state
            .builder
            .build_call(
                state.rt.get("pyib_gc_root_push"),
                &[value.payload().into(), value.tag().into()],
                "",
            )
            .map_err(builder_error)?;
    }
    // An index loop's `zip` sources are read by the *body* without being the
    // iterator itself, so the params above do not root them: the second source
    // of a zip would be collected while the loop still reads it. The first
    // source is the iterator and is already among the params; a second push of
    // it is harmless.
    for value in extra {
        state
            .builder
            .build_call(
                state.rt.get("pyib_gc_root_push"),
                &[value.payload().into(), value.tag().into()],
                "",
            )
            .map_err(builder_error)?;
    }
    state
        .builder
        .build_call(state.rt.get("pyib_gc_safepoint"), &[], "")
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after)
        .map_err(builder_error)?;
    // The caller goes on emitting the loop body here, so the builder has to
    // leave on the join rather than inside the branch it just filled.
    state.builder.position_at_end(after);
    Ok(())
}

fn push_gc_root<'ctx>(
    state: &CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    if value
        .tag()
        .get_zero_extended_constant()
        .is_some_and(|tag| matches!(tag, TAG_FLOAT | TAG_INT | TAG_BOOL | TAG_NONE))
    {
        return Ok(());
    }
    state
        .builder
        .build_call(
            state.rt.get("pyib_gc_root_push"),
            &[value.payload().into(), value.tag().into()],
            "",
        )
        .map_err(builder_error)?;
    Ok(())
}

fn push_gc_slots<'ctx>(state: &CompilerState<'ctx>, slots: &[Slot<'ctx>]) -> Result<(), String> {
    for slot in slots {
        let value = state
            .builder
            .build_load(state.f64_type, slot.value, "gc_local_value")
            .map_err(builder_error)?
            .into_float_value();
        let tag = state
            .builder
            .build_load(state.i32_type, slot.tag, "gc_local_tag")
            .map_err(builder_error)?
            .into_int_value();
        push_gc_root(state, RuntimeValue::new(value, tag))?;
    }
    Ok(())
}

/// Open a region for this frame, and work out which allocations it owns.
///
/// The set comes from `escape::analyse`: an allocation with no way out of the
/// frame is one the region may free at `Return`. Everything else -- returned,
/// stored into a global or into something the caller owns, passed to a call,
/// captured by a generator -- is simply not tracked, so the runtime never sees
/// it. The conservative direction is *not tracking*, which leaks exactly as
/// today.
fn frame_region<'ctx>(
    state: &CompilerState<'ctx>,
    func: &ir::Func,
    tags: &ir::tags::TagInfo,
    receivers: &ir::escape::Receivers,
    fresh: &ir::escape::Fresh,
    module: &str,
) -> Result<FrameRegion<'ctx>, String> {
    if func.is_generator || func.is_module_body {
        return Ok(FrameRegion {
            mark: None,
            temporaries: Default::default(),
            reclaimed_locals: Default::default(),
            loop_marks: HashMap::new(),
            deep_owned: Default::default(),
        });
    }
    let sites = ir::escape::analyse(func, tags, receivers);
    // Locals whose previous occupant dies at every rebind. These are freed at
    // the store rather than by any region -- see `release_before_rebind`.
    let reclaimed_locals =
        ir::escape::rebind_reclaimable_locals(func, tags, receivers, fresh, &state.symbols, module);
    // An allocation that a reclaimed local takes ownership of must *not* also be
    // a region temporary, or it would be released twice: once at the rebind and
    // again when the frame rolls back. The second release would land on a row
    // the first one freed and something else has since been given, which is a
    // live instance freed -- the one way this optimisation could corrupt rather
    // than leak. One owner per value, and the rebind is the earlier one.
    let owned_by_a_local: std::collections::BTreeSet<ir::ValueId> = func
        .blocks
        .iter()
        .flat_map(|block| &block.insts)
        .filter_map(|inst| match inst {
            ir::Inst::StoreLocal { local, val } if reclaimed_locals.contains(local) => Some(*val),
            _ => None,
        })
        .collect();
    // One log serves both region kinds, which is what keeps the runtime from
    // needing to know they exist -- but only if everything appended during an
    // iteration is safe for that iteration's exit to free. So an allocation
    // that outlives its loop and not its frame is *not tracked at all*: it
    // leaks exactly as it does today rather than being freed early. Two sites
    // in the whole test corpus and none in platformdirs, against the
    // alternative of a second log threaded through every entry point.
    let temporaries: std::collections::BTreeSet<ir::ValueId> = sites
        .iter()
        .filter(|site| match site.in_loop {
            true => site.escapes_loop.is_none(),
            false => site.escapes_frame.is_none(),
        })
        .map(|site| site.value)
        .filter(|value| !owned_by_a_local.contains(value))
        .collect();
    if temporaries.is_empty() && reclaimed_locals.is_empty() {
        // Nothing to free, so nothing to open. Keeps a call out of every
        // function that merely does arithmetic.
        return Ok(FrameRegion {
            mark: None,
            temporaries,
            reclaimed_locals,
            loop_marks: HashMap::new(),
            deep_owned: Default::default(),
        });
    }
    // A slot per loop that actually has something to reclaim; a loop whose
    // allocations all escape it gets no per-iteration calls.
    let mut loop_marks = HashMap::new();
    let reclaiming_loops: std::collections::BTreeSet<ir::BlockId> = sites
        .iter()
        .filter(|site| site.in_loop && site.escapes_loop.is_none())
        .filter_map(|site| ir::escape::enclosing_loop_header(func, site.block))
        .collect();
    for header in reclaiming_loops {
        let slot = entry_alloca(state, state.i32_type, "loop_mark_slot")?;
        state
            .builder
            .build_store(slot, state.i32_type.const_all_ones())
            .map_err(builder_error)?;
        loop_marks.insert(header, slot);
    }
    // A function with reclaimed locals and no temporaries needs no region at
    // all: a rebind release is a call at a store, with nothing logged and
    // nothing to roll back.
    let mark = match temporaries.is_empty() {
        true => None,
        false => Some(
            state
                .builder
                .build_call(state.rt.get("pyib_region_enter"), &[], "region_mark")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_region_enter returned void".to_owned())?
                .into_int_value(),
        ),
    };
    // Of those temporaries, the ones whose elements go with them. Asked after
    // the set is known, and intersected with it: a container the region does
    // not free at all has nothing to free deeply either.
    let deep_owned: std::collections::BTreeSet<ir::ValueId> =
        ir::escape::deep_owned(func, tags, receivers)
            .into_iter()
            .filter(|value| temporaries.contains(value))
            .collect();
    Ok(FrameRegion {
        mark,
        temporaries,
        reclaimed_locals,
        loop_marks,
        deep_owned,
    })
}

/// This frame's region: where it started, and which allocations belong to it.
///
/// DESIGN.md#memory Layer 0. `mark` is the value `pyib_region_enter` returned in the
/// entry block, which dominates every `Return`, so no alloca is needed to carry
/// it. `None` means this unit has no region at all -- see `frame_region` for
/// the two kinds that do not.
///
/// `temporaries` are the allocations the escape analysis proved nothing outside
/// the frame can reach. Only those are tracked, so the runtime frees exactly
/// what it was handed and decides nothing.
struct FrameRegion<'ctx> {
    mark: Option<inkwell::values::IntValue<'ctx>>,
    temporaries: std::collections::BTreeSet<ir::ValueId>,
    /// Locals whose previous occupant is released at every rebind, because the
    /// analysis proved the slot was that value's only name. Freed at the store
    /// and never logged, so these are outside the region system entirely --
    /// which is the point: what dies here dies mid-iteration, and a region can
    /// only free at a boundary.
    reclaimed_locals: std::collections::BTreeSet<ir::types::LocalId>,
    /// A slot per loop header holding that loop's mark, so an iteration can
    /// free what the previous one left. An alloca rather than an SSA value
    /// because the header is reached both from outside the loop and from its
    /// own back edge, and only the second of those has a previous iteration to
    /// free -- the slot starts at the sentinel `-1`, which `pyib_region_exit`
    /// ignores, so the first arrival needs no branch to skip the free.
    loop_marks: HashMap<ir::BlockId, PointerValue<'ctx>>,
    /// Of `temporaries`, the containers whose elements die with them --
    /// `escape::deep_owned`. Tracked through `pyib_region_track_deep`, which is
    /// the same log entry with one flag set.
    deep_owned: std::collections::BTreeSet<ir::ValueId>,
}

impl<'ctx> FrameRegion<'ctx> {
    /// Hand a freshly allocated value to the region, if this site is one of
    /// its temporaries.
    fn track(
        &self,
        state: &CompilerState<'ctx>,
        dst: ir::ValueId,
        value: RuntimeValue<'ctx>,
    ) -> Result<(), String> {
        if self.mark.is_none() || !self.temporaries.contains(&dst) {
            return Ok(());
        }
        // A container the analysis proved owns its elements is tracked by the
        // door that frees them too. DESIGN.md#memory's second open leak, and
        // `escape::deep_owned` is the whole of the proof -- the difference here
        // is one call.
        if self.deep_owned.contains(&dst) {
            state
                .builder
                .build_call(
                    state.rt.get("pyib_region_track_deep"),
                    &[value.payload().into()],
                    "",
                )
                .map_err(builder_error)?;
            return Ok(());
        }
        state
            .builder
            .build_call(
                state.rt.get("pyib_region_track"),
                &[value.payload().into(), value.tag().into()],
                "",
            )
            .map_err(builder_error)?;
        Ok(())
    }

    /// Release what a local holds, immediately before it is overwritten.
    ///
    /// The whole of DESIGN.md#memory's interprocedural case, and the only reclamation
    /// in the compiler that is not a region: `p = p.shifted(...)` kills the
    /// instance `p` held at the store, which is neither the end of the
    /// iteration (the loop rolls back before the store, and `p` is live across
    /// the header anyway) nor the end of the frame (400,000 iterations too
    /// late). So the free goes exactly where the death is.
    ///
    /// What makes it sound is entirely `rebind_reclaimable_locals`: the slot is
    /// the value's only name, so overwriting the slot is the last reference
    /// going away. Nothing is checked here, the same division regions keep.
    ///
    /// The slot's tag is what decides -- a local starts life zeroed, which is
    /// `TAG_FLOAT`, so the first rebind releases nothing without needing a
    /// branch to say so.
    fn release_before_rebind(
        &self,
        state: &CompilerState<'ctx>,
        local: ir::types::LocalId,
        slot: &Slot<'ctx>,
    ) -> Result<(), String> {
        if !self.reclaimed_locals.contains(&local) {
            return Ok(());
        }
        self.release_slot(state, slot)
    }

    /// Release whatever a slot currently holds.
    ///
    /// Shared by the rebind and by the frame's exit, which are the two moments
    /// a reclaimed local's occupant dies: overwritten, or gone with the frame.
    fn release_slot(&self, state: &CompilerState<'ctx>, slot: &Slot<'ctx>) -> Result<(), String> {
        let previous = state
            .builder
            .build_load(state.f64_type, slot.value, "dead_value")
            .map_err(builder_error)?
            .into_float_value();
        let tag = state
            .builder
            .build_load(state.i32_type, slot.tag, "dead_value_tag")
            .map_err(builder_error)?
            .into_int_value();
        state
            .builder
            .build_call(
                state.rt.get("pyib_release_value"),
                &[previous.into(), tag.into()],
                "",
            )
            .map_err(builder_error)?;
        Ok(())
    }

    /// Hand a freshly constructed instance to the region.
    ///
    /// An instance is two things: a row in the object table holding its class
    /// and the id of its storage, and that storage -- a row in the slots table,
    /// `count` values and `count` tags. Both come back now, because both tables
    /// are the runtime's: `pyib_object_release` releases the storage and then
    /// puts the row on the object free list.
    ///
    /// This used to track the *storage* id under a negative pseudo-kind, and
    /// leave the row behind. That was not a choice about what was worth freeing
    /// -- it was that the object table belonged to the generated module, so
    /// `regions.c` could not name it. The row was 12 bytes an instance that
    /// nothing ever reclaimed.
    fn track_instance(
        &self,
        state: &mut CompilerState<'ctx>,
        _scratch: &UnitState<'ctx>,
        dst: ir::ValueId,
        object: RuntimeValue<'ctx>,
    ) -> Result<(), String> {
        if self.mark.is_none() || !self.temporaries.contains(&dst) {
            return Ok(());
        }
        state
            .builder
            .build_call(
                state.rt.get("pyib_region_track"),
                &[object.payload().into(), object.tag().into()],
                "",
            )
            .map_err(builder_error)?;
        Ok(())
    }

    /// Start an iteration: free what the previous one allocated, then mark
    /// where this one begins.
    ///
    /// Emitted at the top of a loop header, which is the one place that runs
    /// exactly once per iteration *and* dominates the whole body. Freeing on
    /// the way in rather than on the way out is what avoids splitting every
    /// edge that leaves the loop -- a `break` and the exhausted edge would each
    /// need their own exit otherwise. The cost is that the last iteration's
    /// temporaries outlive the loop; they are freed with the frame instead.
    fn begin_iteration(
        &self,
        state: &CompilerState<'ctx>,
        header: ir::BlockId,
    ) -> Result<(), String> {
        let Some(slot) = self.loop_marks.get(&header) else {
            return Ok(());
        };
        let previous = state
            .builder
            .build_load(state.i32_type, *slot, "loop_mark")
            .map_err(builder_error)?
            .into_int_value();
        state
            .builder
            .build_call(state.rt.get("pyib_region_exit"), &[previous.into()], "")
            .map_err(builder_error)?;
        let mark = state
            .builder
            .build_call(state.rt.get("pyib_region_enter"), &[], "loop_region")
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_region_enter returned void".to_owned())?
            .into_int_value();
        state.builder.build_store(*slot, mark).map_err(builder_error)?;
        Ok(())
    }

    /// Free everything the frame allocated and did not let out. Emitted before
    /// a `Return`; a frame left by an exception simply does not reach one, and
    /// leaks its region rather than unbalancing anyone else's.
    ///
    /// A reclaimed local's *last* occupant is freed here rather than by the
    /// region, because the region does not own it -- the rebind release does,
    /// and the last one never gets rebound. Without this the shape that only
    /// ever stores the local once per call leaks every instance it builds,
    /// which is precisely what the `object_in_call` ratchet caught: 1.5 B/iter
    /// became 21.8 the moment these values stopped being region temporaries.
    ///
    /// Releasing at the return is sound for exactly the reason the rebind is:
    /// the slot was the value's only name, and `uses_are_reads_only` refused
    /// the local outright if anything returned it or passed it along an edge.
    fn exit(&self, state: &CompilerState<'ctx>, slots: &[Slot<'ctx>]) -> Result<(), String> {
        for local in &self.reclaimed_locals {
            self.release_slot(state, &slots[local.0 as usize])?;
        }
        let Some(mark) = self.mark else {
            return Ok(());
        };
        state
            .builder
            .build_call(state.rt.get("pyib_region_exit"), &[mark.into()], "")
            .map_err(builder_error)?;
        Ok(())
    }
}

fn emit_inst<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    func: &ir::Func,
    inst: &ir::Inst,
    // Where this instruction sits, which `released_exceptions` names its sites
    // by: an `ExcHandled` is a program point rather than a value.
    (block_id, inst_index): (ir::BlockId, usize),
    region: &FrameRegion<'ctx>,
    slots: &[Slot<'ctx>],
    values: &mut HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    dict_updates: &HashMap<usize, ir::ValueId>,
    dict_indices: &mut HashMap<ir::ValueId, IntValue<'ctx>>,
    iters: &mut HashMap<ir::ValueId, IteratorSlots<'ctx>>,
    ranges: &mut HashMap<ir::ValueId, (FloatValue<'ctx>, FloatValue<'ctx>, FloatValue<'ctx>)>,
    // The parser ids minted while emitting, keyed by the value that built each
    // one. A use finds its entry through `origins`, which is what carries the id
    // across a block edge and through a global -- the payload cannot, being a
    // memory read by then.
    argparsers: &mut HashMap<ir::ValueId, usize>,
    csv_delimiters: &mut HashMap<ir::ValueId, u64>,
    // The index-loop rewrite's state: which `enumerate`/`zip` calls the
    // pre-scan proved are consumed directly by an unpacking `for`, and the
    // source lists each call will iterate. See `enumerate_index_loops`.
    call_loops: &HashMap<ir::ValueId, Vec<ir::ValueId>>,
    enumerate_sources: &mut HashMap<ir::ValueId, Vec<RuntimeValue<'ctx>>>,
    index_loops: &mut HashMap<ir::ValueId, (FloatValue<'ctx>, Vec<RuntimeValue<'ctx>>)>,
    // The complex values the pre-scan proved need no row, and the `(re, im)`
    // pairs standing in for them. See `unboxed_complexes`.
    unboxed_complex: &HashSet<ir::ValueId>,
    complex_parts: &mut HashMap<ir::ValueId, (FloatValue<'ctx>, FloatValue<'ctx>)>,
    // The `ExcHandled` sites where the exception being handled may be released
    // -- see `escape::handled_exceptions`.
    released_exceptions: &std::collections::BTreeSet<(ir::BlockId, usize)>,
    origins: &ir::origin::Origins,
    tags: &ir::tags::TagInfo,
    degen: Option<&ir::degen::Degen>,
) -> Result<(), String> {
    match inst {
        // The value the step that resumed this generator delivered. The pair is
        // a module global rather than a frame slot because it belongs to the
        // *step*, not to the generator: it is written immediately before the
        // call and read as the first thing the resume block does, so no second
        // generator can run in between.
        ir::Inst::SentValue { dst } => {
            let value = state
                .builder
                .build_load(state.f64_type, state.gen_sent_value_ptr, "gen_sent_value")
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_load(state.i32_type, state.gen_sent_tag_ptr, "gen_sent_tag")
                .map_err(builder_error)?
                .into_int_value();
            values.insert(*dst, RuntimeValue::new(value, tag));
        }
        // `yield from`'s own send: the value the delegating step passes down,
        // written where the step that reads it will find it.
        ir::Inst::SetSent { val } => {
            let value = lookup(values, *val, &func.name)?;
            state
                .builder
                .build_store(state.gen_sent_value_ptr, value.payload())
                .map_err(builder_error)?;
            state
                .builder
                .build_store(state.gen_sent_tag_ptr, value.tag())
                .map_err(builder_error)?;
        }
        ir::Inst::Const { dst, value } => {
            // A complex constant is a row like any other value -- unless the
            // pre-scan proved nothing wants the row, in which case it is two
            // literals and no table traffic at all.
            if let (ir::Const::Complex(re, im), true) = (value, unboxed_complex.contains(dst)) {
                complex_parts.insert(
                    *dst,
                    (
                        state.f64_type.const_float(*re),
                        state.f64_type.const_float(*im),
                    ),
                );
                return Ok(());
            }
            let runtime = emit_const(state, scratch, value)?;
            // A constant tuple is the one constant that allocates -- see
            // `emit_const`, which builds it row and all. Nothing else here is
            // ever in the region's set, so this call costs nothing for them.
            region.track(state, *dst, runtime)?;
            values.insert(*dst, runtime);
        }
        ir::Inst::LoadLocal { dst, local } => {
            let slot = &slots[local.0 as usize];
            let value = state
                .builder
                .build_load(state.f64_type, slot.value, "ir_load")
                .map_err(builder_error)?
                .into_float_value();
            // A tag the lattice proved is a constant, so every tag test on
            // the value folds: `i + j` on two `Int` parameters is the small-int
            // arithmetic alone, not a dispatch that first asks whether they are
            // ints. The slot still holds the same tag; this only says so.
            let proven = slot.tag_from_lattice.then(|| proven_runtime_tag(tags.tag(*dst))).flatten();
            let tag = match proven {
                Some(known) => tag_const(state, known),
                None => state
                    .builder
                    .build_load(state.i32_type, slot.tag, "ir_load_tag")
                    .map_err(builder_error)?
                    .into_int_value(),
            };
            values.insert(*dst, RuntimeValue::new(value, tag));
        }
        ir::Inst::LoadGlobal { dst, name } => {
            let (value_ptr, tag_ptr) = global_slot(state, scratch, name)?;
            // A two-slot global reads back as the two doubles it was stored as:
            // no table row is touched, and with the pre-scan's blessing no row
            // is built either. `complex_parts_globals` is what makes the second
            // half of `deliver_complex` unreachable for one of these -- a name
            // with a reader that wants the row is not two-slot in the first
            // place -- so this really is the end of the table traffic rather
            // than a move of it.
            if let Some(im_ptr) = complex_global_slot(state, scratch, name) {
                let re = state
                    .builder
                    .build_load(state.f64_type, value_ptr, "ir_load_global_re")
                    .map_err(builder_error)?
                    .into_float_value();
                let im = state
                    .builder
                    .build_load(state.f64_type, im_ptr, "ir_load_global_im")
                    .map_err(builder_error)?
                    .into_float_value();
                return deliver_complex(
                    state,
                    *dst,
                    (re, im),
                    unboxed_complex,
                    complex_parts,
                    values,
                    region,
                );
            }
            let value = state
                .builder
                .build_load(state.f64_type, value_ptr, "ir_load_global")
                .map_err(builder_error)?
                .into_float_value();
            let tag = state
                .builder
                .build_load(state.i32_type, tag_ptr, "ir_load_global_tag")
                .map_err(builder_error)?
                .into_int_value();
            values.insert(*dst, RuntimeValue::new(value, tag));
        }
        ir::Inst::CheckBound { val, name } => {
            let local = name.strip_prefix(ir::lower::UNBOUND_LOCAL_PREFIX);
            let value = lookup(values, *val, &func.name)?;
            let unbound = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
                value.tag(), tag_const(state, TAG_UNSET), "binding_unbound").map_err(builder_error)?;
            let (exception, message) = match local {
                Some(local) => ("UnboundLocalError", ir::lower::unbound_local_message(local)),
                None => {
                    let bare = name.rsplit(':').next().unwrap_or(name);
                    ("NameError", format!("name '{bare}' is not defined"))
                }
            };
            let code = state.exc_classes.builtin_code(exception)
                .ok_or_else(|| format!("missing native {exception}"))?;
            if state.uses_exceptions {
                emit_condition_error_check(state, scratch, &placeholder_instruction("LOAD_GLOBAL", 0),
                    unbound, code, &message)?;
            } else {
                // Nothing can catch it: end as CPython's uncaught exception
                // does, with its last traceback line and status 1.
                let function = state.builder.get_insert_block().and_then(|block| block.get_parent())
                    .ok_or("no function for an unbound check")?;
                let raise = state.context.append_basic_block(function, "unbound_exit");
                let ok = state.context.append_basic_block(function, "bound");
                state.builder.build_conditional_branch(unbound, raise, ok).map_err(builder_error)?;
                state.builder.position_at_end(raise);
                emit_trap(state, &format!("{exception}: {message}"))?;
                state.builder.position_at_end(ok);
            }
        }
        // The function value a `def` produces: its compile-time index under
        // `TAG_FUNCTION`, so a later `CallValue` on it runs the right body.
        // `func` is already the qualified name the index is keyed on. A
        // generator or a class body has no index -- the former is called by
        // name and never read as a value, the latter is consumed by the class
        // creation -- so those keep the placeholder the emitter pushed.
        ir::Inst::MakeFunction { dst, func: qualname, defaults, kwdefaults } => {
            if defaults.is_some() || kwdefaults.is_some() {
                let positional = match defaults {
                    Some(value) => lookup(values, *value, &func.name)?,
                    None => emit_build_tuple_value(state, scratch, &[])?,
                };
                let keyword = match kwdefaults {
                    Some(value) => lookup(values, *value, &func.name)?,
                    None => RuntimeValue::new(allocate_dict(state, scratch)?, tag_const(state, TAG_DICT)),
                };
                let bundle = emit_build_tuple_value(state, scratch, &[positional, keyword])?;
                let index = *state.default_indices.get(qualname)
                    .ok_or_else(|| format!("'{qualname}' has no defaults index"))?;
                let slot = unsafe { state.builder.build_in_bounds_gep(state.f64_type,
                    state.fn_defaults_ptr, &[state.i32_type.const_int(index, false)], "fn_defaults_slot") }
                    .map_err(builder_error)?;
                state.builder.build_store(slot, bundle.payload()).map_err(builder_error)?;
            }
            match state.function_indices.get(qualname).copied() {
                Some(index) => {
                    // The defaults tuple the `def` built goes into the
                    // function-defaults table, one slot per function index.
                    // The collector marks the table as a root, so the tuple --
                    // and whatever it names -- lives as long as the program,
                    // which is CPython's rule: defaults are evaluated once, at
                    // the definition, and every defaulted call reads that value.
                    values.insert(
                        *dst,
                        RuntimeValue::new(
                            state.f64_type.const_float(index as f64),
                            tag_const(state, TAG_FUNCTION),
                        ),
                    );
                }
                None => {
                    // Generators are called by name, so their value remains a
                    // placeholder. Their defaults were stored above using the
                    // independent defaults index shared with plain functions.
                    values.insert(
                        *dst,
                        RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_FLOAT)),
                    );
                }
            };
        }
        // A closure: the same compile-time index a `MakeFunction` produces,
        // with the captured cells behind it in one list. `[index, cell, ...]`
        // rather than a table row of its own, because a list is already
        // collected, already reclaimed and already carries a generation -- see
        // `TAG_CLOSURE` in types.rs for the whole of the argument.
        ir::Inst::MakeClosure { dst, func: qualname, cells } => {
            let Some(index) = state.function_indices.get(qualname).copied() else {
                return Err(format!("'{qualname}' is a closure with no function index"));
            };
            let closure = RuntimeValue::new(
                allocate_list(state, scratch)?,
                tag_const(state, TAG_CLOSURE),
            );
            let head = RuntimeValue::new(
                state.f64_type.const_float(index as f64),
                tag_const(state, TAG_INT),
            );
            emit_list_append_value(state, scratch, closure, head)?;
            let captured = lookup(values, *cells, &func.name)?;
            emit_list_extend_method(state, scratch, closure, captured)?;
            // Tracked like any other allocation this frame made: it is a list,
            // so the region frees it and the collector walks it -- and walking
            // it is what keeps a captured value alive for exactly as long as
            // the closure is.
            region.track(state, *dst, closure)?;
            values.insert(*dst, closure);
        }
        // The closure this unit was called through, read from the global the
        // call site wrote. First instruction of the body, so nothing can have
        // overwritten it yet.
        ir::Inst::BindClosure { dst } => {
            let closure = state
                .builder
                .build_load(state.f64_type, state.current_closure_ptr, "bound_closure")
                .map_err(builder_error)?
                .into_float_value();
            values.insert(
                *dst,
                RuntimeValue::new(closure, tag_const(state, TAG_TUPLE)),
            );
        }
        ir::Inst::GetAttr { dst, obj, name } => {
            // A complex the emitter is carrying unboxed: the part is the part,
            // with no row to read it out of and none to look up.
            if let Some((re, im)) = complex_parts.get(obj).copied() {
                let part = match name.as_str() {
                    "real" => re,
                    "imag" => im,
                    other => return Err(format!("a complex has no attribute '{other}'")),
                };
                values.insert(*dst, RuntimeValue::new(part, tag_const(state, TAG_FLOAT)));
                return Ok(());
            }
            let receiver = lookup(values, *obj, &func.name)?;
            // An attribute set on a function somewhere (`wrapper.calls = 0`)
            // read off a value of unknown type: a function or closure reads the
            // function-attribute table, anything else the paths below.
            let function_tagged = matches!(tags.tag(*obj), ir::tags::Tag::Function | ir::tags::Tag::Closure);
            if (function_tagged || matches!(tags.tag(*obj), ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                && state.runtime_method_names.contains(name.as_str()))
                && state.pending_compare_join.is_none()
            {
                // The name is built inside the function arm only: built before
                // the branch, every instance attribute read allocated a str.
                let read = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| {
                    let name_value = emit_static_str(state, name)?;
                    emit_protocol_tagged(state, unit, "pyib_function_attr_get",
                        &[receiver.payload().into(), receiver.tag().into(), name_value.into()])
                };
                if !state.uses_objects() || function_tagged {
                    let result = read(state, scratch)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                    .ok_or("attribute load outside a function")?;
                let function_bb = state.context.append_basic_block(function, "function_attr_read");
                let rest_bb = state.context.append_basic_block(function, "instance_attr_read");
                let is_function = emit_tag_in(state, receiver.tag(), &[TAG_FUNCTION, TAG_CLOSURE])?;
                state.builder.build_conditional_branch(is_function, function_bb, rest_bb).map_err(builder_error)?;
                state.builder.position_at_end(function_bb);
                let result = read(state, scratch)?;
                let payload = entry_alloca(state, state.f64_type, "function_attr_payload")?;
                let tag = entry_alloca(state, state.i32_type, "function_attr_tag")?;
                state.builder.build_store(payload, result.payload()).map_err(builder_error)?;
                state.builder.build_store(tag, result.tag()).map_err(builder_error)?;
                let join = state.context.append_basic_block(function, "attr_read_join");
                state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                state.pending_compare_join = Some((join, payload, tag));
                state.builder.position_at_end(rest_bb);
            }
            if native_class_attribute(state, tags.tag(*obj), name) {
                emit_ensure_local_receiver(state, scratch, receiver)?;
                let payload = state.builder.build_call(state.rt.get("pyib_instance_class"),
                    &[receiver.payload().into(), receiver.tag().into()], "instance_class").map_err(builder_error)?
                    .try_as_basic_value().basic().ok_or_else(|| "pyib_instance_class returned void".to_owned())?.into_float_value();
                values.insert(*dst, RuntimeValue::new(payload, tag_const(state, TAG_CLASS)));
                return Ok(());
            }
            if tags.tag(*obj) == ir::tags::Tag::Class && name == "__name__" {
                let result = emit_native_class_name(state, receiver)?;
                values.insert(*dst, result);
                return Ok(());
            }
            if tags.tag(*obj) == ir::tags::Tag::Tuple ||
                matches!(tags.tag(*obj), ir::tags::Tag::Top | ir::tags::Tag::Bottom) && has_namedtuple_field(state, name) {
                let result = if state.is_property_name(name) {
                    emit_property_load(state, scratch, &placeholder_instruction("LOAD_ATTR", 0), name, receiver)?;
                    pop_value(state, scratch)?
                } else {
                    emit_namedtuple_attribute(state, scratch, name, receiver)?
                };
                values.insert(*dst, result);
                return Ok(());
            }
            // An exception carries `args` and `__cause__` in the exception
            // tables rather than in an attribute storage, and the emitter routes
            // them off exactly this tag. Sending them to the instance path
            // instead finds no slot and traps -- which is what `e.__cause__` did
            // before this arm existed.
            if tags.tag(*obj) == ir::tags::Tag::Exception {
                let instruction = placeholder_instruction("LOAD_ATTR", 0);
                let value = emit_exception_attribute(state, &instruction, name, receiver)?;
                values.insert(*dst, value);
                return Ok(());
            }
            // An array's attributes are shape metadata rather than storage:
            // `a.ndim` is a column of the array table, and `a.shape` is a tuple
            // built on the spot. Routed off the tag like the exception arm
            // above, and for the same reason -- the instance path would index
            // the object tables with an array id.
            if tags.tag(*obj) == ir::tags::Tag::NumpyDtype {
                let value = emit_numpy_dtype_attribute(state, name, receiver)?;
                values.insert(*dst, value);
                return Ok(());
            }
            if tags.tag(*obj) == ir::tags::Tag::Array {
                let value = emit_array_attribute(state, scratch, name, receiver)?;
                values.insert(*dst, value);
                return Ok(());
            }
            // A complex's attributes are its two parts, read out of the row.
            // `z.real` is a float however integral it looks -- the `.0` CPython
            // shows is real.
            if tags.tag(*obj) == ir::tags::Tag::Complex {
                let helper = match name.as_str() {
                    "real" => "pyib_complex_real",
                    "imag" => "pyib_complex_imag",
                    other => return Err(format!("a complex has no attribute '{other}'")),
                };
                let part = state
                    .builder
                    .build_call(
                        state.rt.get(helper),
                        &[receiver.payload().into()],
                        "complex_part",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| format!("{helper} returned void"))?
                    .into_float_value();
                values.insert(*dst, RuntimeValue::new(part, tag_const(state, TAG_FLOAT)));
                return Ok(());
            }
            // A `@property` is a method body wearing an attribute's clothes, so
            // it is dispatched over the classes implementing it and called.
            // `emit_property_load` pushes, so the result comes back off the
            // scratch stack.
            if tags.tag(*obj) == ir::tags::Tag::BuiltinType {
                let attribute = builtin_type_attribute(name).ok_or_else(|| format!("unsupported built-in type attribute '{name}'"))?;
                let result = emit_builtin_type_attribute(state, receiver, attribute)?;
                values.insert(*dst, result);
                return Ok(());
            }
            if state.is_property_name(name) {
                let instruction = placeholder_instruction("LOAD_ATTR", 0);
                let property = |state: &mut CompilerState<'ctx>, scratch: &mut UnitState<'ctx>| {
                    emit_property_load(state, scratch, &instruction, name, receiver)?;
                    pop_value(state, scratch)
                };
                // `self.data.shape` in a class that defines its own `shape`
                // property: the untyped receiver may be the ndarray it wraps,
                // which answers from its own metadata.
                let result = if untyped_array_attribute(state, tags.tag(*obj), name) {
                    emit_untyped_array_attribute(state, scratch, name, receiver, property)?
                } else {
                    property(state, scratch)?
                };
                values.insert(*dst, result);
                return Ok(());
            }
            // Stage 0/1 of `DESIGN.md#enums` — `class C: RED = 1` then `C.RED`, or
            // `class Color(Enum): RED = 1` then `Color.RED`. The receiver is
            // `Tag::Class` (a `ClassRef` value). For a plain class the member is a
            // `class_const`; for an `Enum` it is a packed `TAG_ENUM` value.
            // `Top`/`Bottom` must also be considered — a class loaded from a
            // module global is `Top` until the global fixpoint settles (DESIGN.md#enums
            // Stage 0 checklist, item 3).
            if matches!(
                tags.tag(*obj),
                ir::tags::Tag::Class | ir::tags::Tag::Top | ir::tags::Tag::Bottom
            ) {
                // `Color.__members__` (DESIGN.md#enums Stage 2): every member and alias
                // name in class-body order, as a fresh list of strings.
                if name == "__members__" {
                    if let Some(enum_cls) =
                        enum_receiver_class(state, func, *obj)
                    {
                        let result = emit_enum_names_list(state, &enum_cls)?;
                        values.insert(*dst, result);
                        return Ok(());
                    }
                }
                if state.has_enum_member(name) {
                    // Find the specific enum class for this `ClassRef` ValueId.
                    let mut packed_opt = None;
                    for block in &func.blocks {
                        for inst in &block.insts {
                            if let ir::Inst::ClassRef { dst, name: cls } = inst {
                                if *dst == *obj {
                                    // `ClassRef` carries the bare class name (`Color`),
                                    // while `state.classes` is keyed by qualified
                                    // (`__main__:Color`). Resolve via the
                                    // `Symbols` table so `enum_member_packed` sees
                                    // the key it expects (`src/compiler/entry.rs`
                                    // builds `Symbols` from `classes.keys()`).
                                    let module = func
                                        .name
                                        .split_once(':')
                                        .map(|(m, _)| m)
                                        .unwrap_or("__main__");
                                    let qualified = state.symbols.resolve(module, cls);
                                    // `resolve` returns the original bare name when
                                    // it cannot resolve (e.g. a class from another
                                    // module not in `Symbols`); fall back to the
                                    // module-qualified form, which is what
                                    // `collect_classes` used (`qualify`).
                                    let qualified = if state.classes.contains_key(&qualified) {
                                        qualified
                                    } else {
                                        format!("{module}:{cls}")
                                    };
                                    if let Some(packed) = state.enum_member_packed(&qualified, name) {
                                        packed_opt = Some(packed);
                                        break;
                                    }
                                    // Last try: bare name directly (defensive; the
                                    // map is keyed qualified, but a synthetic enum
                                    // test could use a bare key).
                                    if let Some(packed) = state.enum_member_packed(cls, name) {
                                        packed_opt = Some(packed);
                                        break;
                                    }
                                }
                            }
                        }
                        if packed_opt.is_some() {
                            break;
                        }
                    }
                    // `Top`/`Bottom`: the receiver is not a `ClassRef` but a
                    // `LoadGlobal` of the class. Fall back to a unique enum
                    // member, which is what `can_emit` allowed. If the member
                    // is not unique, we cannot resolve it statically and must
                    // let the object path trap (it will be refused at runtime
                    // via the class-const table miss).
                    if packed_opt.is_none()
                        && matches!(
                            tags.tag(*obj),
                            ir::tags::Tag::Top | ir::tags::Tag::Bottom
                        )
                    {
                        let mut found: Option<String> = None;
                        let mut count = 0;
                        for (cls_name, info) in &state.classes {
                            if info.enum_kind.is_some()
                                && (info.enum_members.iter().any(|m| m.name.as_str() == name.as_str())
                                    || info.enum_aliases.contains_key(name))
                            {
                                found = Some(cls_name.clone());
                                count += 1;
                                if count > 1 {
                                    break;
                                }
                            }
                        }
                        if count == 1 {
                            if let Some(cls) = found {
                                packed_opt = state.enum_member_packed(&cls, name);
                            }
                        }
                    }
                    if let Some(packed) = packed_opt {
                        let payload = state.f64_type.const_float(packed as f64);
                        let tag = tag_const(state, TAG_ENUM);
                        let result = RuntimeValue::new(payload, tag);
                        values.insert(*dst, result);
                        return Ok(());
                    }
                }
                if state.has_class_const(name) || name == "__name__" {
                    let result = if tags.tag(*obj) == ir::tags::Tag::Class {
                        emit_class_load_const(state, receiver, name)?
                    } else {
                        emit_class_or_object_load_const(state, scratch, name, receiver)?
                    };
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            if tags.tag(*obj) == ir::tags::Tag::Enum {
                if matches!(name.as_str(), "name" | "value") {
                    let result = emit_enum_attribute(state, receiver, name)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // `.name` / `.value` on a member whose tag the lattice lost (a loop
            // variable over `Color`, most often). Only routed here when no
            // class in the program claims those names for itself -- otherwise
            // an ordinary instance could reach this site and the enum answer
            // would be wrong for it.
            if matches!(
                tags.tag(*obj),
                ir::tags::Tag::Top | ir::tags::Tag::Bottom
            ) && matches!(name.as_str(), "name" | "value")
                && state.has_enums()
                && state.enum_attr_unambiguous(name)
            {
                let result = emit_enum_attribute(state, receiver, name)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // A receiver the lattice could not settle, where some builtin in
            // this program claims the name: `emit_object_load_attr` would
            // assume an instance and index the object tables with, say, a
            // string id. The emitter reached this same wall and answered it
            // with a runtime tag test, so use that -- it pushes, like
            // `emit_property_load` above. `can_emit` has already refused the
            // receivers it has no arm for.
            if untyped_slice_attribute(state, tags.tag(*obj), name) {
                let result = emit_untyped_slice_attribute(state, scratch, name, receiver, |state, scratch| {
                    emit_object_load_attr(state, scratch, name, receiver)
                })?;
                values.insert(*dst, result);
                return Ok(());
            }
            if untyped_array_attribute(state, tags.tag(*obj), name) {
                let result = emit_untyped_array_attribute(state, scratch, name, receiver, |state, scratch| {
                    emit_object_load_attr(state, scratch, name, receiver)
                })?;
                values.insert(*dst, result);
                return Ok(());
            }
            if ambiguous_builtin_member(state, name).is_some() {
                let instruction = placeholder_instruction("LOAD_ATTR", 0);
                emit_dynamic_load_attr(state, scratch, &instruction, name, receiver)?;
                let result = pop_value(state, scratch)?;
                values.insert(*dst, result);
                return Ok(());
            }
            let result = emit_object_load_attr(state, scratch, name, receiver)?;
            values.insert(*dst, result);
        }
        ir::Inst::SetAttr { obj, name, val } => {
            let receiver = lookup(values, *obj, &func.name)?;
            let value = lookup(values, *val, &func.name)?;
            // `wrapper.calls = 0`: a function or closure keeps the attribute in
            // the function-attribute table; any other receiver stores as below.
            let function_tagged = matches!(tags.tag(*obj), ir::tags::Tag::Function | ir::tags::Tag::Closure);
            if (function_tagged || matches!(tags.tag(*obj), ir::tags::Tag::Top | ir::tags::Tag::Bottom))
                && state.pending_compare_join.is_none()
            {
                // As for the read: the name is built in the function arm, not
                // before the branch, where every instance store allocated it.
                let store = |state: &mut CompilerState<'ctx>| -> Result<(), String> {
                    let name_value = emit_static_str(state, name)?;
                    state.builder.build_call(state.rt.get("pyib_function_attr_set"), &[
                        receiver.payload().into(), receiver.tag().into(), name_value.into(),
                        value.payload().into(), value.tag().into(),
                    ], "").map_err(builder_error)?;
                    Ok(())
                };
                if !state.uses_objects() || function_tagged {
                    return store(state);
                }
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                    .ok_or("attribute store outside a function")?;
                let function_bb = state.context.append_basic_block(function, "function_attr_store");
                let rest_bb = state.context.append_basic_block(function, "instance_attr_store");
                let join = state.context.append_basic_block(function, "attr_store_join");
                let is_function = emit_tag_in(state, receiver.tag(), &[TAG_FUNCTION, TAG_CLOSURE])?;
                state.builder.build_conditional_branch(is_function, function_bb, rest_bb).map_err(builder_error)?;
                state.builder.position_at_end(function_bb);
                store(state)?;
                state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                let payload = entry_alloca(state, state.f64_type, "attr_store_unused")?;
                let tag = entry_alloca(state, state.i32_type, "attr_store_unused_tag")?;
                state.pending_compare_join = Some((join, payload, tag));
                state.builder.position_at_end(rest_bb);
            }
            // `emit_store_attr` reads its operands off the stack and its name
            // off the instruction, so both go in the shape it expects rather
            // than being reimplemented here.
            push_value(state, scratch, value)?;
            push_value(state, scratch, receiver)?;
            let mut instruction = placeholder_instruction("STORE_ATTR", 0);
            instruction.argval = JsonValue::String(name.clone());
            emit_store_attr(state, scratch, &instruction)?;
        }
        ir::Inst::StoreGlobal { name, val } => {
            // The value is looked up *after* the two early returns below and
            // after the two-slot path, because an unboxed complex has no entry
            // in `values` to find -- the same ordering the four consumer sites
            // in `Bin`, `Un`, `GetAttr` and `abs()` keep, and for the same
            // reason.
            // `from m import x` ends in a `STORE_NAME x` whose value is the
            // placeholder `ImportFrom` left behind, and the name resolves
            // through the alias map to *m*'s global -- so storing here would
            // overwrite the exporting module's real value with a zero. Only at
            // module level: inside a function the same name is an ordinary
            // local, which the lowerer would have made a `StoreLocal` anyway.
            let bound = qualify(&scratch.module, name);
            if func.is_module_body
                && (state.aliases.contains_key(&bound) || state.module_refs.contains_key(&bound))
            {
                return Ok(());
            }
            // Binding a `def` or a class: `collect_module_globals` gives those
            // no storage, because a call resolves them by name at its own site.
            // The emitter writes them into a local alloca nothing reads, so
            // dropping the store is the same program with one less store.
            let key = resolve_ir_name(state, &scratch.module, name);
            if !state.module_globals.contains_key(&key) {
                return Ok(());
            }
            let (value_ptr, tag_ptr) = global_slot(state, scratch, name)?;
            // A two-slot global is stored as its parts, which is the whole
            // point: the carrier of a complex loop -- `z` in `z = z**2 + c` --
            // is written here every iteration, and the row it used to mint
            // existed only to be something to store. The parts are already in
            // registers.
            if let Some(im_ptr) = complex_global_slot(state, scratch, name) {
                // A tag the lattice settled reaches its parts without a branch:
                // the unboxed map, the row's two columns, or `(x, 0)` for a
                // proved number. Anything else -- an unreachable store, a value
                // the join left `Top` -- goes the long way through
                // `coerce_complex`, which is a branch and a row, and is what the
                // one-slot store would have paid anyway.
                let (re, im) = match complex_parts.contains_key(val)
                    || matches!(
                        tags.tag(*val),
                        ir::tags::Tag::Complex
                            | ir::tags::Tag::Int
                            | ir::tags::Tag::Float
                            | ir::tags::Tag::Bool
                            | ir::tags::Tag::Number
                    ) {
                    true => complex_parts_of(state, values, complex_parts, tags, *val, &func.name)?,
                    false => {
                        let row = coerce_complex(state, lookup(values, *val, &func.name)?)?;
                        (
                            emit_complex_part(state, row.payload(), "pyib_complex_real")?,
                            emit_complex_part(state, row.payload(), "pyib_complex_imag")?,
                        )
                    }
                };
                state.builder.build_store(value_ptr, re).map_err(builder_error)?;
                state.builder.build_store(im_ptr, im).map_err(builder_error)?;
                // The tag is a constant for a name the whole program only ever
                // stores a complex into, but it is still written: a load that
                // reads the slots as parts synthesises the tag, and nothing
                // else reads this one, so this is for the debugger and for the
                // next reader of the module rather than for the program.
                state
                    .builder
                    .build_store(tag_ptr, tag_const(state, TAG_COMPLEX))
                    .map_err(builder_error)?;
                return Ok(());
            }
            let runtime = lookup(values, *val, &func.name)?;
            if name.starts_with("$pyib$class_value$") {
                emit_require_class_data(state, scratch, runtime)?;
            }
            if name.starts_with("$pyib$method$") {
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                    .ok_or("missing method decorator initialization function")?;
                let bad = state.context.append_basic_block(function, "decorator_result_unsupported");
                let good = state.context.append_basic_block(function, "decorator_result_function");
                state.builder.build_switch(runtime.tag(), bad,
                    &[(tag_const(state, TAG_FUNCTION), good), (tag_const(state, TAG_CLOSURE), good)])
                    .map_err(builder_error)?;
                state.builder.position_at_end(bad);
                emit_trap(state, "pyib: method decorators must return a native function or closure; other descriptor layouts are not supported")?;
                state.builder.position_at_end(good);
            }
            state
                .builder
                .build_store(value_ptr, runtime.payload())
                .map_err(builder_error)?;
            state
                .builder
                .build_store(tag_ptr, runtime.tag())
                .map_err(builder_error)?;
        }
        ir::Inst::StoreLocal { local, val } => {
            let runtime = lookup(values, *val, &func.name)?;
            let slot = &slots[local.0 as usize];
            // Before the store, while the slot still names the dying value --
            // and after `val` was computed, so a value built *from* the old one
            // is already in hand.
            region.release_before_rebind(state, *local, slot)?;
            state
                .builder
                .build_store(slot.value, runtime.payload())
                .map_err(builder_error)?;
            state
                .builder
                .build_store(slot.tag, runtime.tag())
                .map_err(builder_error)?;
        }
        ir::Inst::Bin {
            dst,
            op,
            lhs,
            rhs,
            offset,
        } => {
            let lhs_id = *lhs;
            let rhs_id = *rhs;
            // Scalar operands the checked helper dispatches on by runtime tag:
            // machine numbers, or integers of either representation. A float
            // never meets a heap integer here -- that mix stays on the
            // generic path, which refuses it by name.
            let machine = |tag| matches!(tag, ir::tags::Tag::Int | ir::tags::Tag::Float | ir::tags::Tag::Bool);
            let integer = |tag| matches!(tag, ir::tags::Tag::Int | ir::tags::Tag::Bool
                | ir::tags::Tag::BigInt | ir::tags::Tag::Integer);
            let (lhs_tag, rhs_tag) = (tags.tag(lhs_id), tags.tag(rhs_id));
            // A proven float against a float, a small int or a bool is one
            // floating-point instruction: every one of those payloads is the
            // double `float(x)` is, and the result is a float whatever the
            // other side was. Without this a `Float * Float` went through the
            // runtime-tag dispatch above, asking first whether both were ints.
            let floating = (lhs_tag == ir::tags::Tag::Float && machine(rhs_tag))
                || (rhs_tag == ir::tags::Tag::Float && machine(lhs_tag));
            if state.new_optimizations && floating
                && matches!(op.base(), ir::types::BinOp::Add | ir::types::BinOp::Sub | ir::types::BinOp::Mul)
            {
                let l = lookup(values, lhs_id, &func.name)?.payload();
                let r = lookup(values, rhs_id, &func.name)?.payload();
                let out = emit_float_arithmetic(state, op.base(), l, r)?;
                let result = RuntimeValue::new(out, tag_const(state, TAG_FLOAT));
                region.track(state, *dst, result)?;
                values.insert(*dst, result);
                return Ok(());
            }
            if state.new_optimizations && matches!(op.base(), ir::types::BinOp::Add | ir::types::BinOp::Sub | ir::types::BinOp::Mul)
                && ((machine(lhs_tag) && machine(rhs_tag)) || (integer(lhs_tag) && integer(rhs_tag)))
            {
                let l = lookup(values, lhs_id, &func.name)?;
                let r = lookup(values, rhs_id, &func.name)?;
                let result = emit_checked_scalar_arithmetic(state, None, l, r, op.base().symbol())?;
                region.track(state, *dst, result)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // Complex arithmetic in registers, before anything is looked up:
            // an unboxed operand is two SSA doubles and has no entry in
            // `values` to find. Either operand being a complex decides the
            // path, which is the same rule the row version below uses.
            if (tags.tag(lhs_id) == ir::tags::Tag::Complex
                || tags.tag(rhs_id) == ir::tags::Tag::Complex)
                && (unboxed_complex.contains(dst)
                    || complex_parts.contains_key(&lhs_id)
                    || complex_parts.contains_key(&rhs_id))
            {
                let a = complex_parts_of(state, values, complex_parts, tags, lhs_id, &func.name)?;
                // `**` reads its exponent as the number it is, never as parts:
                // the power needs the integer, not a row carrying it.
                let parts = match op {
                    ir::types::BinOp::Pow => {
                        let exponent = lookup(values, rhs_id, &func.name)?;
                        refuse_bigint(state, exponent, "complex exponentiation")?;
                        Some(emit_complex_parts_pow(state, a, exponent.payload())?)
                    }
                    _ => {
                        let b =
                            complex_parts_of(state, values, complex_parts, tags, rhs_id, &func.name)?;
                        emit_complex_parts_binary(state, *op, a, b)?
                    }
                };
                if let Some(parts) = parts {
                    deliver_complex(
                        state,
                        *dst,
                        parts,
                        unboxed_complex,
                        complex_parts,
                        values,
                        region,
                    )?;
                    return Ok(());
                }
            }
            let lhs = lookup(values, lhs_id, &func.name)?;
            let rhs = lookup(values, rhs_id, &func.name)?;
            // Set algebra, taken before anything is pushed: `a - b` is a
            // difference rather than a subtraction, and `|`/`&`/`^` have no
            // arithmetic meaning in pyib at all -- an `int` is a double, so
            // there are no bits to operate on.
            if !op.is_inplace() && tags.tag(lhs_id) == ir::tags::Tag::Set && tags.tag(rhs_id) == ir::tags::Tag::Set {
                if let Some(result) = emit_set_binary(state, op.symbol(), lhs, rhs)? {
                    emit_propagation_check(state, scratch, &placeholder_instruction("BINARY_OP", *offset))?;
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // Elementwise arithmetic and comparison, taken here for the same
            // reason: `a + b` between arrays is a loop over two buffers, not an
            // addition of two payloads, and `a == b` yields an *array* where
            // every other pair of operands yields a bool. One operand being an
            // array is enough -- the other is broadcast, which is how `a * 2`
            // works -- so this is not the symmetric test the set arm uses.
            if tags.tag(lhs_id) == ir::tags::Tag::Array
                || tags.tag(rhs_id) == ir::tags::Tag::Array
            {
                if op.is_inplace() && tags.tag(lhs_id) == ir::tags::Tag::Array {
                    match emit_array_inplace(state, op.symbol(), lhs, rhs)? {
                        Some(result) => {
                            values.insert(*dst, result);
                            return Ok(());
                        }
                        None => return Err(format!("array {} is not supported", op.symbol())),
                    }
                }
                // `x += a` with only the right side an array: no buffer to
                // write into, so it rebinds `x` to `x + a`, as CPython does.
                let plain = if op.is_inplace() { op.symbol().trim_end_matches('=') } else { op.symbol() };
                if let Some(result) = emit_array_binary(
                    state,
                    plain,
                    (lhs, tags.tag(lhs_id)),
                    (rhs, tags.tag(rhs_id)),
                )? {
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // An operand the compiler could not type may still be an array at
            // run time -- a value out of `safetensors.numpy.load_file`'s dict,
            // or a list element that came back through a helper. Test the
            // actual tags: an array on either side takes the same runtime
            // entry `np.add` uses, everything else the generic path below,
            // and the two meet in a phi. The result is untyped either way, so
            // no later code assumes which arm ran.
            let untyped = |tag| matches!(tag, ir::tags::Tag::Top | ir::tags::Tag::Bottom);
            // The common case first. An untyped `+`/`-`/`*` is far more often
            // two numbers than an array, a string or a sequence, but the
            // generic path asks about those first, which made a parameter the
            // lattice could not type (a callback's argument, a tuple element)
            // cost dozens of tag tests per operator. Two int/bool operands take
            // the checked small-integer arithmetic, two floats the float
            // operation; anything else goes on to the paths below, and the
            // arms meet in a phi at the end.
            let number_like = |tag| matches!(tag, ir::tags::Tag::Top | ir::tags::Tag::Bottom
                | ir::tags::Tag::Int | ir::tags::Tag::Bool | ir::tags::Tag::Float
                | ir::tags::Tag::Number | ir::tags::Tag::Integer);
            let fast_symbol = match op.symbol().trim_end_matches('=') {
                symbol @ ("+" | "-" | "*" | "/" | "//" | "%") => Some(symbol),
                _ => None,
            };
            let mut number_arm: Option<(RuntimeValue<'ctx>, inkwell::basic_block::BasicBlock<'ctx>,
                inkwell::basic_block::BasicBlock<'ctx>)> = None;
            if let Some(symbol) = fast_symbol.filter(|_| {
                (untyped(tags.tag(lhs_id)) || untyped(tags.tag(rhs_id)))
                    && number_like(tags.tag(lhs_id)) && number_like(tags.tag(rhs_id))
            }) {
                let result = emit_untyped_number_arm(state, symbol, lhs, rhs)?;
                number_arm = Some(result);
            }
            let mut array_arm: Option<(RuntimeValue<'ctx>, inkwell::basic_block::BasicBlock<'ctx>,
                inkwell::basic_block::BasicBlock<'ctx>)> = None;
            // In place, only a right-hand array takes this arm: `t += v` with
            // `t` a number and `v` a NumPy scalar out of an array loop rebinds
            // `t` to `t + v`, as CPython does. A left-hand array is updated in
            // its own buffer, which the generic path's `emit_array_inplace`
            // does, so that case must not reach a fresh-result binary here.
            let array_symbol = op.symbol().trim_end_matches('=');
            let array_symbol = if op.is_inplace() { array_symbol } else { op.symbol() };
            if state.uses_arrays() && has_array_operator(array_symbol)
                && (!op.is_inplace() || tags.tag(lhs_id) != ir::tags::Tag::Array)
                && (untyped(tags.tag(lhs_id)) || untyped(tags.tag(rhs_id)))
                && !matches!(tags.tag(lhs_id), ir::tags::Tag::Complex | ir::tags::Tag::Set)
                && !matches!(tags.tag(rhs_id), ir::tags::Tag::Complex | ir::tags::Tag::Set)
            {
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                    .ok_or("binary operator outside a function")?;
                let array_bb = state.context.append_basic_block(function, "untyped_bin_array");
                let scalar_bb = state.context.append_basic_block(function, "untyped_bin_other");
                let merge_bb = state.context.append_basic_block(function, "untyped_bin_merge");
                let array_tag = tag_const(state, TAG_ARRAY);
                let left = state.builder.build_int_compare(inkwell::IntPredicate::EQ, lhs.tag(),
                    array_tag, "untyped_bin_lhs_array").map_err(builder_error)?;
                let right = state.builder.build_int_compare(inkwell::IntPredicate::EQ, rhs.tag(),
                    array_tag, "untyped_bin_rhs_array").map_err(builder_error)?;
                let either = if op.is_inplace() {
                    let left_not = state.builder.build_not(left, "untyped_bin_lhs_not_array")
                        .map_err(builder_error)?;
                    state.builder.build_and(right, left_not, "untyped_bin_rebind_array")
                } else {
                    state.builder.build_or(left, right, "untyped_bin_array")
                }.map_err(builder_error)?;
                state.builder.build_conditional_branch(either, array_bb, scalar_bb)
                    .map_err(builder_error)?;
                state.builder.position_at_end(array_bb);
                let result = emit_runtime_array_binary(state, array_symbol, lhs, rhs)?;
                let array_end = state.builder.get_insert_block().ok_or("no block after array operator")?;
                state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
                state.builder.position_at_end(scalar_bb);
                // `@` has no scalar form at all, so the other arm is an error
                // in Python too; there is no generic path to join.
                // Unless an instance may answer it: `Tensor.__matmul__`
                // takes the instance arm of the generic path below.
                let instance_matmul = state.uses_objects()
                    && (!state.member_implementations("__matmul__", false).is_empty()
                        || !state.member_implementations("__rmatmul__", false).is_empty());
                if op.symbol() == "@" && !instance_matmul {
                    emit_trap(state, "pyib: '@' needs array operands")?;
                    state.builder.position_at_end(merge_bb);
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
                array_arm = Some((result, array_end, merge_bb));
            }
            // Complex arithmetic, one operator at a time over the complex
            // table. Either operand being complex decides it -- the other is a
            // number and is coerced, which is CPython's rule for `z * 2`. Ops
            // with no complex meaning refuse here, where the operator can be
            // named.
            if tags.tag(lhs_id) == ir::tags::Tag::Complex
                || tags.tag(rhs_id) == ir::tags::Tag::Complex
            {
                let result = emit_complex_binary(state, op.symbol(), lhs, rhs)?;
                region.track(state, *dst, result)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // Flag algebra, before the value-unwrap below would flatten both
            // sides to plain ints and lose the tag (DESIGN.md#enums Stage 4): `P.R |
            // P.W` folds to a composite pseudo-member whose payload carries
            // the mask, so `is` stays one compare and repr still knows the
            // bits to name.
            if matches!(
                op,
                ir::types::BinOp::BitOr | ir::types::BinOp::BitAnd | ir::types::BinOp::BitXor
            ) {
                if let Some(result) = emit_enum_flag_bitop(state, *op, lhs, rhs)? {
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // `tagged_by` for the lattice's tag, which is what lets the
            // sequence-repetition guard see a list -- but with the constant
            // string id `push_value` would have derived, which it drops. Both
            // matter here and only here: `"n is %d" % 42` is a *binary op*
            // whose left operand must be recognised as a string constant, and
            // without the id it stopped being one and fell through to integer
            // modulo. `.format()` was unaffected because its template is the
            // receiver, which is still pushed by `push_value`.
            //
            // DESIGN.md#enums Stage 3 first: an `IntEnum`/`StrEnum` member unwraps to
            // its value for arithmetic (`P.LOW + 1`, `P.HIGH - P.LOW`,
            // `S.A + "!"`). Unwrapping here -- before the push -- means every
            // existing numeric and string path runs unchanged.
            let mut lhs_op = with_const_string(state, tagged_by(lhs, tags, lhs_id));
            let mut rhs_op = with_const_string(state, tagged_by(rhs, tags, rhs_id));
            // The unwrapped operand must carry its *value* tag, not the
            // lattice's Enum -- otherwise the numeric path would see an enum
            // where it needs an int.
            if let Some((_, unwrapped)) = enum_const_member(state, lhs) {
                lhs_op.known_tag = unwrapped.tag().get_zero_extended_constant();
                lhs_op.runtime = unwrapped;
                lhs_op.known_string_id = None;
            }
            if let Some((_, unwrapped)) = enum_const_member(state, rhs) {
                rhs_op.known_tag = unwrapped.tag().get_zero_extended_constant();
                rhs_op.runtime = unwrapped;
                rhs_op.known_string_id = None;
            }
            push_value_info(state, scratch, lhs_op)?;
            push_value_info(state, scratch, rhs_op)?;
            // The *checked* wrapper, not the bare `emit_binary_op`. It adds two
            // things keyed by the offset -- the 2^53 integer-range trap, and a
            // division's propagation check -- and calling the inner one silently
            // dropped both: `2**53 + 1` came back 9007199254740992 with no trap
            // as soon as module bodies started lowering. Going through the same
            // entry point the emitter uses is what stops that recurring.
            let instruction = placeholder_instruction("BINARY_OP", *offset);
            emit_binary_op_checked(state, scratch, &instruction, op.symbol().to_owned())?;
            let mut result = pop_value(state, scratch)?;
            if let Some((array, array_end, merge_bb)) = array_arm {
                let scalar_end = state.builder.get_insert_block().ok_or("no block after operator")?;
                state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
                state.builder.position_at_end(merge_bb);
                let payload = state.builder.build_phi(state.f64_type, "untyped_bin_value")
                    .map_err(builder_error)?;
                payload.add_incoming(&[(&array.payload(), array_end), (&result.payload(), scalar_end)]);
                let tag = state.builder.build_phi(state.i32_type, "untyped_bin_tag")
                    .map_err(builder_error)?;
                tag.add_incoming(&[(&array.tag(), array_end), (&result.tag(), scalar_end)]);
                result = RuntimeValue::new(payload.as_basic_value().into_float_value(),
                    tag.as_basic_value().into_int_value());
            }
            if let Some((number, number_end, merge_bb)) = number_arm {
                let rest_end = state.builder.get_insert_block().ok_or("no block after operator")?;
                state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
                state.builder.position_at_end(merge_bb);
                let payload = state.builder.build_phi(state.f64_type, "untyped_bin_joined_value")
                    .map_err(builder_error)?;
                payload.add_incoming(&[(&number.payload(), number_end), (&result.payload(), rest_end)]);
                let tag = state.builder.build_phi(state.i32_type, "untyped_bin_joined_tag")
                    .map_err(builder_error)?;
                tag.add_incoming(&[(&number.tag(), number_end), (&result.tag(), rest_end)]);
                result = RuntimeValue::new(payload.as_basic_value().into_float_value(),
                    tag.as_basic_value().into_int_value());
            }
            // A set in-place operation can either borrow a mutable receiver
            // or allocate a fresh frozenset. Track only the latter at sites
            // whose escape proof permits reclamation.
            if op.is_inplace() && tags.tag(*dst) == ir::tags::Tag::Set {
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent()).ok_or("set tracking outside function")?;
                let fresh = state.builder.build_float_compare(inkwell::FloatPredicate::ONE,
                    lhs.payload(), result.payload(), "inplace_set_fresh").map_err(builder_error)?;
                let track = state.context.append_basic_block(function, "track_frozen_result");
                let done = state.context.append_basic_block(function, "after_set_track");
                state.builder.build_conditional_branch(fresh, track, done).map_err(builder_error)?;
                state.builder.position_at_end(track);
                region.track(state, *dst, result)?;
                state.builder.build_unconditional_branch(done).map_err(builder_error)?;
                state.builder.position_at_end(done);
            } else {
                region.track(state, *dst, result)?;
            }
            values.insert(*dst, result);
        }
        ir::Inst::Cmp { dst, op, lhs: lhs_id, rhs: rhs_id } => {
            let lhs = lookup(values, *lhs_id, &func.name)?;
            let rhs = lookup(values, *rhs_id, &func.name)?;
            // `a < b` with an instance on either side is `a.__lt__(b)`, then
            // `b.__gt__(a)`: Python's rich comparison, whose answer is whatever
            // the method returns (an elementwise tensor, say), not a bool. The
            // instance arms park their result on the compare join the array
            // arm below also uses; the rest of this arm is the non-instance
            // path, unchanged. The lattice types such a result `Top`.
            // `==` and `!=` likewise, where some class's `__eq__`/`__ne__`
            // answers something other than a bool (the lattice says so by
            // typing the result `Top`); a class without one keeps identity,
            // so a miss falls through to the plain comparison instead of
            // raising.
            let equality = matches!(op, ir::CmpOp::Eq | ir::CmpOp::Ne);
            if let Some((name, reflected)) = match op {
                ir::CmpOp::Lt => Some(("__lt__", "__gt__")),
                ir::CmpOp::Le => Some(("__le__", "__ge__")),
                ir::CmpOp::Gt => Some(("__gt__", "__lt__")),
                ir::CmpOp::Ge => Some(("__ge__", "__le__")),
                ir::CmpOp::Eq => Some(("__eq__", "__eq__")),
                ir::CmpOp::Ne => Some(("__ne__", "__ne__")),
                _ => None,
            } {
                let l = tagged_by(lhs, tags, *lhs_id);
                let r = tagged_by(rhs, tags, *rhs_id);
                let mut arms = Vec::new();
                if needs_instance_dunder(state, l, name) { arms.push((l, name, r)); }
                if needs_instance_dunder(state, r, reflected) { arms.push((r, reflected, l)); }
                if !arms.is_empty() && tags.tag(*dst) == ir::tags::Tag::Top && state.pending_compare_join.is_none() {
                    let instruction = placeholder_instruction("COMPARE_OP", 0);
                    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                        .ok_or("comparison outside a function")?;
                    let payload = entry_alloca(state, state.f64_type, "cmp_dunder_payload")?;
                    let tag = entry_alloca(state, state.i32_type, "cmp_dunder_tag")?;
                    let join = state.context.append_basic_block(function, "cmp_dunder_join");
                    let missing = ordering_refusal(op.symbol());
                    let mut settled = false;
                    for (receiver, method, other) in arms {
                        let hit = state.context.append_basic_block(function, "cmp_dunder_instance");
                        let next = state.context.append_basic_block(function, "cmp_dunder_next");
                        if receiver.known_tag == Some(TAG_OBJECT) {
                            settled = true;
                            state.builder.build_unconditional_branch(hit).map_err(builder_error)?;
                        } else {
                            let is_object = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
                                receiver.runtime.tag(), tag_const(state, TAG_OBJECT), "cmp_is_instance").map_err(builder_error)?;
                            state.builder.build_conditional_branch(is_object, hit, next).map_err(builder_error)?;
                        }
                        state.builder.position_at_end(hit);
                        let value = if equality {
                            // Settled or not, a class without the dunder
                            // continues to the next arm.
                            settled = false;
                            emit_instance_dunder_call_or(state, scratch, &instruction, receiver,
                                method, &[other], next)?
                        } else {
                            emit_instance_dunder_call(state, scratch, &instruction, receiver,
                                method, &[other], missing)?
                        };
                        if let Some(value) = value {
                            state.builder.build_store(payload, value.payload()).map_err(builder_error)?;
                            state.builder.build_store(tag, value.tag()).map_err(builder_error)?;
                            state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                        }
                        state.builder.position_at_end(next);
                        if settled { break; }
                    }
                    if settled {
                        // Every path took an instance arm: no plain comparison
                        // to emit, and none that would compile on an instance.
                        state.builder.build_unreachable().map_err(builder_error)?;
                        state.builder.position_at_end(join);
                        let value = state.builder.build_load(state.f64_type, payload, "cmp_dunder_result")
                            .map_err(builder_error)?.into_float_value();
                        let kind = state.builder.build_load(state.i32_type, tag, "cmp_dunder_result_tag")
                            .map_err(builder_error)?.into_int_value();
                        values.insert(*dst, RuntimeValue::new(value, kind));
                        return Ok(());
                    }
                    state.pending_compare_join = Some((join, payload, tag));
                }
            }
            // An ordering or equality against an array is elementwise, and its
            // result is an *array of bools* rather than a bool. Taken before
            // anything is pushed, like the set arm in `Bin` above: the scalar
            // path would compare two payloads -- two table ids -- and answer a
            // single `False`, which is what it did until this existed.
            //
            // `is`/`is not` are deliberately not here. They compare identity,
            // and for an array that is its table id, which is the same answer
            // every other container gives.
            if matches!(
                op,
                ir::CmpOp::Eq
                    | ir::CmpOp::Ne
                    | ir::CmpOp::Lt
                    | ir::CmpOp::Le
                    | ir::CmpOp::Gt
                    | ir::CmpOp::Ge
            ) && (tags.tag(*lhs_id) == ir::tags::Tag::Array
                || tags.tag(*rhs_id) == ir::tags::Tag::Array)
            {
                if let Some(result) = emit_array_binary(
                    state,
                    op.symbol(),
                    (lhs, tags.tag(*lhs_id)),
                    (rhs, tags.tag(*rhs_id)),
                )? {
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // Neither operand is known to be an array, but the program uses
            // NumPy and one of them is untyped. The lattice answers `Top` for
            // such a comparison (see `tags.rs`), so the result may be either a
            // bool or an array of bools: branch on the tags at run time. The
            // array side calls the runtime and parks its answer; the scalar
            // side is the rest of this arm, and the instruction loop joins the
            // two once it returns (`pending_compare_join`).
            //
            // An operand the lattice never reached (`Bottom`) leaves the result
            // typed `Bool`, and an array there would break whatever reads it as
            // one -- so that shape still stops, naming the fix.
            if state.uses_arrays()
                && matches!(op, ir::CmpOp::Eq | ir::CmpOp::Ne | ir::CmpOp::Lt
                    | ir::CmpOp::Le | ir::CmpOp::Gt | ir::CmpOp::Ge)
                && (matches!(tags.tag(*lhs_id), ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                    || matches!(tags.tag(*rhs_id), ir::tags::Tag::Top | ir::tags::Tag::Bottom))
            {
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                    .ok_or("comparison outside a function")?;
                let array_bb = state.context.append_basic_block(function, "untyped_cmp_array");
                let ok_bb = state.context.append_basic_block(function, "untyped_cmp_scalar");
                let array_tag = tag_const(state, TAG_ARRAY);
                let left = state.builder.build_int_compare(inkwell::IntPredicate::EQ, lhs.tag(),
                    array_tag, "untyped_cmp_lhs_array").map_err(builder_error)?;
                let right = state.builder.build_int_compare(inkwell::IntPredicate::EQ, rhs.tag(),
                    array_tag, "untyped_cmp_rhs_array").map_err(builder_error)?;
                let either = state.builder.build_or(left, right, "untyped_cmp_array_any")
                    .map_err(builder_error)?;
                state.builder.build_conditional_branch(either, array_bb, ok_bb).map_err(builder_error)?;
                state.builder.position_at_end(array_bb);
                if tags.tag(*dst) == ir::tags::Tag::Top {
                    let code = match op {
                        ir::CmpOp::Eq => 6,
                        ir::CmpOp::Ne => 7,
                        ir::CmpOp::Lt => 8,
                        ir::CmpOp::Le => 9,
                        ir::CmpOp::Gt => 10,
                        _ => 11,
                    };
                    let status_slot = entry_alloca(state, state.i32_type, "untyped_cmp_status")?;
                    let message_slot = entry_alloca(state, state.f64_type, "untyped_cmp_message")?;
                    let id = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_value_array_compare"),
                            &[
                                lhs.payload().into(),
                                lhs.tag().into(),
                                rhs.payload().into(),
                                rhs.tag().into(),
                                state.i32_type.const_int(code, false).into(),
                                status_slot.into(),
                                message_slot.into(),
                            ],
                            "untyped_cmp_array_value",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_value_array_compare returned void".to_owned())?
                        .into_float_value();
                    let status = state
                        .builder
                        .build_load(state.i32_type, status_slot, "untyped_cmp_status_value")
                        .map_err(builder_error)?
                        .into_int_value();
                    let instruction = placeholder_instruction("COMPARE_OP", 0);
                    emit_negative_status_raise(state, scratch, &instruction, status, message_slot, "TypeError")?;
                    let result = RuntimeValue::new(id, tag_const(state, TAG_ARRAY));
                    region.track(state, *dst, result)?;
                    // An instance arm above may already have opened the join;
                    // this arm parks its answer in the same slots.
                    let (join, payload, tag) = match state.pending_compare_join {
                        Some(pending) => pending,
                        None => (
                            state.context.append_basic_block(function, "untyped_cmp_join"),
                            entry_alloca(state, state.f64_type, "untyped_cmp_payload")?,
                            entry_alloca(state, state.i32_type, "untyped_cmp_tag")?,
                        ),
                    };
                    state.builder.build_store(payload, result.payload()).map_err(builder_error)?;
                    state.builder.build_store(tag, result.tag()).map_err(builder_error)?;
                    state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                    state.pending_compare_join = Some((join, payload, tag));
                } else {
                    emit_trap(state, &format!(
                        "pyib: '{}' on an array whose type is not known at compile time is not supported; \
                         wrap it with np.array(...)", op.symbol()))?;
                }
                state.builder.position_at_end(ok_bb);
            }
            // Complex equality is both parts equal; `z == w` gives a bool like
            // any scalar. Ordering a complex is a TypeError, so only Eq/Ne are
            // accepted -- anything else refuses, naming the operator.
            if tags.tag(*lhs_id) == ir::tags::Tag::Complex
                || tags.tag(*rhs_id) == ir::tags::Tag::Complex
            {
                if !matches!(op, ir::CmpOp::Eq | ir::CmpOp::Ne) {
                    return Err(format!(
                        "'{}' on a complex is not supported",
                        op.symbol()
                    ));
                }
                let (left, right) = coerce_complex_pair(state, (lhs, rhs))?;
                let equal = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_complex_equal"),
                        &[left.payload().into(), right.payload().into()],
                        "complex_eq",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_complex_equal returned void".to_owned())?
                    .into_int_value();
                let bit = match op {
                    ir::CmpOp::Ne => state
                        .builder
                        .build_not(equal, "complex_ne")
                        .map_err(builder_error)?,
                    _ => equal,
                };
                values.insert(
                    *dst,
                    RuntimeValue::new(
                        state
                            .builder
                            .build_unsigned_int_to_float(bit, state.f64_type, "complex_eq_bit")
                            .map_err(builder_error)?,
                        tag_const(state, TAG_BOOL),
                    ),
                );
                return Ok(());
            }
            // `abs(z) <= 2` -- the magnitude compared against a constant,
            // which never needs the square root.
            //
            // `abs` on a complex is `hypot`, and `hypot` is expensive on
            // purpose: it is written to survive operands whose squares would
            // overflow. A *comparison against a non-negative constant* asks
            // only which side of the threshold the magnitude falls on, and
            // squaring is monotone on non-negatives, so `re*re + im*im` against
            // `c*c` answers the same question -- for NaN (both false), for an
            // infinity (both false), and for an operand so small its square
            // underflows to zero (both true, since the threshold is positive).
            // The one shape squaring could get wrong is a magnitude below the
            // threshold whose square overflows, which needs a threshold near
            // the top of the range and is not what a constant here ever is.
            //
            // Measured on `mandelbrot`, where `while abs(z) <= 2` is the loop
            // condition: `hypot` and its stub were 38 of 165 samples.
            if let Some((z, limit, predicate)) =
                squared_compare(func, tags, *op, *lhs_id, *rhs_id)
            {
                let (re, im) =
                    complex_parts_of(state, values, complex_parts, tags, z, &func.name)?;
                let re2 = state
                    .builder
                    .build_float_mul(re, re, "abs_sq_re")
                    .map_err(builder_error)?;
                let im2 = state
                    .builder
                    .build_float_mul(im, im, "abs_sq_im")
                    .map_err(builder_error)?;
                let sum = state
                    .builder
                    .build_float_add(re2, im2, "abs_sq")
                    .map_err(builder_error)?;
                let bit = state
                    .builder
                    .build_float_compare(
                        match predicate {
                            ir::CmpOp::Lt => inkwell::FloatPredicate::OLT,
                            ir::CmpOp::Le => inkwell::FloatPredicate::OLE,
                            ir::CmpOp::Gt => inkwell::FloatPredicate::OGT,
                            _ => inkwell::FloatPredicate::OGE,
                        },
                        sum,
                        state.f64_type.const_float(limit * limit),
                        "abs_sq_cmp",
                    )
                    .map_err(builder_error)?;
                values.insert(
                    *dst,
                    RuntimeValue::new(
                        state
                            .builder
                            .build_unsigned_int_to_float(bit, state.f64_type, "abs_sq_bit")
                            .map_err(builder_error)?,
                        tag_const(state, TAG_BOOL),
                    ),
                );
                return Ok(());
            }
            // Flag equality against a bare number (DESIGN.md#enums Stage 4):
            // an IntFlag member *is* an int, so `Q.A == 1` and `qab == 3`
            // compare the bits numerically -- but a plain `Flag` member
            // equals nothing but itself, so only IntFlag folds here.
            if matches!(op, ir::CmpOp::Eq | ir::CmpOp::Ne) {
                let lf = enum_flag_const(state, lhs);
                let rf = enum_flag_const(state, rhs);
                let is_intflag = |qual: &String| {
                    state
                        .classes
                        .get(qual)
                        .and_then(|info| info.enum_kind.as_ref())
                        .is_some_and(|kind| {
                            matches!(kind, crate::compiler::EnumKind::IntFlag)
                        })
                };
                let other_is_number = |v: RuntimeValue<'_>, id: ir::ValueId| {
                    matches!(
                        v.tag().get_zero_extended_constant(),
                        Some(TAG_INT) | Some(TAG_FLOAT) | Some(TAG_BOOL)
                    ) || tags.tag(id) == ir::tags::Tag::Number
                };
                let folded: Option<bool> = match (&lf, &rf) {
                    (Some((lq, lbits)), None)
                        if is_intflag(lq) && other_is_number(rhs, *rhs_id) =>
                    {
                        Some(
                            *lbits as f64
                                == rhs
                                    .payload()
                                    .get_constant()
                                    .map_or(f64::NAN, |(p, _)| p),
                        )
                    }
                    (None, Some((rq, rbits)))
                        if is_intflag(rq) && other_is_number(lhs, *lhs_id) =>
                    {
                        Some(
                            lhs.payload()
                                .get_constant()
                                .map_or(f64::NAN, |(p, _)| p)
                                == *rbits as f64,
                        )
                    }
                    _ => None,
                };
                if let Some(equal) = folded {
                    let bit = match op {
                        ir::CmpOp::Ne => !equal,
                        _ => equal,
                    };
                    values.insert(
                        *dst,
                        RuntimeValue::new(
                            state.f64_type.const_float(i64::from(bit) as f64),
                            tag_const(state, TAG_BOOL),
                        ),
                    );
                    return Ok(());
                }
            }
            // `m in flags` between two flag constants is a bit test
            // (`P.R in P.R|W`), not identity or value equality.
            if matches!(op, ir::CmpOp::In | ir::CmpOp::NotIn) {
                if let (Some((lq, lbits)), Some((rq, rbits))) =
                    (enum_flag_const(state, lhs), enum_flag_const(state, rhs))
                {
                    if lq == rq {
                        let contained = (lbits & rbits) == lbits;
                        let bit = match op {
                            ir::CmpOp::NotIn => !contained,
                            _ => contained,
                        };
                        values.insert(
                            *dst,
                            RuntimeValue::new(
                                state.f64_type.const_float(i64::from(bit) as f64),
                                tag_const(state, TAG_BOOL),
                            ),
                        );
                        return Ok(());
                    }
                }
            }
            // Tagged, not bare. `emit_contains_op` routes `x in c` on the
            // container's tag, and a container that arrived through a global
            // load carries its tag in a register rather than as a constant --
            // so without the lattice's answer travelling with it, every `in`
            // on a set fell through to the runtime dispatch, which knows
            // sequences and dicts and answered `False`.
            //
            // `x in Color` for a non-flag enum (DESIGN.md#enums Stage 2): Python 3.12
            // answers it two ways -- identity, so an equal-valued member of
            // *another* enum is out, or a value equal to some canonical
            // member's value, which is why `1 in Color` is True. The first is
            // "tag is ENUM and the class bits match"; the second, one compare
            // per member.
            if matches!(op, ir::CmpOp::In | ir::CmpOp::NotIn) {
                if let Some(enum_cls) =
                    enum_receiver_class(state, func, *rhs_id)
                {
                    let info = state
                        .classes
                        .get(&enum_cls)
                        .ok_or_else(|| format!("enum class '{enum_cls}' vanished"))?
                        .clone();
                    let is_enum = state.builder.build_int_compare(
                        inkwell::IntPredicate::EQ,
                        lhs.tag(),
                        tag_const(state, TAG_ENUM),
                        "enum_in_is_enum",
                    ).map_err(builder_error)?;
                    let packed = float_to_i32(state, lhs.payload(), "enum_in_packed")?;
                    let class_bits = state.builder.build_right_shift(
                        packed,
                        state.i32_type.const_int(16, false),
                        false,
                        "enum_in_class_bits",
                    ).map_err(builder_error)?;
                    let same_class = state.builder.build_int_compare(
                        inkwell::IntPredicate::EQ,
                        class_bits,
                        state.i32_type.const_int(info.index, false),
                        "enum_in_same_class",
                    ).map_err(builder_error)?;
                    let mut contained = state.builder.build_and(
                        is_enum,
                        same_class,
                        "enum_in_contained",
                    ).map_err(builder_error)?;
                    // Value matches: numeric members compare as floats, string
                    // members through content equality.
                    for m in &info.enum_members {
                        let matches_value = match &m.value {
                            JsonValue::Number(n) => {
                                let f = n.as_f64().unwrap_or(0.0);
                                state.builder.build_float_compare(
                                    inkwell::FloatPredicate::OEQ,
                                    lhs.payload(),
                                    state.f64_type.const_float(f),
                                    "enum_in_value_num",
                                ).map_err(builder_error)?
                            }
                            JsonValue::String(text) => {
                                let Some(text_id) = state.string_ids.get(text).copied() else {
                                    return Err(format!(
                                        "enum value string '{text}' not interned"
                                    ));
                                };
                                state.builder.build_call(
                                    state.rt.get("pyib_string_eq"),
                                    &[
                                        lhs.payload().into(),
                                        state.f64_type.const_float(text_id as f64).into(),
                                    ],
                                    "enum_in_value_str",
                                )
                                .map_err(builder_error)?
                                .try_as_basic_value()
                                .basic()
                                .ok_or_else(|| "pyib_string_eq returned void".to_owned())?
                                .into_int_value()
                            }
                            JsonValue::Bool(b) => state.builder.build_int_compare(
                                inkwell::IntPredicate::EQ,
                                float_to_i32(state, lhs.payload(), "enum_in_bool")?,
                                state.i32_type.const_int(u64::from(*b), false),
                                "enum_in_value_bool",
                            ).map_err(builder_error)?,
                            _ => continue,
                        };
                        contained = state.builder.build_or(
                            contained,
                            matches_value,
                            "enum_in_any",
                        ).map_err(builder_error)?;
                    }
                    let bit = match op {
                        ir::CmpOp::NotIn => state.builder.build_not(contained, "enum_notin")
                            .map_err(builder_error)?,
                        _ => contained,
                    };
                    let result = RuntimeValue::new(
                        state
                            .builder
                            .build_unsigned_int_to_float(bit, state.f64_type, "enum_in_f64")
                            .map_err(builder_error)?,
                        tag_const(state, TAG_BOOL),
                    );
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // Runtime member values: a payload that reached a global or a list
            // has no compile-time constant to fold (`m in rw`, `rw == 3`), so
            // the registered tables answer instead (DESIGN.md#enums Stage 4).
            //
            // Containment is a bit test between two masks; a non-member lhs
            // reads -1 and stays out. Equality against a bare number folds
            // only for the numeric kinds (IntEnum, IntFlag) -- a plain member
            // equals nothing but itself.
            if matches!(op, ir::CmpOp::In | ir::CmpOp::NotIn)
                && tags.tag(*rhs_id) == ir::tags::Tag::Enum
            {
                let lhs_mask = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_enum_mask_of"),
                        &[lhs.payload().into()],
                        "enum_in_lhs_mask",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_enum_mask_of returned void".to_owned())?
                    .into_float_value();
                let rhs_mask = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_enum_mask_of"),
                        &[rhs.payload().into()],
                        "enum_in_rhs_mask",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_enum_mask_of returned void".to_owned())?
                    .into_float_value();
                let zero = state.f64_type.const_float(0.0);
                let lhs_ok = state
                    .builder
                    .build_float_compare(
                        inkwell::FloatPredicate::OGE,
                        lhs_mask,
                        zero,
                        "enum_in_lhs_ok",
                    )
                    .map_err(builder_error)?;
                let lm = float_to_i32(state, lhs_mask, "enum_in_lm")?;
                let rm = float_to_i32(state, rhs_mask, "enum_in_rm")?;
                let masked = state
                    .builder
                    .build_and(lm, rm, "enum_in_and")
                    .map_err(builder_error)?;
                let subset = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        masked,
                        lm,
                        "enum_in_subset",
                    )
                    .map_err(builder_error)?;
                let contained = state
                    .builder
                    .build_and(lhs_ok, subset, "enum_in_contained_rt")
                    .map_err(builder_error)?;
                let bit = match op {
                    ir::CmpOp::NotIn => {
                        let negated =
                            state.builder.build_not(contained, "enum_notin_rt");
                        negated.map_err(builder_error)?
                    }
                    _ => contained,
                };
                values.insert(
                    *dst,
                    RuntimeValue::new(
                        state
                            .builder
                            .build_unsigned_int_to_float(bit, state.f64_type, "enum_in_f64rt")
                            .map_err(builder_error)?,
                        tag_const(state, TAG_BOOL),
                    ),
                );
                return Ok(());
            }
            if matches!(op, ir::CmpOp::Eq | ir::CmpOp::Ne) {
                let triple = if tags.tag(*lhs_id) == ir::tags::Tag::Enum {
                    Some((lhs, rhs, *rhs_id))
                } else if tags.tag(*rhs_id) == ir::tags::Tag::Enum {
                    Some((rhs, lhs, *lhs_id))
                } else {
                    None
                };
                let other_is_number_known = |v: RuntimeValue<'_>, id: ir::ValueId| {
                    matches!(
                        v.tag().get_zero_extended_constant(),
                        Some(TAG_INT) | Some(TAG_FLOAT) | Some(TAG_BOOL)
                    ) || tags.tag(id) == ir::tags::Tag::Number
                };
                if let Some((member, other, other_id)) = triple {
                    if other_is_number_known(other, other_id) {
                        let kind = state
                            .builder
                            .build_call(
                                state.rt.get("pyib_enum_kind_of"),
                                &[member.payload().into()],
                                "enum_eq_kind",
                            )
                            .map_err(builder_error)?
                            .try_as_basic_value()
                            .basic()
                            .ok_or_else(|| "pyib_enum_kind_of returned void".to_owned())?
                            .into_int_value();
                        let mask = state
                            .builder
                            .build_call(
                                state.rt.get("pyib_enum_mask_of"),
                                &[member.payload().into()],
                                "enum_eq_mask",
                            )
                            .map_err(builder_error)?
                            .try_as_basic_value()
                            .basic()
                            .ok_or_else(|| "pyib_enum_mask_of returned void".to_owned())?
                            .into_float_value();
                        // Numeric kinds only: 1=IntEnum, 4=IntFlag.
                        let int_kind = state
                            .builder
                            .build_int_compare(
                                inkwell::IntPredicate::EQ,
                                kind,
                                state.i32_type.const_int(1, false),
                                "enum_eq_kind_int",
                            )
                            .map_err(builder_error)?;
                        let intflag_kind = state
                            .builder
                            .build_int_compare(
                                inkwell::IntPredicate::EQ,
                                kind,
                                state.i32_type.const_int(4, false),
                                "enum_eq_kind_intflag",
                            )
                            .map_err(builder_error)?;
                        let numeric = state
                            .builder
                            .build_or(int_kind, intflag_kind, "enum_eq_numeric")
                            .map_err(builder_error)?;
                        let value_eq = state
                            .builder
                            .build_float_compare(
                                inkwell::FloatPredicate::OEQ,
                                mask,
                                other.payload(),
                                "enum_eq_value",
                            )
                            .map_err(builder_error)?;
                        let mut equal = state
                            .builder
                            .build_and(numeric, value_eq, "enum_eq_both")
                            .map_err(builder_error)?;
                        if *op == ir::CmpOp::Ne {
                            equal = state.builder.build_not(equal, "enum_eq_ne").map_err(builder_error)?;
                        }
                        values.insert(
                            *dst,
                            RuntimeValue::new(
                                state
                                    .builder
                                    .build_unsigned_int_to_float(
                                        equal,
                                        state.f64_type,
                                        "enum_eq_f64",
                                    )
                                    .map_err(builder_error)?,
                                tag_const(state, TAG_BOOL),
                            ),
                        );
                        return Ok(());
                    }
                }
            }
            // DESIGN.md#enums Stage 3, equality and ordering: an `IntEnum`/`StrEnum`
            // member compares by its *value* against a non-member (`P.LOW ==
            // 1`, `S.A == "a"`, `P.LOW < P.HIGH`). Unwrap only when the other
            // side is not itself an enum member -- two members of a plain
            // `Enum` compare by identity, and unwrapping both would make
            // equal-valued members of different classes equal.
            let lhs_is_member = enum_const_member(state, lhs).is_some();
            let rhs_is_member = enum_const_member(state, rhs).is_some();
            let unwrap_orderings = matches!(
                op,
                ir::CmpOp::Lt | ir::CmpOp::Le | ir::CmpOp::Gt | ir::CmpOp::Ge
            );
            let mut lhs_op = tagged_by(lhs, tags, *lhs_id);
            let mut rhs_op = tagged_by(rhs, tags, *rhs_id);
            if !(lhs_is_member && rhs_is_member) || unwrap_orderings {
                if lhs_is_member {
                    if let Some((_, unwrapped)) = enum_const_member(state, lhs) {
                        lhs_op.known_tag = unwrapped.tag().get_zero_extended_constant();
                        lhs_op.runtime = unwrapped;
                        lhs_op.known_string_id = None;
                    }
                }
                if rhs_is_member {
                    if let Some((_, unwrapped)) = enum_const_member(state, rhs) {
                        rhs_op.known_tag = unwrapped.tag().get_zero_extended_constant();
                        rhs_op.runtime = unwrapped;
                        rhs_op.known_string_id = None;
                    }
                }
            }
            push_value_info(state, scratch, lhs_op)?;
            push_value_info(state, scratch, rhs_op)?;
            // `is` and `in` are not orderings and have their own emitters; the
            // oparg carries the negation, which is how `is not` and `not in`
            // reach the same two.
            match op {
                ir::CmpOp::Is | ir::CmpOp::IsNot | ir::CmpOp::In | ir::CmpOp::NotIn => {
                    let negated = matches!(op, ir::CmpOp::IsNot | ir::CmpOp::NotIn);
                    let mut instruction = placeholder_instruction("IS_OP", 0);
                    instruction.arg = Some(i64::from(negated));
                    if matches!(op, ir::CmpOp::Is | ir::CmpOp::IsNot) {
                        emit_is_op(state, scratch, &instruction)?;
                    } else {
                        emit_contains_op(state, scratch, &instruction)?;
                    }
                }
                // The lattice tags, handed down rather than re-derived: the
                // emitter's value stack goes through memory, so a constant tag
                // pushed here is a `load` by the time the gate reads it.
                _ => emit_compare_op_with(
                    state,
                    scratch,
                    op.symbol(),
                    lattice_is_numeric(tags.tag(*lhs_id))
                        && lattice_is_numeric(tags.tag(*rhs_id)),
                )?,
            }
            emit_propagation_check(state, scratch, &placeholder_instruction("COMPARE_OP", 0))?;
            let result = pop_value(state, scratch)?;
            values.insert(*dst, result);
        }
        ir::Inst::Un { dst, op, val } => {
            // Both parts negated, in registers, before the lookup an unboxed
            // operand would fail. `~` and `not` still refuse below.
            if *op == ir::UnOp::Neg
                && tags.tag(*val) == ir::tags::Tag::Complex
                && (unboxed_complex.contains(dst) || complex_parts.contains_key(val))
            {
                let (re, im) =
                    complex_parts_of(state, values, complex_parts, tags, *val, &func.name)?;
                let parts = (
                    state.builder.build_float_neg(re, "complex_re").map_err(builder_error)?,
                    state.builder.build_float_neg(im, "complex_im").map_err(builder_error)?,
                );
                deliver_complex(state, *dst, parts, unboxed_complex, complex_parts, values, region)?;
                return Ok(());
            }
            let operand = lookup(values, *val, &func.name)?;
            // `-v` and `~v` on an instance are its `__neg__` / `__invert__`.
            if let Some((name, opname)) = match op {
                ir::UnOp::Neg => Some(("__neg__", "UNARY_NEGATIVE")),
                ir::UnOp::Invert => Some(("__invert__", "UNARY_INVERT")),
                ir::UnOp::Not => None,
            } {
                let info = tagged_by(operand, tags, *val);
                let dunder = needs_instance_dunder(state, info, name);
                let arrays = state.uses_arrays() && info.known_tag.is_none();
                if dunder || arrays {
                    let missing = if *op == ir::UnOp::Neg { "bad operand type for unary -" } else { "bad operand type for unary ~" };
                    let negate = *op == ir::UnOp::Neg;
                    if !negate { refuse_bigint(state, operand, "bitwise inversion")?; }
                    let fallback = |state: &mut CompilerState<'ctx>, scratch: &mut UnitState<'ctx>| {
                            let scalar = |state: &mut CompilerState<'ctx>, scratch: &mut UnitState<'ctx>| {
                                emit_unary_number(state, scratch, operand, negate)
                            };
                            if !arrays { return scalar(state, scratch); }
                            // An untyped operand in a program with arrays may be
                            // one: `-self.data` inside `__neg__`.
                            let is_array = emit_tag_in(state, operand.tag(), &[TAG_ARRAY])?;
                            emit_branch_value(state, scratch, is_array, |state, _| {
                                if !negate { return super::numpy_builtins::emit_array_invert(state, operand); }
                                let id = state.builder.build_call(state.rt.get("pyib_array_unary"),
                                    &[operand.payload().into(), state.i32_type.const_zero().into()], "array_negative")
                                    .map_err(builder_error)?.try_as_basic_value().basic()
                                    .ok_or("array negative returned void")?.into_float_value();
                                Ok(RuntimeValue::new(id, tag_const(state, TAG_ARRAY)))
                            }, scalar)
                        };
                    let result = if dunder {
                        emit_instance_dunder(state, scratch, &placeholder_instruction(opname, 0),
                            info, name, &[], missing, fallback)?
                    } else {
                        fallback(state, scratch)?
                    };
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            if tags.tag(*val) == ir::tags::Tag::Array {
                if *op == ir::UnOp::Invert {
                    let result = super::numpy_builtins::emit_array_invert(state, operand)?;
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
                if *op == ir::UnOp::Neg {
                    let id = state.builder.build_call(state.rt.get("pyib_array_unary"),
                        &[operand.payload().into(), state.i32_type.const_zero().into()], "array_negative")
                        .map_err(builder_error)?.try_as_basic_value().basic()
                        .ok_or_else(|| "array negative returned void".to_owned())?.into_float_value();
                    let result = RuntimeValue::new(id, tag_const(state, TAG_ARRAY));
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // `-z` on a complex negates both parts through the table; `~z` has
            // no meaning and the invert arm below would read the row id as a
            // number, so it refuses before that.
            if tags.tag(*val) == ir::tags::Tag::Complex {
                if *op == ir::UnOp::Invert {
                    return Err("'~' on a complex is not supported".to_owned());
                }
                if *op == ir::UnOp::Not {
                    return Err("'not' on a complex is not supported".to_owned());
                }
                let id = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_complex_neg"),
                        &[operand.payload().into()],
                        "complex_neg",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_complex_neg returned void".to_owned())?
                    .into_float_value();
                region.track(state, *dst, RuntimeValue::new(id, tag_const(state, TAG_COMPLEX)))?;
                values.insert(
                    *dst,
                    RuntimeValue::new(id, tag_const(state, TAG_COMPLEX)),
                );
                return Ok(());
            }
            // `~flag` inverts within the bits the class claims, folding to a
            // composite (DESIGN.md#enums Stage 4): `~P.R` is `<P.W|X: 6>`.
            if *op == ir::UnOp::Invert {
                refuse_bigint(state, operand, "bitwise inversion")?;
                if let Some((qual, bits)) = enum_flag_const(state, operand) {
                    let claimed = enum_flag_claimed_bits(state, &qual);
                    let mask = claimed & !bits;
                    let class_index = state
                        .classes
                        .get(&qual)
                        .ok_or_else(|| format!("enum class '{qual}' vanished"))?
                        .index;
                    let packed = (class_index << 16) | ENUM_FLAG_COMPOSITE | mask;
                    values.insert(
                        *dst,
                        RuntimeValue::new(
                            state.f64_type.const_float(packed as f64),
                            tag_const(state, TAG_ENUM),
                        ),
                    );
                    return Ok(());
                }
                let result = emit_unary_number(state, scratch, operand, false)?;
                values.insert(*dst, result);
                return Ok(());
            }
            let result = match op {
                // Invert never reaches here: the arm above returns for every
                // operand shape it can see.
                ir::UnOp::Invert => unreachable!("invert handled above"),
                // `-x` keeps its operand's type, so `-1` stays an int.
                ir::UnOp::Neg => emit_unary_number(state, scratch, operand, true)?,
                ir::UnOp::Not => {
                    // Through the emitter's truthiness, so `not x` and `if x:`
                    // cannot disagree about what is falsy.
                    push_value(state, scratch, operand)?;
                    let info = pop_value_info(state, scratch)?;
                    let truthy = emit_truthy(state, scratch, info)?;
                    let falsy = state
                        .builder
                        .build_not(truthy, "ir_not")
                        .map_err(builder_error)?;
                    RuntimeValue::new(
                        state
                        .builder
                        .build_unsigned_int_to_float(falsy, state.f64_type, "ir_not_f64")
                        .map_err(builder_error)?,
                        tag_const(state, TAG_BOOL),
                    )
                }
            };
            values.insert(*dst, result);
        }
        // Pushed onto the scratch stack and handed to the emitter's own
        // builders, so the allocation and growth policy stay in one place.
        ir::Inst::Subscript { dst, container, index } => {
            refuse_bigint(state, lookup(values, *index, &func.name)?, "indexing")?;
            // An index loop's unpacking subscript: the container is the loop
            // *counter*, not a container at all, and the constant position
            // selects what it stands for. `enumerate(xs)` unpacks to
            // `(index, xs[index])` -- position 0 is the counter itself, tagged
            // `Int`, and position 1 reads the source at it. `zip(xs, ys)`
            // unpacks to `(xs[index], ys[index])` -- every position reads its
            // own source. Anything else on an index-loop element is a shape the
            // pre-scan excluded, so it cannot reach here.
            if let Some((counter, sources)) = index_loops.get(container).cloned() {
                let name = &func.name;
                let ordinal = lookup(values, *index, name)?
                    .payload()
                    .get_constant()
                    .map(|(raw, _)| raw as i64)
                    .ok_or_else(|| format!("{name}: index loop subscript is not constant"))?;
                let read = |state: &mut CompilerState<'ctx>,
                            scratch: &mut UnitState<'ctx>,
                            which: usize|
                 -> Result<RuntimeValue<'ctx>, String> {
                    let source = sources
                        .get(which)
                        .copied()
                        .ok_or_else(|| format!("{name}: index loop source missing"))?;
                    let position = float_to_i32(state, counter, "index_loop_ordinal")?;
                    emit_list_load_index(state, scratch, source, position)
                };
                let item = match (sources.len(), ordinal) {
                    // `for index, element in enumerate(xs)`: the counter is the
                    // index the source named.
                    (1, 0) => RuntimeValue::new(counter, tag_const(state, TAG_INT)),
                    (1, 1) => read(state, scratch, 0)?,
                    // `for x, y in zip(xs, ys)`: each position reads its own.
                    (2, 0) => read(state, scratch, 0)?,
                    (2, 1) => read(state, scratch, 1)?,
                    _ => return Err(format!("{name}: index loop subscript out of shape")),
                };
                values.insert(*dst, item);
                return Ok(());
            }
            let container_value = lookup(values, *container, &func.name)?;
            let index_value = lookup(values, *index, &func.name)?;
            // `Color["RED"]`: lookup by name on an enum class (DESIGN.md#enums Stage
            // 2). A compile-time string constant folds to the packed id; a
            // runtime string would need a probe chain over every name, which
            // this refuses by shape rather than emitting.
            let container_tag = tags.tag(*container);
            if matches!(
                container_tag,
                ir::tags::Tag::Class | ir::tags::Tag::Top | ir::tags::Tag::Bottom
            ) {
                if let Some(enum_cls) = enum_receiver_class(state, func, *container) {
                    let is_const_string = index_value.tag().get_zero_extended_constant()
                        == Some(TAG_STRING);
                    let text = is_const_string
                        .then(|| index_value.payload().get_constant())
                        .flatten()
                        .and_then(|(raw, _)| {
                            let id = raw as usize;
                            (raw >= 0.0
                                && raw.fract() == 0.0
                                && id < state.string_values.len())
                            .then(|| state.string_values[id].clone())
                        });
                    let Some(text) = text else {
                        return Err(
                            "enum subscript needs a constant member name".to_owned()
                        );
                    };
                    let info = state
                        .classes
                        .get(&enum_cls)
                        .ok_or_else(|| format!("enum class '{enum_cls}' vanished"))?;
                    let idx = info
                        .enum_all_names
                        .iter()
                        .find(|(name, _)| *name == text)
                        .map(|(_, idx)| *idx)
                        .ok_or_else(|| format!("'{}' has no member '{text}'", enum_cls.rsplit(':').next().unwrap_or(&enum_cls)))?;
                    let packed = (info.index << 16) | idx as u64;
                    values.insert(
                        *dst,
                        RuntimeValue::new(
                            state.f64_type.const_float(packed as f64),
                            tag_const(state, TAG_ENUM),
                        ),
                    );
                    return Ok(());
                }
            }
            if container_tag == ir::tags::Tag::Dict && (state.new_optimizations || dict_updates.values().any(|read| read == dst)) {
                let (result, entry) = emit_dict_load_key_index(
                    state,
                    scratch,
                    container_value,
                    index_value,
                    Some(&placeholder_instruction("BINARY_SUBSCR", 0)),
                )?;
                // A collections miss leaves `entry` at the miss sentinel even
                // though the read produced a value, so a store must not reuse it.
                if !state.uses_collections {
                    dict_indices.insert(*dst, entry);
                }
                let result = match known_tag_of(tags.tag(*dst)) {
                    Some(tag) => RuntimeValue::new(result.payload(), tag_const(state, tag)),
                    None => result,
                };
                values.insert(*dst, result);
                return Ok(());
            }
            push_value_info(state, scratch, tagged_by(container_value, tags, *container))?;
            push_value_info(state, scratch, tagged_by(index_value, tags, *index))?;
            emit_binary_subscr(state, scratch, &placeholder_instruction("BINARY_SUBSCR", 0))?;
            let result = pop_value(state, scratch)?;
            values.insert(*dst, result);
        }
        ir::Inst::SetSubscript { container, index, value } => {
            refuse_bigint(state, lookup(values, *index, &func.name)?, "index assignment")?;
            let value_v = lookup(values, *value, &func.name)?;
            let container_value = lookup(values, *container, &func.name)?;
            let index_value = lookup(values, *index, &func.name)?;
            if let Some(entry) = dict_updates
                .get(&inst_index)
                .and_then(|read| dict_indices.get(read))
            {
                return emit_dict_store_index(state, scratch, container_value, *entry, value_v);
            }
            // Value, container, index -- the order `emit_store_subscr` pops.
            push_value(state, scratch, value_v)?;
            push_value_info(state, scratch, tagged_by(container_value, tags, *container))?;
            push_value_info(state, scratch, tagged_by(index_value, tags, *index))?;
            emit_store_subscr(state, scratch, &placeholder_instruction("STORE_SUBSCR", 0))?;
        }
        ir::Inst::SetSlice { container, start, end, value, start_none, end_none } => {
            let container_value = lookup(values, *container, &func.name)?;
            let value_v = lookup(values, *value, &func.name)?;
            // The runtime helper walks the list tables, so both operands are
            // checked by lattice tag before any of it runs. An allow-list per
            // operand, because the refusal must be loud rather than a list
            // table indexed by a string id -- the same misroute a settled
            // receiver prevents on the read path.
            match tags.tag(*container) {
                ir::tags::Tag::List | ir::tags::Tag::Top | ir::tags::Tag::Bottom => {}
                other => {
                    return Err(format!(
                        "slice assignment into a {other:?} is not supported"
                    ));
                }
            }
            match tags.tag(*value) {
                ir::tags::Tag::List
                | ir::tags::Tag::Tuple
                | ir::tags::Tag::Top
                | ir::tags::Tag::Bottom => {}
                other => {
                    return Err(format!(
                        "slice assignment needs a list or a tuple, not a {other:?}"
                    ));
                }
            }
            let start_value = lookup(values, *start, &func.name)?;
            let end_value = lookup(values, *end, &func.name)?;
            refuse_bigint(state, start_value, "slice assignment bounds")?;
            refuse_bigint(state, end_value, "slice assignment bounds")?;
            let start_absent = emit_slice_bound_absent(state, start_value, *start_none)?;
            let end_absent = emit_slice_bound_absent(state, end_value, *end_none)?;
            state
                .builder
                .build_call(
                    state.rt.get("pyib_list_set_slice"),
                    &[
                        container_value.payload().into(),
                        start_value.payload().into(),
                        start_absent.into(),
                        end_value.payload().into(),
                        end_absent.into(),
                        value_v.payload().into(),
                    ],
                    "list_set_slice",
                )
                .map_err(builder_error)?;
        }
        ir::Inst::BuildConstKeyMap { dst, keys, values: items } => {
            for item in items {
                let value = lookup(values, *item, &func.name)?;
                push_value(state, scratch, value)?;
            }
            let keys_value = lookup(values, *keys, &func.name)?;
            push_value(state, scratch, keys_value)?;
            let mut instruction = placeholder_instruction("BUILD_CONST_KEY_MAP", 0);
            instruction.arg = Some(items.len() as i64);
            emit_build_const_key_map(state, scratch, &instruction)?;
            let result = pop_value(state, scratch)?;
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        ir::Inst::BuildSeq { dst, items, tuple } => {
            for item in items {
                let value = lookup(values, *item, &func.name)?;
                push_value(state, scratch, value)?;
            }
            let mut instruction = placeholder_instruction("BUILD_LIST", 0);
            instruction.arg = Some(items.len() as i64);
            let tag = if *tuple { TAG_TUPLE } else { TAG_LIST };
            emit_build_sequence(state, scratch, &instruction, tag)?;
            let result = pop_value(state, scratch)?;
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        ir::Inst::BuildMap { dst, pairs } => {
            for (key, value) in pairs {
                let key = lookup(values, *key, &func.name)?;
                let value = lookup(values, *value, &func.name)?;
                push_value(state, scratch, key)?;
                push_value(state, scratch, value)?;
            }
            let mut instruction = placeholder_instruction("BUILD_MAP", 0);
            instruction.arg = Some(pairs.len() as i64);
            emit_build_map(state, scratch, &instruction)?;
            let result = pop_value(state, scratch)?;
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        ir::Inst::BuildSet { dst, items } => {
            // Through a list, which is what `pyib_set_from_list` takes: the
            // members are already values here, and building the sequence the
            // emitter knows how to build keeps the deduplication and the
            // ordering in the one place that owns them.
            for item in items {
                let value = lookup(values, *item, &func.name)?;
                push_value(state, scratch, value)?;
            }
            let mut instruction = placeholder_instruction("BUILD_LIST", 0);
            instruction.arg = Some(items.len() as i64);
            emit_build_sequence(state, scratch, &instruction, TAG_LIST)?;
            let list = pop_value(state, scratch)?;
            let result = emit_set_from_list(state, list)?;
            // The list is dead the moment the set has copied its members, and
            // it is an allocation with no `ValueId` -- built inside this
            // instruction rather than by one of its own -- so the escape
            // analysis never saw it and no region will ever free it. That made
            // `{i, i + 1, i + 2}` in a loop inside a function leak the list
            // forever: 124 B/iter, the largest of the shapes probed for
            // DESIGN.md#memory's *Untracked intermediates*. Released here rather than
            // tracked because the proof is local and complete --
            // `pyib_set_from_list` copies each member and keeps nothing.
            state
                .builder
                .build_call(
                    state.rt.get("pyib_release_value"),
                    &[
                        list.payload().into(),
                        state.i32_type.const_int(TAG_LIST, false).into(),
                    ],
                    "",
                )
                .map_err(builder_error)?;
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        ir::Inst::SetAdd { set, value } => {
            let set = lookup(values, *set, &func.name)?;
            let element = lookup(values, *value, &func.name)?;
            let element = tagged_by(element, tags, *value);
            state
                .builder
                .build_call(
                    state.rt.get("pyib_set_add"),
                    &[
                        set.payload().into(),
                        element.runtime.payload().into(),
                        element.runtime.tag().into(),
                    ],
                    "ir_set_add",
                )
                .map_err(builder_error)?;
        }
        ir::Inst::SetUpdate { set, source } => {
            let set_value = lookup(values, *set, &func.name)?;
            let source_value = lookup(values, *source, &func.name)?;
            // Which of the two the source is decides which runtime function
            // this is, and a set literal takes the *sequence* one: CPython
            // folds `{1, 2, 3}` to a frozenset constant plus a `SET_UPDATE`,
            // and the bridge hands that constant over as a tuple.
            let from_sequence = matches!(
                known_tag_of(tags.tag(*source)),
                Some(TAG_LIST) | Some(TAG_TUPLE)
            );
            let name = match from_sequence {
                true => "pyib_set_update_from_list",
                false => "pyib_set_update",
            };
            state
                .builder
                .build_call(
                    state.rt.get(name),
                    &[set_value.payload().into(), source_value.payload().into()],
                    "ir_set_update",
                )
                .map_err(builder_error)?;
        }
        ir::Inst::ListExtend { list, source } => {
            let list = lookup(values, *list, &func.name)?;
            let source = lookup(values, *source, &func.name)?;
            emit_list_extend_method(state, scratch, list, source)?;
        }
        ir::Inst::ListAppend { list, value } => {
            let list = lookup(values, *list, &func.name)?;
            let element = lookup(values, *value, &func.name)?;
            emit_list_append_value(state, scratch, list, element)?;
        }
        ir::Inst::MakeRange { dst, start, end, step } => {
            for id in [start, end, step] {
                refuse_bigint(state, lookup(values, *id, &func.name)?, "range bounds")?;
            }
            let start = lookup(values, *start, &func.name)?.payload();
            let end = lookup(values, *end, &func.name)?.payload();
            let step = lookup(values, *step, &func.name)?.payload();
            ranges.insert(*dst, (start, end, step));
            // The value is a row in the range table, carrying all three bounds;
            // the row id is the payload, the way every other non-immediate
            // value indexes a table. `GetIter` keeps the compile-time side
            // channel for a range that stays in its block and reads the table
            // for one that crossed an edge -- see DESIGN.md, *A range's
            // payload*.
            let row = emit_range_new(state, start, end, step)?;
            let value = RuntimeValue::new(row, tag_const(state, TAG_RANGE));
            // The range table recycles its rows now, so a range built and
            // dropped inside a frame is the region's to hand back -- 24 bytes a
            // row that used to be kept for the life of the program, which a
            // comprehension over `range(3)` paid once per iteration.
            region.track(state, *dst, value)?;
            values.insert(*dst, value);
        }
        ir::Inst::GetIter { dst, iterable } => {
            let mut value = lookup(values, *iterable, &func.name)?;
            // An instance whose class defines `__iter__`: iterate what it
            // returns.
            if matches!(tags.tag(*iterable), ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                && value.tag().get_zero_extended_constant().is_none_or(|tag| tag == TAG_OBJECT)
            {
                if let Some(list) = emit_dunder_iter_list(state, scratch, value)? {
                    value = list;
                }
            }
            // A set has nothing to count between: its members sit in slots with
            // holes between them, and the hole pattern is the table's business.
            // So the walk is over a list of them, materialised once here -- the
            // same route the printer takes, which is what stops the two from
            // ever disagreeing about which members a set has.
            if tags.tag(*iterable) == ir::tags::Tag::Set {
                value = emit_set_to_list(state, value)?;
            }
            // A read-open file iterates its LINES: the snapshot `open()` slurped
            // is a string id, and this materialises it into a fresh list of
            // line strings, newline kept on the line it ends. The counted loop
            // below then works on it unchanged. Built once per `GET_ITER`,
            // which is once per loop the way bytecode is shaped.
            if tags.tag(*iterable) == ir::tags::Tag::File {
                let lines = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_str_file_lines"),
                        &[value.payload().into()],
                        "file_lines",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_str_file_lines returned void".to_owned())?
                    .into_float_value();
                value = RuntimeValue::new(lines, tag_const(state, TAG_LIST));
            }
            // A generator is already its own iterator: there is no length to
            // count to and no position to keep, only "step it again", which is
            // what `StepGen` does with the value this passes through. The
            // counted setup below would read its id as a list id.
            if tags.tag(*iterable) == ir::tags::Tag::Generator {
                values.insert(*dst, value);
                return Ok(());
            }
            // An enum class iterates its canonical members (DESIGN.md#enums Stage 2):
            // materialise them once as a list of packed `TAG_ENUM` values and
            // the counted loop below runs unchanged. Aliases are not in it,
            // which is the same answer `len(Color)` gives.
            if let Some(enum_cls) = enum_receiver_class(state, func, *iterable) {
                value = emit_enum_members_list(state, &enum_cls)?;
            }
            // An enum *value* — a composite like `P.R | P.W` most often —
            // iterates one single per set bit (DESIGN.md#enums Stage 4). The class is
            // only known at runtime, so the registry answers.
            if tags.tag(*iterable) == ir::tags::Tag::Enum {
                let list = state
                    .builder
                    .build_call(
                        state.rt.get("pyib_enum_members_of"),
                        &[value.payload().into()],
                        "enum_members_of",
                    )
                    .map_err(builder_error)?
                    .try_as_basic_value()
                    .basic()
                    .ok_or_else(|| "pyib_enum_members_of returned void".to_owned())?
                    .into_float_value();
                value = RuntimeValue::new(list, tag_const(state, TAG_LIST));
            }
            // An iterable the lattice could not settle, in a program where a
            // generator could arrive: the counted loop would read the generator
            // id as a list id and quietly iterate nothing, so the tag is checked
            // at runtime and the program stops instead. `emit_get_iter` emits
            // exactly this guard, and only for this one tag -- every other
            // unknown iterable still reaches the ordinary dispatch.
            //
            // A generator found this way -- `yield from child.walk()` where the
            // child came out of a dict -- is drained into a list, which the
            // counted loop then walks. That runs it to the end before the first
            // element is used: right for every finite generator, and the reason
            // an infinite one in this position does not stop.
            if !state.generators.is_empty() && known_tag_of(tags.tag(*iterable)).is_none() {
                let is_generator = state
                    .builder
                    .build_int_compare(
                        inkwell::IntPredicate::EQ,
                        value.tag(),
                        tag_const(state, TAG_GENERATOR),
                        "ir_iter_is_generator",
                    )
                    .map_err(builder_error)?;
                let original = value;
                value = emit_branch_value(state, scratch, is_generator,
                    |state, unit| emit_drain_generator(state, unit, original),
                    |_, _| Ok(original))?;
            }
            // The counted loop below walks six kinds natively: a list, tuple
            // or bytes by index, a str by character, a dict by key, a range
            // between its bounds. A kind settled as one of them keeps it, with
            // the tag made a constant so the per-element read specialises. A
            // kind settled as anything else -- an ndarray walks its leading
            // axis, a set or generator its elements, None or a number is not
            // iterable -- becomes the protocol's list or its TypeError. And an
            // iterable whose kind is only known at run time goes through
            // `pyib_value_iter_begin` below, which does both in one call and
            // hands back the bounds: the loop never guesses a kind, so an
            // array or a function can no longer be read as a list row.
            const COUNTED: [u64; 6] = [TAG_LIST, TAG_TUPLE, TAG_STRING, TAG_DICT, TAG_RANGE, TAG_BYTES];
            let settled = value
                .tag()
                .get_zero_extended_constant()
                .or_else(|| known_tag_of(tags.tag(*iterable)));
            let counted = settled.is_some_and(|tag| COUNTED.contains(&tag))
                || tags.tag(*iterable) == ir::tags::Tag::Range
                || ranges.contains_key(iterable)
                || enumerate_sources.contains_key(iterable);
            if let (true, Some(tag)) = (counted, settled) {
                value = RuntimeValue::new(value.payload(), tag_const(state, tag));
            } else if !counted && settled.is_some() {
                let list = emit_protocol_call(state, scratch, "pyib_value_iter_list", value)?;
                value = RuntimeValue::new(list, tag_const(state, TAG_LIST));
            }
            // A loop in a generator keeps its place in the frame. An alloca is
            // fresh on every resume, so a loop spanning a `yield` would start
            // over -- `degen` reserved three locals for exactly this, and a
            // generator's locals are frame slots.
            let frame_slots = degen
                .and_then(|degen| degen.iter_locals.get(dst))
                .map(|locals| locals.map(|local| slots[local.0 as usize].value));
            let (current_ptr, end_ptr, step_ptr) = match frame_slots {
                Some([current, end, step]) => (current, end, step),
                None => (
                    entry_alloca(state, state.f64_type, "ir_iter_current")?,
                    entry_alloca(state, state.f64_type, "ir_iter_end")?,
                    entry_alloca(state, state.f64_type, "ir_iter_step")?,
                ),
            };
            // A range counts between its own bounds; anything else counts from
            // zero to a length worked out by the same dispatch `emit_get_iter`
            // uses -- sequence by length, dict by key count, string by
            // character count.
            let (start, end, step) = match ranges.get(iterable).copied() {
                Some(bounds) => bounds,
                // A range that crossed an edge to get here: `ranges` only saw
                // the `MakeRange` that built it in this same function, and this
                // value is a different name for that range -- a local from
                // another block, a module global, a parameter, a phi. Its row
                // is in the range table, so the payload is a row id and the
                // bounds are a read away.
                None if tags.tag(*iterable) == ir::tags::Tag::Range => {
                    emit_range_bounds(state, value)?
                }
                None if value.tag().get_zero_extended_constant() == Some(TAG_RANGE) => {
                    emit_range_bounds(state, value)?
                }
                // Settled (and so a constant tag by now): counted from zero
                // to its length.
                None if value.tag().get_zero_extended_constant().is_some() => {
                    let end = emit_runtime_iter_end(state, scratch, value)?;
                    (state.f64_type.const_float(0.0), end, state.f64_type.const_float(1.0))
                }
                None => {
                    let (walked, bounds) = emit_protocol_iter_begin(state, scratch, value)?;
                    value = walked;
                    bounds
                }
            };
            // An index-loop `zip(xs, ys)` iterates to the *shorter* source,
            // which is what `pyib_zip2` would have built. The first source
            // sized the end above; the second clamps it.
            let end = match enumerate_sources.get(iterable).map(Vec::len) {
                Some(2) => {
                    let second = enumerate_sources.get(iterable).and_then(|sources| sources.get(1).copied());
                    let other = emit_runtime_iter_end(state, scratch, second.expect("two sources stored"))?;
                    let shorter = state
                        .builder
                        .build_float_compare(FloatPredicate::OLT, other, end, "zip_shorter")
                        .map_err(builder_error)?;
                    state
                        .builder
                        .build_select(shorter, other, end, "zip_iter_end")
                        .map_err(builder_error)?
                        .into_float_value()
                }
                _ => end,
            };
            state.builder.build_store(current_ptr, start).map_err(builder_error)?;
            state.builder.build_store(end_ptr, end).map_err(builder_error)?;
            state.builder.build_store(step_ptr, step).map_err(builder_error)?;
            iters.insert(
                *dst,
                IteratorSlots {
                    current_ptr,
                    end_ptr,
                    step_ptr,
                },
            );
            // The iterator *value* is the iterable itself, which is what the
            // emitter leaves on the stack and what `emit_iter_item` indexes.
            values.insert(*dst, value);
        }
        // `generator` is the lattice's business rather than this one's: the
        // emitters below already build a generator when the callee is one, and
        // the tag comes back on the value.
        ir::Inst::CallMethod { dst, obj, name, args, kwnames, .. }
            if is_context_call(name, args.len(), kwnames.len()) && tags.tag(*obj) != ir::tags::Tag::Object =>
        {
            let receiver = tagged_by(lookup(values, *obj, &func.name)?, tags, *obj);
            let bound = args.iter()
                .map(|arg| lookup(values, *arg, &func.name).map(|value| tagged_by(value, tags, *arg)))
                .collect::<Result<Vec<_>, _>>()?;
            let result = emit_context_protocol(state, scratch, name, receiver, &bound)?;
            values.insert(*dst, result);
        }
        ir::Inst::CallMethod { dst, obj, name, args, kwnames, .. }
            if is_attribute_store_call(name, args.len(), kwnames.len()) =>
        {
            let receiver = lookup(values, *obj, &func.name)?;
            let key = lookup(values, args[0], &func.name)?;
            let value = lookup(values, args[1], &func.name)?;
            let literal = const_str_of(func, args[0]);
            emit_attribute_store_protocol(state, scratch, tags.tag(*obj), receiver, literal.as_deref(), key, value,
                name == "__setattr__")?;
            values.insert(*dst, none_value(state));
        }
        ir::Inst::CallMethod { dst, obj, name, args, kwnames, .. } => {
            let mut receiver = lookup(values, *obj, &func.name)?;
            // `self.data.sum(axis=1)` in a class that defines its own `sum`:
            // the untyped receiver may be the ndarray it wraps. An array takes
            // the array method on a side arm that joins after this
            // instruction; everything else continues to the instance dispatch
            // below, which raises a TypeError where no class's method can take
            // these arguments instead of refusing the compile.
            if untyped_array_collision(state, tags.tag(*obj), name) && state.pending_compare_join.is_none() {
                let instruction = placeholder_instruction("CALL", 0);
                let bound = args.iter()
                    .map(|arg| lookup(values, *arg, &func.name).map(|value| tagged_by(value, tags, *arg)))
                    .collect::<Result<Vec<_>, _>>()?;
                let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
                    .ok_or("method call outside a function")?;
                let payload = entry_alloca(state, state.f64_type, "collision_payload")?;
                let tag = entry_alloca(state, state.i32_type, "collision_tag")?;
                let array_bb = state.context.append_basic_block(function, "collision_array");
                let rest_bb = state.context.append_basic_block(function, "collision_instance");
                let join = state.context.append_basic_block(function, "collision_join");
                let is_array = emit_tag_in(state, receiver.tag(), &[TAG_ARRAY])?;
                state.builder.build_conditional_branch(is_array, array_bb, rest_bb).map_err(builder_error)?;
                state.builder.position_at_end(array_bb);
                push_value(state, scratch, RuntimeValue::new(receiver.payload(), tag_const(state, TAG_ARRAY)))?;
                // An array method that cannot take this call's arguments --
                // `self.var(dim, keepdim, unbiased)` on the wrapper -- is
                // refused by its emitter before it builds anything; on this
                // side arm that is CPython's TypeError at run time, not a
                // refused program.
                if emit_array_method(state, scratch, &instruction, name, bound, kwnames).is_err() {
                    if !block_has_terminator(state) {
                        if state.uses_exceptions {
                            emit_raise_builtin(state, scratch, &instruction, EXC_CODE_TYPE,
                                "method cannot bind these arguments")?;
                        } else {
                            emit_trap(state, "pyib: method cannot bind these arguments")?;
                        }
                    }
                } else if !block_has_terminator(state) {
                    let result = pop_value(state, scratch)?;
                    state.builder.build_store(payload, result.payload()).map_err(builder_error)?;
                    state.builder.build_store(tag, result.tag()).map_err(builder_error)?;
                    state.builder.build_unconditional_branch(join).map_err(builder_error)?;
                }
                state.pending_compare_join = Some((join, payload, tag));
                state.builder.position_at_end(rest_bb);
                if !crate::compiler::objects::any_class_binds(state, name, args.len(), kwnames) {
                    if state.uses_exceptions {
                        emit_raise_builtin(state, scratch, &instruction, EXC_CODE_TYPE,
                            "method cannot bind these arguments")?;
                    } else {
                        emit_trap(state, "pyib: method cannot bind these arguments")?;
                    }
                    values.insert(*dst, none_value(state));
                    return Ok(());
                }
            }
            // `dict.fromkeys(iterable, value=None)` on the `dict` class itself.
            if name == "fromkeys" && kwnames.is_empty() && (1..=2).contains(&args.len())
                && class_ref_name(func, *obj).as_deref() == Some("$builtins:dict")
            {
                let source = lookup(values, args[0], &func.name)?;
                let items = emit_protocol_call(state, scratch, "pyib_value_iter_list", source)?;
                let value = match args.get(1) {
                    Some(arg) => lookup(values, *arg, &func.name)?,
                    None => none_value(state),
                };
                let out = state.builder.build_call(state.rt.get("pyib_dict_fromkeys"), &[
                    items.into(), value.payload().into(), value.tag().into(),
                ], "dict_fromkeys").map_err(builder_error)?.try_as_basic_value().basic()
                    .ok_or("pyib_dict_fromkeys returned void")?.into_float_value();
                let result = RuntimeValue::new(out, tag_const(state, TAG_DICT));
                region.track(state, *dst, result)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // `del c[k]` (lowered as `c.__delitem__(k)`): the runtime protocol
            // for every builtin container and builtin-based instance, unless
            // a class here defines `__delitem__` and the receiver may be one
            // of its instances -- then an instance dispatches to it.
            if name == "__delitem__" && args.len() == 1 {
                let key = lookup(values, args[0], &func.name)?;
                let user = state.uses_objects() && state.is_method_name(name)
                    && matches!(tags.tag(*obj), ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom);
                let protocol = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
                    emit_attribute_call(state, unit, "pyib_value_delitem", &[
                        receiver.payload().into(), receiver.tag().into(), key.payload().into(), key.tag().into(),
                    ])?;
                    Ok(none_value(state))
                };
                let result = if user {
                    let instruction = placeholder_instruction("CALL", 0);
                    let key_info = tagged_by(key, tags, args[0]);
                    let is_object = emit_tag_in(state, receiver.tag(), &[TAG_OBJECT])?;
                    emit_branch_value(state, scratch, is_object, |state, unit| {
                        push_value(state, unit, receiver)?;
                        emit_method_call(state, unit, &instruction, name, &[key_info], None, None)?;
                        pop_value(state, unit)
                    }, protocol)?
                } else {
                    protocol(state, scratch)?
                };
                values.insert(*dst, result);
                return Ok(());
            }
            // A list or dict method on a value whose type is not known, in a
            // program with list or dict subclasses: an instance with such a
            // base stands in for its base, which the tag dispatch below then
            // takes like any list or dict.
            if matches!(tags.tag(*obj), ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                && !state.is_method_name(name)
                && builtin_base_method_kinds(state, name).is_some()
                && !untyped_dict_base_method(state, tags.tag(*obj), name)
            {
                let out_tag = entry_alloca(state, state.i32_type, "unwrapped_base_tag")?;
                let payload = state.builder.build_call(state.rt.get("pyib_builtin_base_or_self"), &[
                    receiver.payload().into(), receiver.tag().into(), out_tag.into(),
                ], "unwrapped_base").map_err(builder_error)?.try_as_basic_value().basic()
                    .ok_or("pyib_builtin_base_or_self returned void")?.into_float_value();
                let tag = state.builder.build_load(state.i32_type, out_tag, "unwrapped_base_tag_value")
                    .map_err(builder_error)?.into_int_value();
                receiver = RuntimeValue::new(payload, tag);
            }
            // Tagged, like the stdlib call arm below: an emitter that has to
            // tell one argument *shape* from another has nothing else to read.
            // It is what routes `writer.writerow(mapping)` to the DictWriter
            // path instead of handing a dict's id to the list one.
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| {
                    lookup(values, *arg, &func.name).map(|value| tagged_by(value, tags, *arg))
                })
                .collect::<Result<Vec<_>, _>>()?;
            if let Some(property) = name.strip_prefix("$pyib$set$") {
                let instruction = placeholder_instruction("STORE_ATTR", 0);
                emit_property_modify(state, scratch, &instruction, property, receiver, Some(bound[0]))?;
                values.insert(*dst, none_value(state));
                return Ok(());
            }
            if let Some(property) = name.strip_prefix("$pyib$del$") {
                let instruction = placeholder_instruction("DELETE_ATTR", 0);
                emit_property_modify(state, scratch, &instruction, property, receiver, None)?;
                values.insert(*dst, none_value(state));
                return Ok(());
            }
            // A dict method on a value that may be a dict subclass instance:
            // an instance takes its base dict, anything else stays itself,
            // and the ordinary dict method runs on the result.
            if untyped_dict_base_method(state, tags.tag(*obj), name) {
                let instruction = placeholder_instruction("CALL", 0);
                let is_object = emit_tag_in(state, receiver.tag(), &[TAG_OBJECT])?;
                let target = emit_branch_value(state, scratch, is_object, |state, unit| {
                    let text = state.builder.build_global_string_ptr(name, "dict_method_name").map_err(builder_error)?;
                    let name_value = state.builder.build_call(state.rt.get("pyib_str_new"), &[
                        text.as_pointer_value().into(), state.i32_type.const_int(name.len() as u64, false).into(),
                    ], "dict_method_name_value").map_err(builder_error)?.try_as_basic_value().basic()
                        .ok_or("pyib_str_new returned void")?.into_float_value();
                    let base = emit_attribute_call(state, unit, "pyib_dict_base_for", &[
                        receiver.payload().into(), receiver.tag().into(), name_value.into(),
                    ])?;
                    Ok(RuntimeValue::new(base, tag_const(state, TAG_DICT)))
                }, |_, _| Ok(receiver))?;
                push_value(state, scratch, target)?;
                emit_dict_method(state, scratch, &instruction, name, bound)?;
                let result = pop_value(state, scratch)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // A dict or list method on a dict or list subclass instance whose
            // class does not define it: the method of the instance's base.
            if dict_base_method(state, tags.tag(*obj), name) || list_base_method(state, tags.tag(*obj), name) {
                let instruction = placeholder_instruction("CALL", 0);
                let kinds = builtin_base_method_kinds(state, name).unwrap_or((false, true));
                let result = emit_builtin_base_method(state, scratch, &instruction, receiver, name, bound, kinds)?;
                region.track(state, *dst, result)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // A single reaching constructor proves the receiver's exact class.
            if state.new_optimizations && tags.tag(*obj) == ir::tags::Tag::Object {
                let definition = origins.of(*obj).unwrap_or(*obj);
                let class = func.blocks.iter().flat_map(|b| &b.insts).find_map(|i| {
                    if let ir::Inst::Construct { dst, class, .. } = i {
                        (*dst == definition).then_some(class)
                    } else { None }
                });
                if let Some(class) = class {
                    let class = resolve_ir_name(state, &scratch.module, class);
                    if state.member_binding(name)? == MemberBinding::Instance {
                        if let Some(callee) = state.resolve_member(&class, name, false) {
                            let mut call_args = vec![tagged(receiver)]; call_args.extend_from_slice(&bound);
                            let instruction = placeholder_instruction("CALL", 0);
                            let result = emit_method_implementation(state, scratch, &instruction, &callee, &call_args, keywords(kwnames))?;
                            emit_propagation_check(state, scratch, &instruction)?;
                            region.track(state, *dst, result)?;
                            values.insert(*dst, result);
                            return Ok(());
                        }
                    }
                }
            }
            if untyped_array_method(state, tags.tag(*obj), name) {
                let instruction = placeholder_instruction("CALL", 0);
                let other = method_kind(state, tags.tag(*obj), name);
                emit_untyped_array_method(state, scratch, &instruction, name, receiver, bound,
                    kwnames, other)?;
                let result = pop_value(state, scratch)?;
                region.track(state, *dst, result)?;
                values.insert(*dst, result);
                return Ok(());
            }
            // An untyped receiver, and a name that is a builtin method but
            // also an instance attribute somewhere: an instance takes the
            // runtime method path (which calls a callable stored there), any
            // other value its builtin method.
            if matches!(tags.tag(*obj), ir::tags::Tag::Top | ir::tags::Tag::Bottom) && kwnames.is_empty() {
                if let Some(kind) = attribute_shadowed_builtin_kind(state, name) {
                    let instruction = placeholder_instruction("CALL", 0);
                    let is_object = emit_tag_in(state, receiver.tag(), &[TAG_OBJECT])?;
                    let builtin_args = bound.clone();
                    let result = emit_branch_value(state, scratch, is_object,
                        |state, unit| emit_runtime_method_call(state, unit, &instruction, name, receiver, &bound,
                            None, None, None),
                        |state, unit| {
                            push_value(state, unit, receiver)?;
                            emit_builtin_method(state, unit, &instruction, name, kind, builtin_args, &[])?;
                            pop_value(state, unit)
                        })?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // All four emitters pop the receiver off the stack and push their
            // result, so the shape is the same whichever one this is.
            push_value(state, scratch, receiver)?;
            let instruction = placeholder_instruction("CALL", 0);
            match method_kind(state, tags.tag(*obj), name) {
                Some(BuiltinMethod::Str) => {
                    emit_string_method(state, scratch, &instruction, name, bound, kwnames)?
                }
                // `count`/`index` on a receiver whose type only the runtime
                // knows: one emitter, branching on the tag.
                Some(BuiltinMethod::Shared) => {
                    emit_shared_method(state, scratch, &instruction, name, bound)?
                }
                // The template is the receiver and has to be a constant, which
                // `can_emit` already checked; the emitter pops it and reads all
                // the arguments.
                Some(BuiltinMethod::Format) => {
                    let template = pop_value_info(state, scratch)?;
                    let formatted = emit_string_format(state, &instruction, template, &bound)?;
                    push_value(state, scratch, formatted)?
                }
                Some(BuiltinMethod::List) => {
                    emit_list_method(state, scratch, &instruction, name, bound)?
                }
                Some(BuiltinMethod::Dict) => {
                    emit_dict_method(state, scratch, &instruction, name, bound)?
                }
                Some(BuiltinMethod::Set) => {
                    emit_set_method(state, scratch, &instruction, name, bound)?
                }
                Some(BuiltinMethod::NumpyDtype) => {
                    emit_numpy_dtype_method(state, scratch, &instruction, name, bound)?
                }
                Some(BuiltinMethod::Array) => {
                    emit_array_method(state, scratch, &instruction, name, bound, kwnames)?
                }
                // The receiver comes off the scratch stack the way every other
                // builtin method's does, and the helper takes it explicitly.
                // The file was read in full at `open`, so `read` is a retag
                // and `close` has nothing to do -- the same two answers the
                // emitter's `CallTarget::FileMethod` arm gives.
                // `add_argument(...)` takes its arguments by keyword, and the
                // registry reads the names off the instruction, so the receiver
                // has to arrive as the full `StackValueInfo` -- the parser id
                // rides on it, not on the tag.
                Some(BuiltinMethod::Argparser) => {
                    let mut receiver_info = pop_value_info(state, scratch)?;
                    // The id rides on the receiver info, and it comes from the
                    // definition this use resolves to rather than from the
                    // payload -- which by now may be a load out of a global.
                    // `can_emit` has already established there is one.
                    receiver_info.known_argparser_id = origins
                        .of(*obj)
                        .and_then(|origin| argparsers.get(&origin).copied());
                    // `add_argument`'s names are registered at compile time, so
                    // each has to be an interned constant rather than a value.
                    // The lattice says which arguments are strings and the
                    // payload says which id, which is the same pair
                    // `emit_store_local` reads on the emitter's path.
                    let named: Vec<StackValueInfo<'ctx>> = args
                        .iter()
                        .zip(bound.iter())
                        .map(|(arg, info)| StackValueInfo {
                            known_string_id: match tags.tag(*arg) {
                                ir::tags::Tag::Str => {
                                    const_string_id(state, info.runtime.payload())
                                }
                                _ => None,
                            },
                            ..*info
                        })
                        .collect();
                    let value = emit_argparser_method(
                        state,
                        scratch,
                        &instruction,
                        name,
                        receiver_info,
                        &named,
                        &[],
                    )?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::File) => {
                    let receiver = pop_value(state, scratch)?;
                    if !bound.is_empty() {
                        return Err(format!("file.{name}() takes no arguments"));
                    }
                    let value = match name.as_str() {
                        "close" => none_value(state),
                        _ => RuntimeValue::new(
                            receiver.payload(),
                            tag_const(state, TAG_STRING),
                        ),
                    };
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::WFile) => {
                    let receiver = pop_value(state, scratch)?;
                    let value = emit_wfile_method(
                        state,
                        scratch,
                        &instruction,
                        name,
                        receiver,
                        &bound,
                    )?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Pattern) => {
                    let receiver = pop_value(state, scratch)?;
                    let value =
                        emit_pattern_method(state, scratch, &instruction, name, receiver, &bound)?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Match) => {
                    let receiver = pop_value(state, scratch)?;
                    let value =
                        emit_match_method(state, scratch, &instruction, name, receiver, &bound)?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::CsvWriter) => {
                    let receiver = pop_value(state, scratch)?;
                    // The delimiter the writer was built with, defaulting to the
                    // excel comma when none was given. Looked up through the
                    // definition `*obj` resolves to, the same route the argparser
                    // id takes.
                    let delimiter = origins
                        .of(*obj)
                        .and_then(|origin| csv_delimiters.get(&origin).copied())
                        .unwrap_or(b',' as u64);
                    let value =
                        emit_csv_writer_method(state, &instruction, name, receiver, &bound, delimiter)?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Bytes) => {
                    let receiver = pop_value(state, scratch)?;
                    emit_receiver_tag_guard(state, scratch, &instruction, receiver, TAG_BYTES)?;
                    let value = emit_bytes_method(
                        state,
                        scratch,
                        &instruction,
                        name,
                        receiver,
                        &bound,
                        keywords(kwnames).unwrap_or(&[]),
                    )?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Path) => {
                    let receiver = pop_value(state, scratch)?;
                    emit_receiver_tag_guard(state, scratch, &instruction, receiver, TAG_PATH)?;
                    let value = emit_path_method(
                        state,
                        scratch,
                        &instruction,
                        name,
                        receiver,
                        &bound,
                        keywords(kwnames).unwrap_or(&[]),
                    )?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Widget) => {
                    let receiver = pop_value(state, scratch)?;
                    let value = emit_widget_method(state, name, receiver, &bound, keywords(kwnames).unwrap_or(&[]))?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Var) => {
                    let receiver = pop_value(state, scratch)?;
                    let value = emit_var_method(state, name, receiver, &bound, keywords(kwnames).unwrap_or(&[]))?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Image) => {
                    let receiver = pop_value(state, scratch)?;
                    let value = emit_image_method(state, name, receiver, &bound)?;
                    push_value(state, scratch, value)?
                }
                Some(BuiltinMethod::Generator) => {
                    let receiver = pop_value(state, scratch)?;
                    let value = emit_generator_method(
                        state,
                        scratch,
                        &instruction,
                        name,
                        receiver,
                        &bound,
                    )?;
                    push_value(state, scratch, value)?
                }
                None => {
                    // `C.m()`: the receiver is a class the call named, and the
                    // name is right here in the IR -- the lowerer turned the
                    // class callee into a `ClassRef` value for exactly this.
                    let named_class = (tags.tag(*obj) == ir::tags::Tag::Class)
                        .then(|| class_ref_name(func, *obj))
                        .flatten()
                        .map(|name| resolve_ir_name(state, &scratch.module, &name));
                    // A name a builtin claims too, on a receiver the lattice
                    // could not settle: the runtime tag decides, because
                    // nothing here can. `can_emit` has already refused the
                    // names no single builtin claims.
                    let ambiguous = named_class.is_none()
                        && known_tag_of(tags.tag(*obj)).is_none()
                        && ir::builtins::any_type_has_member(name);
                    match ambiguous
                        .then(|| dispatchable_builtin(state, name, bound.len()))
                        .flatten()
                    {
                        Some(kind) => emit_object_or_builtin_method(
                            state,
                            scratch,
                            &instruction,
                            name,
                            kind,
                            receiver,
                            &bound,
                            keywords(kwnames),
                        )?,
                        None => emit_method_call(
                            state,
                            scratch,
                            &instruction,
                            name,
                            &bound,
                            keywords(kwnames),
                            named_class.as_deref(),
                        )?,
                    }
                }
            }
            let result = pop_value(state, scratch)?;
            emit_propagation_check(state, scratch, &instruction)?;
            // A builtin method that builds a fresh value (`s.upper()`, `xs.split()`)
            // is this frame's allocation; the rest hand back a value, which
            // `track` ignores because their `dst` is not a temporary.
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        ir::Inst::Construct { dst, class, args, kwnames } => {
            let qualname = resolve_ir_name(state, &scratch.module, class);
            // `Color(1)` on an enum class is lookup by value, not construction
            // (DESIGN.md#enums Stage 2). One positional argument; anything else is a
            // refusal naming the shape.
            if state.is_enum(&qualname) {
                if !kwnames.is_empty() || args.len() != 1 {
                    return Err(format!(
                        "'{}' is an enum: lookup takes exactly one positional value",
                        class
                    ));
                }
                let arg = lookup(values, args[0], &func.name)?;
                let result = emit_enum_call_by_value(state, &qualname, arg)?;
                values.insert(*dst, result);
                return Ok(());
            }
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| lookup(values, *arg, &func.name).map(tagged))
                .collect::<Result<Vec<_>, _>>()?;
            let instruction = placeholder_instruction("CALL", 0);
            // Pushes the instance rather than returning it, so it comes back off
            // the scratch stack.
            emit_instantiate(
                state,
                scratch,
                &instruction,
                &qualname,
                &bound,
                keywords(kwnames),
            )?;
            let result = pop_value(state, scratch)?;
            // `__init__` can raise, and a callee that did has to redirect here
            // exactly as it would from the emitter.
            emit_propagation_check(state, scratch, &instruction)?;
            // After the propagation check, so an instance whose `__init__`
            // raised is not tracked: that frame leaves by the handler edge
            // rather than through `Return`, and its region is never exited.
            region.track_instance(state, scratch, *dst, result)?;
            values.insert(*dst, result);
        }
        ir::Inst::ClassRef { dst, name } => {
            // A class travelling as a value is its id under `TAG_CLASS` -- the
            // same pair the emitter pushes for `Held = Dog` and `return Cat`,
            // and what a `CallValue`'s runtime switch dispatches on.
            let qualname = resolve_ir_name(state, &scratch.module, name);
            let index = match ir::builtin_types::BuiltinType::from_ref(name) {
                Some(ty) => ty.index(),
                None => state.classes.get(&qualname)
                    .ok_or_else(|| format!("'{name}' is not a class this program defines"))?.index,
            };
            values.insert(
                *dst,
                RuntimeValue::new(
                    state.f64_type.const_float(index as f64),
                    tag_const(state, TAG_CLASS),
                ),
            );
        }
        // A function travelling as a value -- `f = work`, `return work` -- is its
        // compile-time index under `TAG_FUNCTION`, the same shape `ClassRef` uses.
        ir::Inst::FunctionRef { dst, func: qualname } => {
            let index = *state
                .function_indices
                .get(qualname)
                .ok_or_else(|| format!("'{qualname}' has no function index"))?;
            values.insert(
                *dst,
                RuntimeValue::new(
                    state.f64_type.const_float(index as f64),
                    tag_const(state, TAG_FUNCTION),
                ),
            );
        }
        ir::Inst::CallStatic { dst, func: callee, args, kwnames } => {
            let qualname = resolve_ir_name(state, &scratch.module, callee);
            if !state.functions.contains_key(&qualname) {
                return Err(format!("IR call target '{callee}' is not a compiled unit"));
            }
            // The native-integer variant, when there is one and this call site
            // can prove its arguments are integers. Everything inside the
            // variant then stays in `i64` -- including its recursive calls,
            // which is where the win is: converting per operation would cost
            // more than the double arithmetic it replaced.
            if let Some(result) =
                emit_int_variant_call(state, &qualname, args, kwnames, values, tags, &func.name)?
            {
                values.insert(*dst, result);
                return Ok(());
            }
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| lookup(values, *arg, &func.name).map(tagged))
                .collect::<Result<Vec<_>, _>>()?;
            let instruction = placeholder_instruction("CALL", 0);
            let result = emit_direct_call(
                state,
                scratch,
                &instruction,
                &qualname,
                &bound,
                keywords(kwnames),
            )?;
            // A callee that raised has to redirect here exactly as it would
            // from the emitter, or an exception would be swallowed.
            emit_propagation_check(state, scratch, &instruction)?;
            values.insert(*dst, result);
        }
        // `super().name(...)`: the base's implementation, called directly with
        // this method's own receiver.
        //
        // Resolved here rather than at lowering because the MRO lives with the
        // class table. The walk starts at the *bases* rather than at the class,
        // which is the whole difference between this and an ordinary method
        // call -- starting at the class would find this very method and recurse
        // until the stack ran out.
        // `C.name(obj, ...)`: the implementation `C` has or inherits, called
        // directly with `obj` as its `self` -- the walk starts at `C` itself,
        // where `super()`'s starts at the bases.
        ir::Inst::CallSuper { dst, obj, name, args, kwnames, class: Some(class) } => {
            let qualname = resolve_ir_name(state, &scratch.module, class);
            let target = state
                .resolve_member(&qualname, name, false)
                .ok_or_else(|| format!("'{class}.{name}(...)': '{class}' has no method '{name}'"))?;
            let mut bound: Vec<StackValueInfo<'ctx>> = vec![tagged(lookup(values, *obj, &func.name)?)];
            for arg in args {
                bound.push(tagged(lookup(values, *arg, &func.name)?));
            }
            let instruction = placeholder_instruction("CALL", 0);
            let result = emit_method_implementation(state, scratch, &instruction, &target, &bound, keywords(kwnames))?;
            emit_propagation_check(state, scratch, &instruction)?;
            values.insert(*dst, result);
        }
        ir::Inst::CallSuper { dst, obj, name, args, kwnames, .. }
            if raw_super_setattr(state, func, name, args.len(), kwnames.len()) =>
        {
            let receiver = lookup(values, *obj, &func.name)?;
            let key = lookup(values, args[0], &func.name)?;
            let value = lookup(values, args[1], &func.name)?;
            let literal = const_str_of(func, args[0]);
            emit_attribute_store_protocol(state, scratch, tags.tag(*obj), receiver, literal.as_deref(), key, value, false)?;
            values.insert(*dst, none_value(state));
        }
        ir::Inst::CallSuper { dst, obj, name, args, kwnames, class: None } => {
            let Some(class) = func.name.rsplit_once('.').map(|(class, _)| class.to_owned()) else {
                return Err(format!("{}: super() outside a method", func.name));
            };
            let Some(info) = state.classes.get(&class) else {
                return Err(format!("super() in '{class}', which is not a class here"));
            };
            if info.bases.is_empty() {
                return Err(format!("super() in '{class}', which has no base class"));
            }
            if state.runtime_method_names.contains(name) {
                let receiver = lookup(values, *obj, &func.name)?;
                let bound: Vec<_> = args.iter().map(|arg| lookup(values, *arg, &func.name).map(tagged))
                    .collect::<Result<_, _>>()?;
                let result = emit_runtime_method_call(state, scratch, &placeholder_instruction("CALL", 0), name,
                    receiver, &bound, keywords(kwnames), None, Some(&class))?;
                emit_propagation_check(state, scratch, &placeholder_instruction("CALL", 0))?;
                values.insert(*dst, result);
                return Ok(());
            }
            let resolved = info
                .bases
                .clone()
                .iter()
                .find_map(|base| state.resolve_member(base, name, false));
            // `super().name(...)` reaching `list` or `dict` itself.
            if resolved.is_none() && name != "__init__" {
                if let Some(kind) = builtin_base_super(info, name) {
                    let receiver = lookup(values, *obj, &func.name)?;
                    let bound: Vec<_> = args.iter().map(|arg| lookup(values, *arg, &func.name).map(tagged))
                        .collect::<Result<_, _>>()?;
                    if !kwnames.is_empty() {
                        return Err(format!("super().{name}() in '{class}' with keywords is not supported"));
                    }
                    let expect = |count: usize| -> Result<(), String> {
                        if bound.len() == count { Ok(()) } else {
                            Err(format!("super().{name}() in '{class}' expects {count} argument(s)"))
                        }
                    };
                    let instruction = placeholder_instruction("CALL", 0);
                    let result = match name.as_str() {
                        "__getitem__" => {
                            expect(1)?;
                            emit_protocol_getitem(state, scratch, receiver, bound[0].runtime)?
                        }
                        "__setitem__" => {
                            expect(2)?;
                            emit_protocol_setitem(state, scratch, receiver, bound[0].runtime, bound[1].runtime)?;
                            none_value(state)
                        }
                        "__contains__" => {
                            expect(1)?;
                            let found = emit_protocol_contains(state, scratch, receiver, bound[0].runtime)?;
                            let bit = state.builder.build_unsigned_int_to_float(found, state.f64_type, "super_contains")
                                .map_err(builder_error)?;
                            RuntimeValue::new(bit, tag_const(state, TAG_BOOL))
                        }
                        "__len__" => {
                            expect(0)?;
                            let length = emit_protocol_call(state, scratch, "pyib_value_len", receiver)?;
                            RuntimeValue::new(length, tag_const(state, TAG_INT))
                        }
                        _ => {
                            let (helper, tag) = if kind == ir::tags::Tag::List {
                                ("pyib_list_base_for", TAG_LIST)
                            } else {
                                ("pyib_dict_base_for", TAG_DICT)
                            };
                            let text = state.builder.build_global_string_ptr(name, "super_method_name").map_err(builder_error)?;
                            let name_value = state.builder.build_call(state.rt.get("pyib_str_new"), &[
                                text.as_pointer_value().into(), state.i32_type.const_int(name.len() as u64, false).into(),
                            ], "super_method_name_value").map_err(builder_error)?.try_as_basic_value().basic()
                                .ok_or("pyib_str_new returned void")?.into_float_value();
                            let base = emit_attribute_call(state, scratch, helper, &[
                                receiver.payload().into(), receiver.tag().into(), name_value.into(),
                            ])?;
                            let base = RuntimeValue::new(base, tag_const(state, tag));
                            if matches!(name.as_str(), "__repr__" | "__str__") {
                                expect(0)?;
                                let text = state.builder.build_call(state.rt.get("pyib_repr_of"), &[
                                    base.payload().into(), base.tag().into(),
                                ], "super_repr").map_err(builder_error)?.try_as_basic_value().basic()
                                    .ok_or("pyib_repr_of returned void")?.into_float_value();
                                RuntimeValue::new(text, tag_const(state, TAG_STRING))
                            } else {
                                push_value_info(state, scratch, StackValueInfo {
                                    runtime: base,
                                    known_tag: Some(tag),
                                    known_string_id: None,
                                    known_argparser_id: None,
                                    known_global_name: None,
                                })?;
                                if kind == ir::tags::Tag::List {
                                    emit_list_method(state, scratch, &instruction, name, bound)?;
                                } else {
                                    emit_dict_method(state, scratch, &instruction, name, bound)?;
                                }
                                pop_value(state, scratch)?
                            }
                        }
                    };
                    region.track(state, *dst, result)?;
                    values.insert(*dst, result);
                    return Ok(());
                }
            }
            // `super().__init__(iterable)` reaching `list` itself.
            if resolved.is_none() && info.list_base && name == "__init__" {
                let receiver = lookup(values, *obj, &func.name)?;
                if args.len() > 1 || !kwnames.is_empty() {
                    return Err(format!("list.__init__ in '{class}' takes at most one positional argument"));
                }
                let source = match args.first() {
                    Some(arg) => lookup(values, *arg, &func.name)?,
                    None => none_value(state),
                };
                emit_attribute_call(state, scratch, "pyib_list_base_update", &[
                    receiver.payload().into(), source.payload().into(), source.tag().into(),
                ])?;
                values.insert(*dst, none_value(state));
                return Ok(());
            }
            // `super().__init__(source, **kw)` reaching `dict` itself: the
            // instance's base dict takes `source` and the keywords.
            if resolved.is_none() && info.dict_base && name == "__init__" {
                let receiver = lookup(values, *obj, &func.name)?;
                let bound: Vec<RuntimeValue<'ctx>> = args.iter().map(|arg| lookup(values, *arg, &func.name))
                    .collect::<Result<_, _>>()?;
                let positional = bound.len() - kwnames.len();
                if positional > 1 || kwnames.iter().any(|k| k == "*" || k == "**") {
                    return Err(format!("dict.__init__ in '{class}' with these arguments is not supported"));
                }
                let none = none_value(state);
                let source = if positional == 1 { bound[0] } else { none };
                let keywords = if kwnames.is_empty() {
                    none
                } else {
                    let dict = state.builder.build_call(state.rt.get("pyib_dict_new"), &[], "init_keywords")
                        .map_err(builder_error)?.try_as_basic_value().basic()
                        .ok_or("pyib_dict_new returned void")?.into_float_value();
                    for (keyword, value) in kwnames.iter().zip(&bound[positional..]) {
                        let key = runtime_string_value(state, string_id(state, keyword)?)?;
                        state.builder.build_call(state.rt.get("pyib_dict_store"), &[
                            dict.into(), key.payload().into(), key.tag().into(), value.payload().into(), value.tag().into(),
                        ], "").map_err(builder_error)?;
                    }
                    RuntimeValue::new(dict, tag_const(state, TAG_DICT))
                };
                emit_attribute_call(state, scratch, "pyib_dict_base_update", &[
                    receiver.payload().into(), source.payload().into(), source.tag().into(),
                    keywords.payload().into(), keywords.tag().into(),
                ])?;
                values.insert(*dst, none_value(state));
                return Ok(());
            }
            let Some(qualname) = resolved
            else {
                return Err(format!(
                    "super().{name}() in '{class}': no base of it defines '{name}'"
                ));
            };
            if !state.functions.contains_key(&qualname) {
                return Err(format!("super().{name}() resolves to '{qualname}', which is not compiled"));
            }
            // The receiver first, exactly as an ordinary method call binds it:
            // the base's implementation takes the same `self`.
            let mut bound: Vec<StackValueInfo<'ctx>> =
                vec![tagged(lookup(values, *obj, &func.name)?)];
            for arg in args {
                bound.push(tagged(lookup(values, *arg, &func.name)?));
            }
            let instruction = placeholder_instruction("CALL", 0);
            let result = emit_method_implementation(
                state,
                scratch,
                &instruction,
                &qualname,
                &bound,
                keywords(kwnames),
            )?;
            emit_propagation_check(state, scratch, &instruction)?;
            values.insert(*dst, result);
        }
        ir::Inst::CallValue { dst, callee, args, kwnames } => {
            let callee_info = tagged_by(lookup(values, *callee, &func.name)?, tags, *callee);
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| lookup(values, *arg, &func.name).map(|v| tagged_by(v, tags, *arg)))
                .collect::<Result<Vec<_>, _>>()?;
            let instruction = placeholder_instruction("CALL", 0);
            // A call through a value dispatches exactly as the emitter's
            // `emit_value_call` does: a `TAG_CLASS` payload constructs an
            // instance of whichever class it names (a runtime switch over this
            // program's classes, with a trap for whatever is not one), and a
            // `TAG_EXC_CLASS` payload builds an exception. `can_emit` has
            // already refused anything the lattice proved was neither.
            match tags.tag(*callee) {
                ir::tags::Tag::NumpyDtype => {
                    let result = emit_numpy_scalar_call(state, &instruction, callee_info.runtime, &bound, kwnames)?;
                    values.insert(*dst, result);
                }
                ir::tags::Tag::ExcClass => {
                    let code = exception_code_value(
                        state,
                        callee_info.runtime.payload(),
                        "exc_class_code",
                    )?;
                    let instance = emit_construct_exception(state, scratch, code, &bound)?;
                    values.insert(*dst, instance);
                }
                ir::tags::Tag::BuiltinType => {
                    emit_instantiate_dynamic(state, scratch, &instruction, callee_info, &bound, keywords(kwnames))?;
                    let result = pop_value(state, scratch)?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    values.insert(*dst, result);
                }
                ir::tags::Tag::Class => {
                    emit_instantiate_dynamic(
                        state,
                        scratch,
                        &instruction,
                        callee_info,
                        &bound,
                        keywords(kwnames),
                    )?;
                    let result = pop_value(state, scratch)?;
                    // `__init__` can raise, and a callee that did has to redirect
                    // here exactly as it would from the emitter.
                    emit_propagation_check(state, scratch, &instruction)?;
                    // After the propagation check, so an instance whose
                    // `__init__` raised is not tracked.
                    region.track_instance(state, scratch, *dst, result)?;
                    values.insert(*dst, result);
                }
                // A function held as a value: run whichever function the payload
                // names, by a runtime switch. The result is a call result like
                // any other, so the propagation check follows.
                ir::tags::Tag::Function => {
                    let result = emit_function_call_with_targets(
                        state, scratch, &instruction, callee_info, &bound,
                        keywords(kwnames), tags.callees_of(*callee),
                    )?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    values.insert(*dst, result);
                }
                // A closure is that same dispatch with two things around it:
                // the cells go into the global the callee reads, and the index
                // the switch needs is the closure's first element rather than
                // its payload. So the payload is replaced by the index and the
                // *same* emitter runs -- the alternative being a second switch
                // over the same functions, which is the copy that drifts.
                ir::tags::Tag::Closure => {
                    state
                        .builder
                        .build_store(state.current_closure_ptr, callee_info.runtime.payload())
                        .map_err(builder_error)?;
                    let index = emit_list_load_index(
                        state,
                        scratch,
                        callee_info.runtime,
                        state.i32_type.const_zero(),
                    )?;
                    let as_function = StackValueInfo {
                        runtime: RuntimeValue::new(index.payload(), tag_const(state, TAG_FUNCTION)),
                        known_tag: Some(TAG_FUNCTION),
                        ..callee_info
                    };
                    let result = emit_dynamic_function_call(
                        state,
                        scratch,
                        &instruction,
                        as_function,
                        &bound,
                        keywords(kwnames),
                    )?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    values.insert(*dst, result);
                }
                // No tag at all, from either end of the lattice: `Top`
                // because two paths disagreed, `Bottom` because nothing ever
                // widened it -- which is what a value read out of a cell looks
                // like, and so what every decorator looks like. Both dispatch
                // on the tag the value carries at runtime.
                //
                // Deliberately not tracked as a region temporary the way the
                // `Class` arm's instance is: `allocates` in the escape analysis
                // answers `None` for a call through an unknown callee, so this
                // `dst` is never among the temporaries, and claiming otherwise
                // would hand a region a value some other frame owns.
                // An instance whose class defines `__call__`: `spl(t)` is
                // `spl.__call__(t)`, dispatched over the object's class the way
                // every other method call on an unnamed class is.
                ir::tags::Tag::Object => {
                    push_value(state, scratch, callee_info.runtime)?;
                    emit_method_call(
                        state,
                        scratch,
                        &instruction,
                        "__call__",
                        &bound,
                        keywords(kwnames),
                        None,
                    )?;
                    let result = pop_value(state, scratch)?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    values.insert(*dst, result);
                }
                ir::tags::Tag::Top | ir::tags::Tag::Bottom => {
                    let result = emit_call_unknown(
                        state,
                        scratch,
                        &instruction,
                        callee_info,
                        &bound,
                        keywords(kwnames),
                    )?;
                    emit_propagation_check(state, scratch, &instruction)?;
                    values.insert(*dst, result);
                }
                other => return Err(format!("calling a value inferred as {other:?}")),
            }
        }
        // Building one runs none of the body, so there is no propagation check
        // after it: nothing can have raised yet.
        ir::Inst::MakeGenerator { dst, func: callee, args, kwnames } => {
            let qualname = resolve_ir_name(state, &scratch.module, callee);
            let supplied: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| lookup(values, *arg, &func.name).map(|v| tagged_by(v, tags, *arg)))
                .collect::<Result<Vec<_>, _>>()?;
            // Through `bind_call_arguments`, exactly as an ordinary call is:
            // the frame's parameter slots are where `LOAD_FAST` will look, so a
            // parameter left to its default has to be filled in here or the
            // body reads whatever `malloc` returned.
            let instruction = placeholder_instruction("CALL", 0);
            let bound = bind_call_arguments(
                state,
                scratch,
                &instruction,
                &qualname,
                &supplied,
                keywords(kwnames),
            )?;
            let generator = emit_make_generator(state, scratch, &qualname, &bound)?;
            values.insert(*dst, generator);
        }
        ir::Inst::CallBuiltin {
            dst,
            builtin,
            args,
            key: sorted_key,
            reverse: sorted_reverse,
            sep: print_sep,
            end: print_end,
        } => {
            // `abs(z)` on parts the emitter is carrying, answered before the
            // arguments are bound: binding reads `values`, and an unboxed
            // complex is two registers rather than an entry there. Still
            // `hypot`, which is what CPython's `_Py_c_abs` calls.
            if matches!(builtin, ir::Builtin::Abs) && args.len() == 1 {
                if let Some((re, im)) = complex_parts.get(&args[0]).copied() {
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_complex_abs_parts"),
                            &[re.into(), im.into()],
                            "complex_abs_parts",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_complex_abs_parts returned void".to_owned())?
                        .into_float_value();
                    values.insert(*dst, RuntimeValue::new(out, tag_const(state, TAG_FLOAT)));
                    return Ok(());
                }
            }
            // Tagged, like the method and stdlib arms: `len(x)` has to tell an
            // instance from a sequence, because an instance means `__len__`.
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| {
                    lookup(values, *arg, &func.name).map(|value| tagged_by(value, tags, *arg))
                })
                .collect::<Result<Vec<_>, _>>()?;
            if matches!(builtin, ir::Builtin::Int | ir::Builtin::Float | ir::Builtin::Round
                | ir::Builtin::Pow | ir::Builtin::Hex | ir::Builtin::Chr
                | ir::Builtin::Complex) {
                for value in &bound { refuse_bigint(state, value.runtime, "numeric builtin conversion")?; }
            }
            // A set argument to anything that walks a sequence becomes a list
            // of its members here, once, so every one of those emitters keeps
            // reading the list tables it already reads. The alternative is a
            // set arm in each of `sorted`, `any`, `all`, `sum`, `min`, `max`,
            // `enumerate`, `zip`, `map`, `list`, `tuple` and `reversed`.
            //
            // A generator argument is drained the same way, for the same
            // reason: its id read as a list id was the crash, and draining is
            // what `sum(x * x for x in xs)` -- the shape genexps exist for --
            // always needed.
            //
            // An argument whose tag never settled is dispatched at runtime:
            // `pyib_iterable_to_list` materialises whatever the value turns
            // out to be -- a list passed through a parameter, most often --
            // into the fresh list these emitters read. A generator reaching it
            // traps: draining one needs emitted code.
            // A two-argument `max(a, b)` compares scalars; it walks nothing,
            // so its arguments are exempt from every conversion below --
            // dispatching them to the materialiser trapped on plain ints.
            let walks = walks_a_sequence(builtin)
                && !(matches!(builtin, ir::Builtin::Min | ir::Builtin::Max)
                    && bound.len() == 2);
            // A value that already is a list is walked where it lies. Every
            // builtin below only *reads* what it walks -- `sorted` and
            // `list`/`tuple`/`reversed` copy on their own, the rest never write
            // to the source at all -- so materialising a list into a fresh list
            // duplicates it for nothing. That copy is the whole cost of
            // `for i, x in enumerate(xs)` on an unsettled `xs`: one duplicate of
            // the list per call, and `spectral_norm` makes the call 20,800
            // times.
            //
            // `map` and a keyed `sorted` are the exceptions and keep the copy:
            // both run *user code* per element while the walk is live, and a
            // callback that appends to the source would move the block being
            // walked. Everything else finishes its walk inside one runtime call,
            // or inside a loop that re-reads the source's columns every
            // iteration.
            // The protocol's materialisers: a TypeError for what is not
            // iterable rather than a stop, and a copy where user code runs
            // during the walk.
            let materialiser = match builtin {
                ir::Builtin::Map => "pyib_value_iter_copy",
                ir::Builtin::Sorted | ir::Builtin::Min | ir::Builtin::Max
                    if sorted_key.is_some() => "pyib_value_iter_copy",
                _ => "pyib_value_iter_list",
            };
            // Which arguments are walked: `map`'s after the function, every
            // one of `zip`'s, and otherwise only the first -- `sum`'s start
            // and `enumerate`'s are numbers, not iterables.
            let walked_position = |position: usize| match builtin {
                ir::Builtin::Map => position >= 1,
                ir::Builtin::Zip => true,
                _ => position == 0,
            };
            let bound = match walks {
                false => bound,
                true => args
                    .iter()
                    .zip(bound.into_iter())
                    .enumerate()
                    .map(|(position, (arg_id, arg))| {
                        if !walked_position(position) {
                            return Ok(arg);
                        }
                        // Only *unsettled* converts: `Top`/`Bottom` mean the
                        // lattice has no answer, and the value could be any
                        // iterable. An abstract `Number` also has no known
                        // tag, but a number is provably not a sequence -- the
                        // two-argument `max(a, b)` taught that the hard way.
                        //
                        // A settled `Range` converts too, for the same reason
                        // a set does: its payload is a row of the *range*
                        // table, so handing it to an emitter that reads list
                        // tables read that row id as a list id -- a trap in a
                        // program with no lists yet (`list(range(1, 6))` was
                        // "list id 0 is out of range (0 live)") and whatever
                        // list row 0 held once one existed. `set_partition`
                        // opened on `list(range(1, 8))`, which is how its
                        // partitions came out corrupted.
                        let unsettled = matches!(
                            tags.tag(*arg_id),
                            ir::tags::Tag::Top | ir::tags::Tag::Bottom
                        );
                        match (arg.known_tag, unsettled) {
                            (Some(TAG_SET), _) => {
                                emit_set_to_list(state, arg.runtime).map(|list| StackValueInfo {
                                    runtime: list,
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                })
                            }
                            // A settled string converts like anything else:
                            // its payload indexes the *string* table, so
                            // handing it straight to an emitter that reads
                            // list tables read string ids as list ids -- the
                            // same shape that made a settled range convert.
                            // `pyib_iterable_to_list` yields one character per
                            // element, which is what CPython iterates too.
                            (Some(TAG_STRING), _) => {
                                let list = state
                                    .builder
                                    .build_call(
                                        state.rt.get("pyib_iterable_to_list"),
                                        &[
                                            arg.runtime.payload().into(),
                                            arg.runtime.tag().into(),
                                        ],
                                        "string_to_list",
                                    )
                                    .map_err(builder_error)?
                                    .try_as_basic_value()
                                    .basic()
                                    .ok_or_else(|| {
                                        "pyib_iterable_to_list returned void".to_owned()
                                    })?
                                    .into_float_value();
                                Ok(StackValueInfo {
                                    runtime: RuntimeValue::new(
                                        list,
                                        tag_const(state, TAG_LIST),
                                    ),
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                })
                            }
                            (Some(TAG_GENERATOR), _) => {
                                emit_drain_generator(state, scratch, arg.runtime).map(|list| {
                                    StackValueInfo {
                                        runtime: list,
                                        known_tag: Some(TAG_LIST),
                                        ..arg
                                    }
                                })
                            }
                            // Settled as something that is not iterable at
                            // all -- None, a number, an instance: the
                            // protocol raises CPython's TypeError.
                            // An ndarray walks its leading axis as NumPy
                            // scalars or rows, which is what CPython's
                            // builtins see -- not the raw values.
                            (Some(TAG_NONE | TAG_INT | TAG_FLOAT | TAG_BOOL | TAG_OBJECT | TAG_BIGINT | TAG_ARRAY | TAG_BYTES), _) => {
                                let list = emit_protocol_call(state, scratch, "pyib_value_iter_list", arg.runtime)?;
                                Ok(StackValueInfo {
                                    runtime: RuntimeValue::new(list, tag_const(state, TAG_LIST)),
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                })
                            }
                            (Some(TAG_RANGE | TAG_DICT), _) | (_, true) => {
                                let list = emit_dynamic_iterable(state, scratch, arg.runtime, materialiser, None)?;
                                Ok(StackValueInfo {
                                    runtime: RuntimeValue::new(
                                        list,
                                        tag_const(state, TAG_LIST),
                                    ),
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                })
                            }
                            // An enum class walked by any of these builtins
                            // (`list(Color)`, `sorted(Color)`, `sum(...)`)
                            // materialises its canonical members first -- the
                            // same list `GetIter` builds (DESIGN.md#enums Stage 2).
                            (Some(TAG_CLASS), _)
                                if enum_receiver_class(state, func, *arg_id).is_some() =>
                            {
                                let cls = enum_receiver_class(state, func, *arg_id)
                                    .ok_or_else(|| "enum class vanished".to_owned())?;
                                let list = emit_enum_members_list(state, &cls)?;
                                Ok(StackValueInfo {
                                    runtime: list,
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                })
                            }
                            // An enum *value* — a composite, usually — walks
                            // as its set-bit singles (DESIGN.md#enums Stage 4).
                            (Some(TAG_ENUM), _) => {
                                let list = state
                                    .builder
                                    .build_call(
                                        state.rt.get("pyib_enum_members_of"),
                                        &[arg.runtime.payload().into()],
                                        "enum_members_of_walk",
                                    )
                                    .map_err(builder_error)?
                                    .try_as_basic_value()
                                    .basic()
                                    .ok_or_else(|| {
                                        "pyib_enum_members_of returned void".to_owned()
                                    })?
                                    .into_float_value();
                                Ok(StackValueInfo {
                                    runtime: RuntimeValue::new(
                                        list,
                                        tag_const(state, TAG_LIST),
                                    ),
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                })
                            }
                            // A list or tuple is walked where it lies.
                            (Some(TAG_LIST | TAG_TUPLE), false) => Ok(arg),
                            // Settled as any other kind -- a function, a
                            // class, an exception, a path, a complex: the
                            // protocol's list, or its TypeError. Passing it
                            // through read its payload as a list row.
                            (_, false) => {
                                let list = emit_protocol_call(state, scratch, materialiser, arg.runtime)?;
                                Ok(StackValueInfo {
                                    runtime: RuntimeValue::new(list, tag_const(state, TAG_LIST)),
                                    known_tag: Some(TAG_LIST),
                                    ..arg
                                })
                            }
                        }
                    })
                    .collect::<Result<Vec<_>, String>>()?,
            };
            // Each of these reaches the same helper the emitter's `CallTarget`
            // arm does, so the two paths cannot disagree about a corner. Arity
            // was settled by `can_emit`.
            let result = match builtin {
                ir::Builtin::Print => {
                    // `sep=None` and `end=None` are how Python spells "the
                    // default", so a value the lattice settled as `None` is the
                    // same as the keyword not being there at all. One the
                    // lattice could not settle is printed as it comes, which is
                    // right for every string and is what `print(x, sep=delim)`
                    // means.
                    let keyword = |value: &Option<ir::ValueId>| -> Result<_, String> {
                        match value {
                            Some(value) if tags.tag(*value) != ir::tags::Tag::None => {
                                Ok(Some(lookup(values, *value, &func.name)?))
                            }
                            _ => Ok(None),
                        }
                    };
                    let sep = keyword(print_sep)?;
                    let end = keyword(print_end)?;
                    emit_print_call(state, &bound, sep, end)?;
                    // `print` evaluates to None.
                    none_value(state)
                }
                // `len(Color)` is the canonical member count (DESIGN.md#enums Stage 2):
                // aliases never count, which is the property that separates
                // this from one table holding every name.
                ir::Builtin::Len
                    if args.first().is_some_and(|arg| {
                        enum_receiver_class(state, func, *arg).is_some()
                    }) =>
                {
                    let arg = args[0];
                    let cls = enum_receiver_class(state, func, arg)
                        .ok_or_else(|| "enum len class vanished".to_owned())?;
                    let count = state
                        .classes
                        .get(&cls)
                        .ok_or_else(|| format!("enum class '{cls}' vanished"))?
                        .enum_members
                        .len();
                    RuntimeValue::new(
                        state.f64_type.const_float(count as f64),
                        tag_const(state, TAG_INT),
                    )
                }
                // `len(rw)` on a member or composite: one per set bit. The
                // runtime expands it to a list of singles first.
                ir::Builtin::Len if bound[0].known_tag == Some(TAG_ENUM) => {
                    let list = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_enum_members_of"),
                            &[bound[0].runtime.payload().into()],
                            "enum_members_of_len",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_enum_members_of returned void".to_owned())?
                        .into_float_value();
                    let as_list = StackValueInfo {
                        runtime: RuntimeValue::new(list, tag_const(state, TAG_LIST)),
                        known_tag: Some(TAG_LIST),
                        ..bound[0].clone()
                    };
                    let len = emit_len_value(state, scratch, as_list)?;
                    RuntimeValue::new(len, tag_const(state, TAG_INT))
                }
                // `len(x)` on an instance is `x.__len__()`. Decided here rather
                // than through a registered callback the way `__str__` and
                // `__eq__` are, because nothing recurses into it: the runtime
                // never has to take the length of an element it is walking.
                ir::Builtin::Len
                    if bound[0].known_tag == Some(TAG_OBJECT)
                        && !state.member_implementations("__len__", false).is_empty() =>
                {
                    let instruction = placeholder_instruction("CALL", 0);
                    emit_dunder_len(state, scratch, &instruction, bound[0].runtime)?
                }
                // A kind with a fast path stays on it; anything else -- an
                // untyped value, None, a number, an instance without
                // `__len__` -- asks the protocol, which raises TypeError for
                // what has no length. An untyped value in a program with a
                // `__len__` goes to the dunder when it is an instance.
                ir::Builtin::Len
                    if !matches!(
                        bound[0].known_tag,
                        // An array goes through the protocol too: a NumPy
                        // scalar or a 0-d array has no length.
                        Some(TAG_STRING | TAG_RANGE | TAG_DICT | TAG_SET | TAG_LIST
                            | TAG_TUPLE | TAG_BYTES)
                    ) =>
                {
                    let instruction = placeholder_instruction("CALL", 0);
                    let value = bound[0].runtime;
                    if bound[0].known_tag.is_none()
                        && !state.member_implementations("__len__", false).is_empty()
                    {
                        let function = state
                            .builder
                            .get_insert_block()
                            .and_then(|block| block.get_parent())
                            .ok_or("no function for len")?;
                        let object_bb = state.context.append_basic_block(function, "len_object");
                        let other_bb = state.context.append_basic_block(function, "len_protocol");
                        let merge_bb = state.context.append_basic_block(function, "len_done");
                        let is_object = state
                            .builder
                            .build_int_compare(inkwell::IntPredicate::EQ, value.tag(), tag_const(state, TAG_OBJECT), "len_is_object")
                            .map_err(builder_error)?;
                        state.builder.build_conditional_branch(is_object, object_bb, other_bb).map_err(builder_error)?;
                        state.builder.position_at_end(object_bb);
                        let from_dunder = emit_dunder_len(state, scratch, &instruction, value)?.payload();
                        let object_end = state.builder.get_insert_block().ok_or("no block after __len__")?;
                        state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
                        state.builder.position_at_end(other_bb);
                        let from_protocol = emit_protocol_call(state, scratch, "pyib_value_len", value)?;
                        let other_end = state.builder.get_insert_block().ok_or("no block after len")?;
                        state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
                        state.builder.position_at_end(merge_bb);
                        let phi = state.builder.build_phi(state.f64_type, "len_value").map_err(builder_error)?;
                        phi.add_incoming(&[(&from_dunder, object_end), (&from_protocol, other_end)]);
                        RuntimeValue::new(phi.as_basic_value().into_float_value(), tag_const(state, TAG_INT))
                    } else {
                        let len = emit_protocol_call(state, scratch, "pyib_value_len", value)?;
                        RuntimeValue::new(len, tag_const(state, TAG_INT))
                    }
                }
                ir::Builtin::Len => {
                    let len = emit_len_value(state, scratch, bound[0])?;
                    RuntimeValue::new(len, tag_const(state, TAG_INT))
                }
                // `str(member)` where the member's payload reached runtime
                // (`str(rw)` on a composite held in a global): the registered
                // tables answer, kind-aware (DESIGN.md#enums Stages 3-4).
                ir::Builtin::Str if bound[0].known_tag == Some(TAG_ENUM) => {
                    let id = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_str_of"),
                            &[
                                bound[0].runtime.payload().into(),
                                bound[0].runtime.tag().into(),
                            ],
                            "enum_str_rt",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_str_of returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(id, tag_const(state, TAG_STRING))
                }
                // `str(Color.RED)` is `Color.RED` (DESIGN.md#enums Stage 1): fold the
                // packed id to its text, the same way `print` does.
                ir::Builtin::Str
                    if folded_enum_text(state, bound[0].runtime, false).is_some() =>
                {
                    let text = folded_enum_text(state, bound[0].runtime, false)
                        .ok_or_else(|| "enum str fold vanished".to_owned())?;
                    let ptr = state
                        .builder
                        .build_global_string_ptr(&text, "enum_str")
                        .map_err(builder_error)?
                        .as_pointer_value();
                    let id = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_str_new"),
                            &[
                                ptr.into(),
                                state.i32_type.const_int(text.len() as u64, false).into(),
                            ],
                            "enum_str_id",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_str_new returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(id, tag_const(state, TAG_STRING))
                }
                // `str(x)` on an instance is `x.__str__()`, through the same
                // dispatch function the printer holds -- so `str(a)` and
                // `print(a)` cannot disagree about how an instance renders.
                ir::Builtin::Str if bound[0].known_tag == Some(TAG_OBJECT) => {
                    match emit_dunder_str(state, bound[0].runtime)? {
                        Some(text) => text,
                        None => emit_to_string(state, bound[0])?,
                    }
                }
                ir::Builtin::Str => emit_to_string(state, bound[0])?,
                ir::Builtin::Sum => {
                    let items = RuntimeValue::new(bound[0].runtime.payload(), tag_const(state, TAG_LIST));
                    emit_protocol_call(state, scratch, "pyib_value_sum_check", items)?;
                    emit_list_sum(state, scratch, bound[0].runtime)?
                }
                ir::Builtin::Min | ir::Builtin::Max if sorted_key.is_some() => {
                    // `min(xs, key=f)`: the keys are one `map` call, as a keyed
                    // `sorted` builds them, and the runtime picks the first
                    // element whose key is strictly best -- CPython's answer
                    // among ties.
                    let want_max = matches!(builtin, ir::Builtin::Max);
                    let instruction = placeholder_instruction("CALL", 0);
                    let k = sorted_key.expect("guarded");
                    let callee = tagged_by(lookup(values, k, &func.name)?, tags, k);
                    let items = bound[0].runtime;
                    let keys = emit_map_call(state, scratch, &instruction, callee, items)?;
                    let tag_slot = entry_alloca(state, state.i32_type, "min_max_by_tag")?;
                    let value = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_list_min_max_by"),
                            &[
                                items.payload().into(),
                                keys.payload().into(),
                                state.context.bool_type().const_int(want_max as u64, false).into(),
                                tag_slot.into(),
                            ],
                            "min_max_by",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_list_min_max_by returned void".to_owned())?
                        .into_float_value();
                    let tag = state
                        .builder
                        .build_load(state.i32_type, tag_slot, "min_max_by_tag_load")
                        .map_err(builder_error)?
                        .into_int_value();
                    let empty = state
                        .builder
                        .build_int_compare(inkwell::IntPredicate::SLT, tag, state.i32_type.const_zero(), "min_max_by_empty")
                        .map_err(builder_error)?;
                    let status = state
                        .builder
                        .build_int_z_extend(empty, state.i32_type, "min_max_by_status")
                        .map_err(builder_error)?;
                    let message = if want_max { "max() iterable argument is empty" } else { "min() iterable argument is empty" };
                    emit_runtime_status_check(state, scratch, &instruction, status, 1, EXC_CODE_VALUE, message)?;
                    RuntimeValue::new(value, tag)
                }
                ir::Builtin::Min | ir::Builtin::Max => {
                    let want_max = matches!(builtin, ir::Builtin::Max);
                    if args.len() == 2 {
                        emit_pair_min_max(
                            state,
                            scratch,
                            bound[0].runtime,
                            bound[1].runtime,
                            want_max,
                        )?
                    } else {
                        let items = RuntimeValue::new(bound[0].runtime.payload(), tag_const(state, TAG_LIST));
                        let check = if want_max { "pyib_value_max_check" } else { "pyib_value_min_check" };
                        emit_protocol_call(state, scratch, check, items)?;
                        emit_list_min_max(state, scratch, bound[0].runtime, want_max)?
                    }
                }
                ir::Builtin::Bool => {
                    let bit = emit_truthy(state, scratch, bound[0])?;
                    RuntimeValue::new(
                        state
                        .builder
                        .build_unsigned_int_to_float(bit, state.f64_type, "ir_bool_f64")
                        .map_err(builder_error)?,
                        tag_const(state, TAG_BOOL),
                    )
                }
                // `open(path)` reads the whole file; `open(path, "w")` opens a
                // live write handle. The path is a string or a `Path`, both of
                // which carry a string id -- the payload both emitters read. The
                // mode is the same classification `Path.open` uses, shared so the
                // two spellings cannot disagree about which mode means what.
                ir::Builtin::Open => {
                    let instruction = placeholder_instruction("CALL", 0);
                    let (mode, binary) =
                        open_mode_arg(state, &instruction, bound.get(1), "open()")?;
                    match mode {
                        crate::ir::builtins::OpenMode::Read => {
                            emit_path_open(state, &instruction, bound[0].runtime, binary)?
                        }
                        crate::ir::builtins::OpenMode::Write => {
                            emit_path_open_write(state, bound[0].runtime, false)?
                        }
                        crate::ir::builtins::OpenMode::Append => {
                            emit_path_open_write(state, bound[0].runtime, true)?
                        }
                    }
                }
                // The one builtin that does not come back. The emitter follows
                // its `exit` call with an `unreachable`; this does not, because
                // an instruction cannot terminate a block in the IR and the
                // difference is invisible -- the process is gone either way,
                // and LLVM deletes what follows once `@exit` is known noreturn.
                //
                // A `None` is pushed so the value map has something for `dst`.
                // Nothing reads it.
                ir::Builtin::Exit => {
                    let code = match bound.first() {
                        Some(status) => {
                            refuse_bigint(state, status.runtime, "exit()/quit() status")?;
                            state
                                .builder
                                .build_float_to_signed_int(
                                    status.runtime.payload(),
                                    state.i32_type,
                                    "exit_code",
                                )
                                .map_err(builder_error)?
                        },
                        None => state.i32_type.const_zero(),
                    };
                    state
                        .builder
                        .build_call(state.exit_fn, &[code.into()], "exit_call")
                        .map_err(builder_error)?;
                    none_value(state)
                }
                // Tuple construction preserves exact-tuple identity and
                // canonicalizes empty results from literals and iterables.
                ir::Builtin::Tuple => {
                    emit_builtin_type_call(state, scratch, &placeholder_instruction("CALL", 0),
                        ir::builtin_types::BuiltinType::Tuple, &bound, None)?
                        .ok_or("tuple conversion did not produce a value")?
                }
                // List and reversed copy; only their direction differs.
                ir::Builtin::List | ir::Builtin::Reversed => {
                    let (reverse, tag) = match builtin {
                        ir::Builtin::Reversed => (true, TAG_LIST),
                        _ => (false, TAG_LIST),
                    };
                    emit_list_copy(state, scratch, bound[0].runtime, reverse, tag)?;
                    pop_value(state, scratch)?
                }
                ir::Builtin::Int | ir::Builtin::Float => {
                    let want_int = matches!(builtin, ir::Builtin::Int);
                    // Takes an instruction only to build the ValueError a bad
                    // literal raises. The lowerer refuses any unit with an
                    // exception table, so that raise always propagates to the
                    // caller, which is what the emitter does here too.
                    let instruction = placeholder_instruction("CALL", 0);
                    let out =
                        emit_numeric_conversion(state, scratch, &instruction, bound[0], want_int)?;
                    RuntimeValue::new(
                        out,
                        tag_const(state, if want_int { TAG_INT } else { TAG_FLOAT }),
                    )
                }
                // `complex(re, im)`: a fresh row. The one-argument form was
                // refused at lowering, so exactly two arguments arrive.
                ir::Builtin::Complex => {
                    if bound.len() != 2 {
                        return Err("complex() takes exactly two arguments".to_owned());
                    }
                    let re = bound[0].runtime.payload();
                    let im = bound[1].runtime.payload();
                    let id = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_complex_new"),
                            &[re.into(), im.into()],
                            "complex_new",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_complex_new returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(id, tag_const(state, TAG_COMPLEX))
                }
                ir::Builtin::Abs => {
                    // `abs(v)` on an instance is its `__abs__`.
                    let plain = |state: &mut CompilerState<'ctx>, _: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
                        let operand = super::ops::emit_capi_scalar_operand(state, bound[0])?;
                        refuse_bigint(state, operand.runtime, "abs()")?;
                        // `abs(z)` is the magnitude -- a plain number, hypot of the
                        // two parts.
                        let scalar = if known_tag_of(tags.tag(args[0])) == Some(TAG_COMPLEX) {
                            let id = state
                                .builder
                                .build_call(
                                    state.rt.get("pyib_complex_abs"),
                                    &[bound[0].runtime.payload().into()],
                                    "complex_abs",
                                )
                                .map_err(builder_error)?
                                .try_as_basic_value()
                                .basic()
                                .ok_or_else(|| "pyib_complex_abs returned void".to_owned())?
                                .into_float_value();
                            RuntimeValue::new(id, tag_const(state, TAG_FLOAT))
                        } else {
                            let kind = match known_tag_of(tags.tag(args[0])) {
                                Some(TAG_INT) | Some(TAG_BOOL) => tag_const(state, TAG_INT),
                                Some(TAG_FLOAT) => tag_const(state, TAG_FLOAT),
                                _ => operand.runtime.tag(),
                            };
                            let value = operand.runtime.payload();
                            let neg = state
                                .builder
                                .build_float_neg(value, "ir_abs_neg")
                                .map_err(builder_error)?;
                            let is_negative = state
                                .builder
                                .build_float_compare(
                                    FloatPredicate::OLT,
                                    value,
                                    state.f64_type.const_float(0.0),
                                    "ir_abs_is_negative",
                                )
                                .map_err(builder_error)?;
                            RuntimeValue::new(
                                state
                                .builder
                                .build_select(is_negative, neg, value, "ir_abs")
                                .map_err(builder_error)?
                                .into_float_value(),
                                kind,
                            )
                        };
                        // An array argument is elementwise `np.absolute`. Without
                        // this the scalar select above read the array's table id
                        // as a number and handed the array back unchanged.
                        let arg_tag = tags.tag(args[0]);
                        Ok(if state.uses_arrays() && matches!(arg_tag, ir::tags::Tag::Array
                            | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                        {
                            emit_array_abs(state, bound[0].runtime, scalar, arg_tag == ir::tags::Tag::Array)?
                        } else {
                            scalar
                        })
                    };
                    if needs_instance_dunder(state, bound[0], "__abs__") {
                        emit_instance_dunder(state, scratch, &placeholder_instruction("CALL", 0), bound[0],
                            "__abs__", &[], "bad operand type for abs()", plain)?
                    } else {
                        plain(state, scratch)?
                    }
                }
                // `sorted(xs)`: a fresh sorted copy. `pyib_sorted` in
                // runtime/builtins.c is a copy plus the same in-place stable
                // sort `xs.sort()` reaches, so the two cannot disagree.
                //
                // With `key=`, the keys are built first -- one emitted loop,
                // each element dispatched through the value-call switch, which
                // is exactly `map`'s shape and shares its helper. With
                // `reverse=`, truthiness is decided at runtime like any `if`.
                // Either way the runtime sorts by comparing the *keys*, then
                // reverses the whole result, which is CPython's own order:
                // stable ascending, reversed after.
                ir::Builtin::Sorted => {
                    let instruction = placeholder_instruction("CALL", 0);
                    if sorted_key.is_none() {
                        let items = RuntimeValue::new(bound[0].runtime.payload(), tag_const(state, TAG_LIST));
                        emit_protocol_call(state, scratch, "pyib_value_order_check", items)?;
                    }
                    match (sorted_key, sorted_reverse) {
                        (None, None) => {
                            let out = state
                                .builder
                                .build_call(
                                    state.rt.get("pyib_sorted"),
                                    &[bound[0].runtime.payload().into()],
                                    "sorted",
                                )
                                .map_err(builder_error)?
                                .try_as_basic_value()
                                .basic()
                                .ok_or_else(|| "pyib_sorted returned void".to_owned())?
                                .into_float_value();
                            RuntimeValue::new(out, tag_const(state, TAG_LIST))
                        }
                        (key, reverse) => {
                            let items = bound[0].runtime;
                            let keys = match key {
                                Some(k) => {
                                    let callee =
                                        tagged_by(lookup(values, *k, &func.name)?, tags, *k);
                                    let keys = emit_map_call(state, scratch, &instruction, callee, items)?;
                                    let key_list = RuntimeValue::new(keys.payload(), tag_const(state, TAG_LIST));
                                    emit_protocol_call(state, scratch, "pyib_value_order_check", key_list)?;
                                    keys
                                }
                                None => items,
                            };
                            let reversed = match reverse {
                                Some(v) => {
                                    let runtime = lookup(values, *v, &func.name)?;
                                    push_value(state, scratch, runtime)?;
                                    let info = pop_value_info(state, scratch)?;
                                    let bit = emit_truthy(state, scratch, info)?;
                                    state
                                        .builder
                                        .build_int_z_extend(bit, state.i32_type, "sorted_reverse")
                                        .map_err(builder_error)?
                                }
                                None => state.i32_type.const_zero(),
                            };
                            let out = state
                                .builder
                                .build_call(
                                    state.rt.get("pyib_sorted_by"),
                                    &[
                                        items.payload().into(),
                                        keys.payload().into(),
                                        reversed.into(),
                                    ],
                                    "sorted_by",
                                )
                                .map_err(builder_error)?
                                .try_as_basic_value()
                                .basic()
                                .ok_or_else(|| "pyib_sorted_by returned void".to_owned())?
                                .into_float_value();
                            RuntimeValue::new(out, tag_const(state, TAG_LIST))
                        }
                    }
                }
                // `any(xs)` / `all(xs)`: one runtime walk with a truthiness
                // test per element, whose tags are runtime loads.
                ir::Builtin::Any | ir::Builtin::All => {
                    let want_all = matches!(builtin, ir::Builtin::All);
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_any_all"),
                            &[
                                bound[0].runtime.payload().into(),
                                state.context.bool_type().const_int(want_all as u64, false).into(),
                            ],
                            "any_all",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_any_all returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(out, tag_const(state, TAG_BOOL))
                }
                // `round(x[, ndigits])`. Half-to-even, in the runtime -- never
                // `llvm.round`, which rounds halves away from zero. The result
                // tag is the one thing the caller knows statically: no ndigits
                // is an int, with ndigits it follows the argument.
                ir::Builtin::Round => {
                    let has_ndigits = bound.len() > 1;
                    let instruction = placeholder_instruction("CALL", 0);
                    let mut bound = bound;
                    if known_tag_of(tags.tag(args[0])).is_none() {
                        let operand = emit_protocol_tagged(state, scratch, "pyib_value_round_operand", &[
                            bound[0].runtime.payload().into(), bound[0].runtime.tag().into(),
                        ])?;
                        bound[0] = tagged(operand);
                    }
                    let is_infinite = |state: &CompilerState<'ctx>, value: FloatValue<'ctx>| {
                        let positive = state.builder.build_float_compare(FloatPredicate::OGT,
                            value, state.f64_type.const_float(f64::MAX), "round_pos_inf")
                            .map_err(builder_error)?;
                        let negative = state.builder.build_float_compare(FloatPredicate::OLT,
                            value, state.f64_type.const_float(-f64::MAX), "round_neg_inf")
                            .map_err(builder_error)?;
                        state.builder.build_or(positive, negative, "round_infinite").map_err(builder_error)
                    };
                    let value = bound[0].runtime.payload();
                    let input_infinite = is_infinite(state, value)?;
                    if !has_ndigits {
                        let nan = state.builder.build_float_compare(FloatPredicate::UNO,
                            value, value, "round_nan").map_err(builder_error)?;
                        emit_condition_error_check(state, scratch, &instruction, nan, EXC_CODE_VALUE,
                            "cannot convert float NaN to integer")?;
                        emit_condition_error_check(state, scratch, &instruction, input_infinite, EXC_CODE_OVERFLOW,
                            "cannot convert float infinity to integer")?;
                    }
                    let ndigits = if has_ndigits {
                        bound[1].runtime.payload()
                    } else {
                        state.f64_type.const_float(0.0)
                    };
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_round_value"),
                            &[
                                bound[0].runtime.payload().into(),
                                ndigits.into(),
                                state.i32_type.const_int(u64::from(has_ndigits), false).into(),
                            ],
                            "round_value",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_round_value returned void".to_owned())?
                        .into_float_value();
                    if has_ndigits {
                        let output_infinite = is_infinite(state, out)?;
                        let input_finite = state.builder.build_not(input_infinite, "round_input_finite")
                            .map_err(builder_error)?;
                        let overflow = state.builder.build_and(input_finite, output_infinite, "round_overflow")
                            .map_err(builder_error)?;
                        emit_condition_error_check(state, scratch, &instruction, overflow, EXC_CODE_OVERFLOW,
                            "rounded value too large to represent")?;
                    }
                    let tag = if has_ndigits {
                        let boolean = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
                            bound[0].runtime.tag(), tag_const(state, TAG_BOOL), "round_bool")
                            .map_err(builder_error)?;
                        state.builder.build_select(boolean, tag_const(state, TAG_INT),
                            bound[0].runtime.tag(), "round_result_tag").map_err(builder_error)?.into_int_value()
                    } else {
                        tag_const(state, TAG_INT)
                    };
                    let result = RuntimeValue::new(out, tag);
                    // Preserve sparse wide integer identities. Converting a
                    // float to an integer, or rounding an integer at a negative
                    // decimal place, must stay in the arithmetic payload domain.
                    let checked = if has_ndigits {
                        state.builder.build_float_compare(FloatPredicate::OLT,
                            ndigits, state.f64_type.const_zero(), "round_changes_integer")
                            .map_err(builder_error)?
                    } else {
                        state.builder.build_int_compare(inkwell::IntPredicate::EQ,
                            bound[0].runtime.tag(), tag_const(state, TAG_FLOAT), "round_float_to_int")
                            .map_err(builder_error)?
                    };
                    let check_tag = state.builder.build_select(checked, tag,
                        tag_const(state, TAG_FLOAT), "round_check_tag").map_err(builder_error)?.into_int_value();
                    emit_checked_integer_result(state, RuntimeValue::new(out, check_tag), &instruction)?;
                    result
                }
                // `pow(a, b)`. The result tag comes back through an
                // out-parameter, like `sum`'s: int only when both arguments are
                // ints *and* the exponent is non-negative, which is a fact
                // about the exponent's value, not its tag.
                ir::Builtin::Pow => {
                    let tag_slot = entry_alloca(state, state.i32_type, "pow_tag")?;
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_pow_value"),
                            &[
                                bound[0].runtime.payload().into(),
                                bound[0].runtime.tag().into(),
                                bound[1].runtime.payload().into(),
                                bound[1].runtime.tag().into(),
                                tag_slot.into(),
                            ],
                            "pow_value",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_pow_value returned void".to_owned())?
                        .into_float_value();
                    let tag = state
                        .builder
                        .build_load(state.i32_type, tag_slot, "pow_tag_load")
                        .map_err(builder_error)?
                        .into_int_value();
                    RuntimeValue::new(out, tag)
                }
                // `divmod(a, b)`: a fresh `(quotient, remainder)` tuple, with
                // the same floor-division semantics `//` and `%` have.
                ir::Builtin::DivMod => {
                    let instruction = placeholder_instruction("CALL", 0);
                    emit_divmod_builtin(state, scratch, &instruction,
                        bound[0].runtime, bound[1].runtime)?
                }
                // `enumerate(xs)` and `zip(xs, ys)`: fresh lists of fresh
                // tuples, both built by one runtime walk.
                //
                // Consumed directly by a `for` whose body unpacks, neither list
                // is built at all: the pre-scan (`enumerate_index_loops`) proved
                // the result is read only by the loop, so the loop iterates the
                // source -- which `walks_a_sequence` above has already
                // materialised to a list for every shape the builtin accepts --
                // and the element is the loop counter. What the dst names below
                // is that source, which is what `GetIter` then iterates.
                ir::Builtin::Enumerate | ir::Builtin::Zip
                    if call_loops.contains_key(dst) =>
                {
                    enumerate_sources.insert(
                        *dst,
                        bound.iter().map(|arg| arg.runtime).collect(),
                    );
                    bound[0].runtime
                }
                ir::Builtin::Enumerate => {
                    let out = state
                        .builder
                        .build_call(state.rt.get("pyib_enumerate"), &[bound[0].runtime.payload().into()], "enumerate")
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_enumerate returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(out, tag_const(state, TAG_LIST))
                }
                ir::Builtin::Zip => {
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_zip2"),
                            &[
                                bound[0].runtime.payload().into(),
                                bound[1].runtime.payload().into(),
                            ],
                            "zip2",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_zip2 returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(out, tag_const(state, TAG_LIST))
                }
                // `map(fn, xs)`: call `fn` once per element, collecting the
                // results into a fresh list. The loop is emitted here because
                // the callee is a runtime function value -- see emit_map_call.
                ir::Builtin::Map => {
                    let instruction = placeholder_instruction("CALL", 0);
                    emit_map_call(state, scratch, &instruction, bound[0], bound[1].runtime)?
                }
                // `dict()`: an empty dict, through the same allocator every
                // dict literal uses.
                // `set()` and `set(xs)`. The no-argument form is the one way
                // an empty set appears -- `{}` is a dict, as it is in Python.
                ir::Builtin::Set => match bound.first() {
                    None => emit_set_new(state)?,
                    Some(sequence) => emit_set_from_list(state, sequence.runtime)?,
                },
                // The same table, built frozen. Anything iterable arrives as a
                // list already, via `walks_a_sequence` -- including another
                // set or a genexp.
                ir::Builtin::Frozenset => match bound.first() {
                    None => emit_frozenset_new(state)?,
                    Some(sequence) => emit_frozenset_from_list(state, sequence.runtime)?,
                },
                // `bytes(...)`: from nothing, a count, or an iterable of ints.
                ir::Builtin::Bytes => {
                    let instruction = placeholder_instruction("CALL", 0);
                    let (payload, tag) = match bound.first() {
                        None => (state.f64_type.const_zero(), tag_const(state, TAG_NONE)),
                        Some(arg) => match arg.known_tag {
                            Some(TAG_GENERATOR) => {
                                let list = emit_drain_generator(state, scratch, arg.runtime)?;
                                (list.payload(), list.tag())
                            }
                            _ => (arg.runtime.payload(), arg.runtime.tag()),
                        },
                    };
                    let status_slot = entry_alloca(state, state.i32_type, "bytes_status")?;
                    let message_slot = entry_alloca(state, state.f64_type, "bytes_message")?;
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_bytes_from"),
                            &[payload.into(), tag.into(), status_slot.into(), message_slot.into()],
                            "bytes_from",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_bytes_from returned void".to_owned())?
                        .into_float_value();
                    let status = state
                        .builder
                        .build_load(state.i32_type, status_slot, "bytes_status_value")
                        .map_err(builder_error)?
                        .into_int_value();
                    emit_negative_status_raise(state, scratch, &instruction, status, message_slot, "ValueError")?;
                    RuntimeValue::new(out, tag_const(state, TAG_BYTES))
                }
                // `dict(x)`: a copy, or pairs. A generator is drained here,
                // since draining runs emitted code; the runtime does the rest.
                ir::Builtin::Dict if !bound.is_empty() => {
                    let instruction = placeholder_instruction("CALL", 0);
                    let source = match bound[0].known_tag {
                        Some(TAG_GENERATOR) => emit_drain_generator(state, scratch, bound[0].runtime)?,
                        _ => bound[0].runtime,
                    };
                    let status_slot = entry_alloca(state, state.i32_type, "dict_from_status")?;
                    let message_slot = entry_alloca(state, state.f64_type, "dict_from_message")?;
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_dict_from"),
                            &[source.payload().into(), source.tag().into(), status_slot.into(), message_slot.into()],
                            "dict_from",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_dict_from returned void".to_owned())?
                        .into_float_value();
                    let status = state
                        .builder
                        .build_load(state.i32_type, status_slot, "dict_from_status_value")
                        .map_err(builder_error)?
                        .into_int_value();
                    emit_negative_status_raise(state, scratch, &instruction, status, message_slot, "ValueError")?;
                    RuntimeValue::new(out, tag_const(state, TAG_DICT))
                }
                ir::Builtin::Dict => {
                    let out = state
                        .builder
                        .build_call(state.rt.get("pyib_dict_new"), &[], "dict_new")
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_dict_new returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(out, tag_const(state, TAG_DICT))
                }
                // `repr(x)`: the printer's rendering as a fresh string. The
                // runtime renderer is the one `pyib_print_value` shares, so
                // `repr` and `print` cannot disagree about a corner.
                ir::Builtin::Repr => {
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_repr_of"),
                            &[bound[0].runtime.payload().into(), bound[0].runtime.tag().into()],
                            "repr_of",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_repr_of returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(out, tag_const(state, TAG_STRING))
                }
                // `isinstance(x, cls)`: the class argument is a value whose
                // payload is the compile-time class index, so the runtime walks
                // the generated class-bases table with it.
                ir::Builtin::IsInstance => {
                    let out = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_isinstance"),
                            &[
                                bound[0].runtime.payload().into(),
                                bound[0].runtime.tag().into(),
                                bound[1].runtime.payload().into(),
                                bound[1].runtime.tag().into(),
                            ],
                            "class_is",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_isinstance returned void".to_owned())?
                        .into_float_value();
                    let invalid = state.builder.build_float_compare(FloatPredicate::OLT, out,
                        state.f64_type.const_zero(), "isinstance_invalid_class").map_err(builder_error)?;
                    let instruction = placeholder_instruction("CALL", 0);
                    emit_condition_error_check(state, scratch, &instruction, invalid, EXC_CODE_TYPE,
                        "isinstance() arg 2 must be a type, a tuple of types, or a union")?;
                    RuntimeValue::new(out, tag_const(state, TAG_BOOL))
                }
                // `ord(s)` / `chr(i)` / `hex(i)`: character code, one-character
                // string, and the `0x` rendering -- each one runtime function.
                ir::Builtin::Ord | ir::Builtin::Chr => {
                    let error_slot = entry_alloca(state, state.i32_type, "character_error")?;
                    let is_chr = matches!(builtin, ir::Builtin::Chr);
                    let out = state.builder.build_call(
                        state.rt.get("pyib_char_checked"),
                        &[bound[0].runtime.payload().into(), bound[0].runtime.tag().into(),
                          state.i32_type.const_int(is_chr as u64, false).into(), error_slot.into()],
                        "character_checked",
                    ).map_err(builder_error)?.try_as_basic_value().basic()
                        .ok_or_else(|| "pyib_char_checked returned void".to_owned())?.into_float_value();
                    let error = state.builder.build_load(state.i32_type, error_slot, "character_status")
                        .map_err(builder_error)?.into_int_value();
                    let instruction = placeholder_instruction("CALL", 0);
                    emit_runtime_status_check(state, scratch, &instruction, error, 1, EXC_CODE_TYPE,
                        if is_chr { "chr() argument must be an integer" } else { "ord() expected a character" })?;
                    emit_runtime_status_check(state, scratch, &instruction, error, 2, EXC_CODE_VALUE,
                        "chr() arg not in range(0x110000)")?;
                    RuntimeValue::new(out, tag_const(state, if is_chr { TAG_STRING } else { TAG_INT }))
                }
                ir::Builtin::Hex => {
                    let out = state
                        .builder
                        .build_call(state.rt.get("pyib_hex_value"), &[bound[0].runtime.payload().into()], "hex_value")
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_hex_value returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(out, tag_const(state, TAG_STRING))
                }
                // `input(prompt)`: one line, edited by readline when the program
                // configured it and stdin is a terminal. End of file raises
                // EOFError here rather than in the runtime -- the runtime cannot
                // build a Python exception, so it clears a flag and this is
                // where the flag is read. Same split as int()'s ValueError.
                ir::Builtin::Input => {
                    let prompt = match bound.first() {
                        Some(arg) if arg.known_tag != Some(TAG_NONE) => {
                            Some(emit_to_string(state, *arg)?)
                        }
                        _ => None,
                    };
                    let (payload, tag) = match &prompt {
                        Some(value) => (value.payload(), value.tag()),
                        None => (state.f64_type.const_float(0.0), tag_const(state, TAG_NONE)),
                    };
                    let ok_slot = entry_alloca(state, state.i32_type, "input_ok")?;
                    let line = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_input"),
                            &[payload.into(), tag.into(), ok_slot.into()],
                            "input_line",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_input returned void".to_owned())?
                        .into_float_value();
                    let ok = state
                        .builder
                        .build_load(state.i32_type, ok_slot, "input_ok_load")
                        .map_err(builder_error)?
                        .into_int_value();
                    let ok = state
                        .builder
                        .build_int_compare(
                            inkwell::IntPredicate::NE,
                            ok,
                            state.i32_type.const_zero(),
                            "input_has_line",
                        )
                        .map_err(builder_error)?;

                    let function = state
                        .builder
                        .get_insert_block()
                        .and_then(|block| block.get_parent())
                        .ok_or_else(|| "no current function for input()".to_owned())?;
                    let eof_bb = state.context.append_basic_block(function, "input_eof");
                    let done_bb = state.context.append_basic_block(function, "input_done");
                    state
                        .builder
                        .build_conditional_branch(ok, done_bb, eof_bb)
                        .map_err(builder_error)?;

                    state.builder.position_at_end(eof_bb);
                    if state.uses_exceptions {
                        let code = state.i32_type.const_int(EXC_CODE_EOF, false);
                        let instance = emit_construct_exception(state, scratch, code, &[])?;
                        // exception table id
                        let instance_id =
                            emit_id_index(state, instance.payload(), "input_eof_instance")?;
                        store_raised(state, code, instance_id)?;
                        emit_raise_transfer(state, scratch, &placeholder_instruction("CALL", 0))?;
                    } else {
                        // Nothing could catch it, so stop here.
                        state
                            .builder
                            .build_call(
                                state.exit_fn,
                                &[state.i32_type.const_int(1, false).into()],
                                "input_eof_exit",
                            )
                            .map_err(builder_error)?;
                        state.builder.build_unreachable().map_err(builder_error)?;
                    }

                    state.builder.position_at_end(done_bb);
                    RuntimeValue::new(line, tag_const(state, TAG_STRING))
                }
                // Attributes named at run time (`runtime/protocol.c`); a
                // literal name was lowered to an ordinary attribute access.
                ir::Builtin::GetAttr => {
                    if !(2..=3).contains(&bound.len()) {
                        return Err(format!("getattr takes two or three arguments, got {}", bound.len()));
                    }
                    let (object, name) = (bound[0].runtime, bound[1].runtime);
                    if has_getattr_override(state) {
                        let miss = match bound.get(2) {
                            Some(default) => AttributeMiss::Default(default.runtime),
                            None => AttributeMiss::Raise,
                        };
                        emit_lookup_with_getattr(state, scratch, object, name, miss)?
                    } else {
                    let fallback = bound.get(2).map(|arg| arg.runtime).unwrap_or_else(|| none_value(state));
                    let has_default = state.i32_type.const_int(u64::from(bound.len() == 3), false);
                    let tag_slot = entry_alloca(state, state.i32_type, "getattr_tag")?;
                    let payload = emit_attribute_call(state, scratch, "pyib_object_getattr", &[
                        object.payload().into(), object.tag().into(), name.payload().into(), name.tag().into(),
                        has_default.into(), fallback.payload().into(), fallback.tag().into(), tag_slot.into(),
                    ])?;
                    let tag = state.builder.build_load(state.i32_type, tag_slot, "getattr_tag_value")
                        .map_err(builder_error)?.into_int_value();
                    RuntimeValue::new(payload, tag)
                    }
                }
                ir::Builtin::SetAttr => {
                    if bound.len() != 3 {
                        return Err(format!("setattr takes three arguments, got {}", bound.len()));
                    }
                    // `setattr` is `type(obj).__setattr__(obj, name, value)`,
                    // so an override runs here too.
                    let (object, name, value) = (bound[0].runtime, bound[1].runtime, bound[2].runtime);
                    emit_attribute_store_protocol(state, scratch, tags.tag(args[0]), object, None, name, value, true)?;
                    none_value(state)
                }
                ir::Builtin::HasAttr => {
                    if bound.len() != 2 {
                        return Err(format!("hasattr takes two arguments, got {}", bound.len()));
                    }
                    let (object, name) = (bound[0].runtime, bound[1].runtime);
                    // The runtime answers an instance's own attributes and a
                    // builtin value's type; a method, property or class
                    // attribute named by a literal is the class's, so the
                    // classes that define one answer `True` by class id.
                    let classes = const_str_of(func, args[1])
                        .map(|literal| classes_defining(state, &literal))
                        .unwrap_or_default();
                    let override_getattr = has_getattr_override(state);
                    let fallback = |state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
                        if override_getattr {
                            return emit_lookup_with_getattr(state, unit, object, name, AttributeMiss::False);
                        }
                        let found = state.builder.build_call(state.rt.get("pyib_object_hasattr"), &[
                            object.payload().into(), object.tag().into(), name.payload().into(), name.tag().into(),
                        ], "hasattr").map_err(builder_error)?.try_as_basic_value().basic()
                            .ok_or("pyib_object_hasattr returned void")?.into_float_value();
                        Ok(RuntimeValue::new(found, tag_const(state, TAG_BOOL)))
                    };
                    if classes.is_empty() {
                        fallback(state, scratch)?
                    } else {
                        emit_hasattr_by_class(state, scratch, object, &classes, fallback)?
                    }
                }
                ir::Builtin::Iter => {
                    let mut value = bound[0].runtime;
                    if let Some(list) = emit_dunder_iter_list(state, scratch, value)? {
                        value = list;
                    }
                    let list = emit_dynamic_iterable(state, scratch, value, "pyib_value_iter_list", None)?;
                    RuntimeValue::new(list, tag_const(state, TAG_LIST))
                }
                ir::Builtin::Hash => {
                    if bound.len() != 1 {
                        return Err(format!("hash() takes exactly one argument ({} given)", bound.len()));
                    }
                    let value = bound[0].runtime;
                    let hashed = emit_attribute_call(state, scratch, "pyib_value_hash", &[
                        value.payload().into(), value.tag().into(),
                    ])?;
                    RuntimeValue::new(hashed, tag_const(state, TAG_INT))
                }
                ir::Builtin::Id => {
                    if bound.len() != 1 {
                        return Err(format!("id() takes exactly one argument ({} given)", bound.len()));
                    }
                    let value = bound[0].runtime;
                    let id = state.builder.build_call(state.rt.get("pyib_value_id"), &[
                        value.payload().into(), value.tag().into(),
                    ], "value_id").map_err(builder_error)?.try_as_basic_value().basic()
                        .ok_or("pyib_value_id returned void")?.into_float_value();
                    RuntimeValue::new(id, tag_const(state, TAG_INT))
                }
                // `slice(stop)`, `slice(start, stop)`, `slice(start, stop,
                // step)`: the slice object a subscript with that key would
                // hand `__getitem__` (DESIGN.md#slice-objects-and-run-time-keys).
                ir::Builtin::Slice => {
                    let none = none_value(state);
                    let bounds = match bound.as_slice() {
                        [stop] => [none, stop.runtime, none],
                        [start, stop] => [start.runtime, stop.runtime, none],
                        [start, stop, step] => [start.runtime, stop.runtime, step.runtime],
                        _ => return Err(format!("slice expected 1 to 3 arguments, got {}", bound.len())),
                    };
                    emit_slice_object(state, bounds.map(|value| (value, false)))?
                }
                ir::Builtin::IsSubclass => {
                    if bound.len() != 2 {
                        return Err(format!("issubclass takes two arguments, got {}", bound.len()));
                    }
                    let (cls, base) = (bound[0].runtime, bound[1].runtime);
                    let answer = emit_attribute_call(state, scratch, "pyib_issubclass", &[
                        cls.payload().into(), cls.tag().into(), base.payload().into(), base.tag().into(),
                    ])?;
                    RuntimeValue::new(answer, tag_const(state, TAG_BOOL))
                }
                // `type(v)`: the same class identity `v.__class__` reads.
                ir::Builtin::Type => {
                    let value = bound[0].runtime;
                    // An exception instance's type is its exception class, a
                    // TAG_EXC_CLASS value carrying the instance's class code.
                    let known = bound[0].known_tag.or_else(|| value.tag().get_zero_extended_constant());
                    let exception_class = |state: &mut CompilerState<'ctx>| -> Result<RuntimeValue<'ctx>, String> {
                        let code = emit_exception_code(state, value.payload())?;
                        let payload = state.builder.build_unsigned_int_to_float(code, state.f64_type, "type_of_exception")
                            .map_err(builder_error)?;
                        Ok(RuntimeValue::new(payload, tag_const(state, TAG_EXC_CLASS)))
                    };
                    if known == Some(TAG_EXCEPTION) {
                        exception_class(state)?
                    } else if known.is_none() && state.uses_exceptions {
                        let is_exception = emit_tag_in(state, value.tag(), &[TAG_EXCEPTION])?;
                        emit_branch_value(state, scratch, is_exception,
                            |state, _| exception_class(state),
                            |state, _| {
                                let class = state.builder.build_call(state.rt.get("pyib_instance_class"),
                                    &[value.payload().into(), value.tag().into()], "type_of")
                                    .map_err(builder_error)?.try_as_basic_value().basic()
                                    .ok_or("pyib_instance_class returned void")?.into_float_value();
                                Ok(RuntimeValue::new(class, tag_const(state, TAG_CLASS)))
                            })?
                    } else {
                    let class = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_instance_class"),
                            &[value.payload().into(), value.tag().into()],
                            "type_of",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or("pyib_instance_class returned void")?
                        .into_float_value();
                    RuntimeValue::new(class, tag_const(state, TAG_CLASS))
                    }
                }
                ir::Builtin::Next => {
                    crate::compiler::generators::emit_next(
                        state,
                        scratch,
                        &placeholder_instruction("CALL", 0),
                        &bound,
                    )?
                }
            };
            // `str(n)` and the copy builtins allocate a fresh value; the rest
            // return a number or an existing id, which `track` ignores because
            // their `dst` is not among the temporaries the escape analysis
            // named.
            emit_propagation_check(state, scratch, &placeholder_instruction("CALL", 0))?;
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        // `xs[a:b]`. Step is always 1 and never omitted: `BINARY_SLICE` is the
        // two-bound form, and a third bound comes through `BUILD_SLICE`, which
        // the lowerer does not accept.
        ir::Inst::IndexTuple { dst, container, items, slices } => {
            let source = lookup(values, *container, &func.name)?;
            let lattice = tags.tag(*container);
            let receiver = tagged_by(source, tags, *container);
            let instance = crate::compiler::ops::needs_instance_dunder(state, receiver, "__getitem__");
            if !instance && !matches!(lattice, ir::tags::Tag::Array | ir::tags::Tag::Top | ir::tags::Tag::Bottom) {
                return Err(format!(
                    "{}: indexing with a slice and another axis needs an ndarray",
                    func.name
                ));
            }
            let mut parts = Vec::with_capacity(items.len());
            for item in items {
                let value = lookup(values, *item, &func.name)?;
                refuse_bigint(state, value, "an index")?;
                parts.push(value);
            }
            // 0 an integer, 1 a slice, 2 an Ellipsis (see `Inst::IndexTuple`).
            let kinds = slices
                .iter()
                .enumerate()
                .map(|(axis, slice)| match (slice, &items[axis * 3..axis * 3 + 3]) {
                    (true, [a, b, c]) if a == b && b == c => 2u8,
                    (true, _) => 1,
                    (false, _) => 0,
                })
                .collect::<Vec<_>>();
            let instruction = placeholder_instruction("BINARY_SUBSCR", 0);
            let array_index = |state: &mut CompilerState<'ctx>, scratch: &mut UnitState<'ctx>| {
                if lattice == ir::tags::Tag::Array {
                    emit_numpy_scalar_index_guard(state, scratch, &instruction, source, false)?;
                }
                emit_array_index_parts(state, source, &parts, &kinds)
            };
            let result = if instance {
                // `t[0, 1:]` on an instance: `__getitem__` receives the tuple
                // CPython builds, a slice object at each sliced axis.
                if kinds.contains(&2) {
                    return Err(format!("{}: an Ellipsis index on an instance is not supported", func.name));
                }
                let key = allocate_list(state, scratch)?;
                for (axis, kind) in kinds.iter().enumerate() {
                    // An omitted bound is already a None value here.
                    let item = if *kind == 1 {
                        crate::compiler::lists::emit_slice_object(state, [
                            (parts[axis * 3], false),
                            (parts[axis * 3 + 1], false),
                            (parts[axis * 3 + 2], false),
                        ])?
                    } else {
                        parts[axis * 3]
                    };
                    emit_list_append_value(state, scratch, RuntimeValue::new(key, tag_const(state, TAG_TUPLE)), item)?;
                }
                let key = tagged(RuntimeValue::new(key, tag_const(state, TAG_TUPLE)));
                crate::compiler::ops::emit_instance_dunder(state, scratch, &instruction, receiver,
                    "__getitem__", &[key], "object is not subscriptable", |state, scratch| {
                        if lattice == ir::tags::Tag::Object {
                            state.builder.build_unreachable().map_err(builder_error)?;
                            return Ok(source);
                        }
                        array_index(state, scratch)
                    })?
            } else {
                array_index(state, scratch)?
            };
            values.insert(*dst, result);
        }
        ir::Inst::Slice {
            dst,
            container,
            start,
            end,
            step,
            start_none,
            end_none,
            step_none,
        } => {
            let source = lookup(values, *container, &func.name)?;
            let start_value = lookup(values, *start, &func.name)?;
            let end_value = lookup(values, *end, &func.name)?;
            let step_value = lookup(values, *step, &func.name)?;
            for bound in [start_value, end_value, step_value] {
                refuse_bigint(state, bound, "slice bounds")?;
            }
            // A bound is omitted when the source left it out *or* it is `None`
            // at run time: `xs[a:b]` with `b = None` is `xs[a:]`.
            let start_absent = emit_slice_bound_absent(state, start_value, *start_none)?;
            let end_absent = emit_slice_bound_absent(state, end_value, *end_none)?;
            let step_absent = emit_slice_bound_absent(state, step_value, *step_none)?;
            let i32_flag = |state: &CompilerState<'ctx>, absent: IntValue<'ctx>| {
                state.builder.build_int_z_extend(absent, state.i32_type, "slice_bound_absent")
                    .map_err(builder_error)
            };
            // The same six operands `emit_binary_slice` builds. A stepped slice
            // reaches the identical helper -- what the emitter needs a slice
            // object for is only getting these values here.
            let operands = SliceOperands {
                start_val: start_value.payload(),
                start_none: i32_flag(state, start_absent)?,
                end_val: end_value.payload(),
                end_none: i32_flag(state, end_absent)?,
                step_val: step_value.payload(),
                step_none: i32_flag(state, step_absent)?,
            };
            let instruction = placeholder_instruction("BINARY_SLICE", 0);
            // Off the *lattice* tag rather than the runtime one: a value loaded
            // out of a local carries a tag the emitter only reads at runtime, so
            // the constant-tag check inside `emit_list_slice_operands` sees
            // nothing and the slice comes back a list. Which it did.
            //
            // A string is its own arm, not a list-shaped corner: routing one
            // into the list machinery read the list tables with a string id --
            // row 0's contents once a list existed, unmapped memory before
            // that. `pyib_str_slice` answers in characters, CPython's unit for
            // a string slice. An unsettled container (`Top`) reaches the same
            // helper through the runtime tag branch in `emit_list_slice_operands`.
            let lattice = tags.tag(*container);
            let sequence_slice = |state: &mut CompilerState<'ctx>, scratch: &mut UnitState<'ctx>| match lattice {
                ir::tags::Tag::Array => {
                    emit_array_slice(state, scratch, &instruction, source, operands)
                }
                ir::tags::Tag::Str => {
                    crate::compiler::lists::emit_str_slice_operands(state, source, operands)
                }
                ir::tags::Tag::Top | ir::tags::Tag::Bottom if state.uses_arrays() => {
                    emit_untyped_slice(state, scratch, &instruction, source, operands)
                }
                lattice => {
                    // A settled kind the loaded tag hides: retag it so the
                    // constant-tag dispatch (protocol kinds included) sees it.
                    let source = match known_tag_of(lattice) {
                        Some(tag) => RuntimeValue::new(source.payload(), tag_const(state, tag)),
                        None => source,
                    };
                    emit_list_slice_operands(state, scratch, &instruction, source, operands)
                }
            };
            // `t[1:3]` on an instance: CPython hands `__getitem__` a slice
            // object, which here is a row of the three bounds wearing
            // `TAG_SLICE` (DESIGN.md#slice-objects-and-run-time-keys).
            let receiver = tagged_by(source, tags, *container);
            let result = if crate::compiler::ops::needs_instance_dunder(state, receiver, "__getitem__") {
                let key = crate::compiler::lists::emit_slice_object(state, [
                    (start_value, *start_none),
                    (end_value, *end_none),
                    (step_value, *step_none),
                ])?;
                let key = tagged(key);
                // A class without `__getitem__` -- a `list` subclass -- is
                // sliced as its base, which the sequence path's protocol arm
                // does for an instance.
                crate::compiler::ops::emit_instance_dunder_or_base(state, scratch, &instruction, receiver,
                    "__getitem__", &[key], sequence_slice)?
            } else {
                sequence_slice(state, scratch)?
            };
            // A slice builds a fresh container, and `escape.rs` has always
            // called this site an allocation (`Inst::Slice => Some("slice")`),
            // so a site the analysis proved frame-local was simply never handed
            // to the region here. `xs[1:]` in a loop inside a function leaked
            // the whole result, 125 B/iter. An *array* slice is a view, which
            // owns no buffer: releasing one frees its descriptor only, and the
            // base is kept alive by `escape.rs`'s view-to-base edge.
            //
            // Only where the lattice settled the container on a sequence this
            // path really builds -- and a string does now too, so its fresh
            // heap string is tracked and released like any other. `Top` is
            // the one tag still excluded: an unsettled value sliced here
            // would reach the list machinery, and releasing what *that*
            // returns for a non-list would put row 0 of the list table on the
            // free list. Not tracking is always safe; this is that rule.
            if matches!(
                tags.tag(*container),
                ir::tags::Tag::List | ir::tags::Tag::Tuple | ir::tags::Tag::Array | ir::tags::Tag::Str
            ) {
                region.track(state, *dst, result)?;
            }
            values.insert(*dst, result);
        }
        // `os.sep`, `string.digits`, `os.environ`. Through the registry's own
        // dispatcher, so a constant is interned the same way and a value member
        // gets the table check it declares. It pushes, so the result comes back
        // off the scratch stack.
        ir::Inst::ModuleMember { dst, qualified, .. } => {
            let (module, member) = split_builtin_member(qualified);
            let instruction = placeholder_instruction("LOAD_ATTR", 0);
            emit_builtin_member(state, scratch, &instruction, module, member)?;
            let value = pop_value(state, scratch)?;
            values.insert(*dst, value);
        }
        ir::Inst::CallStdlib { dst, member, args, kwnames, .. } => {
            // `tagged_by` rather than `tagged`: a stdlib emitter often has to
            // know what it was handed. `csv.writer(f)` has to tell a file open
            // for writing from one open for reading, and the tag is the only
            // thing that says which -- both are files, and only one can be
            // written to.
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| lookup(values, *arg, &func.name).map(|value| tagged_by(value, tags, *arg)))
                .collect::<Result<Vec<_>, _>>()?;
            let instruction = placeholder_instruction("CALL", 0);
            for value in &bound { refuse_bigint(state, value.runtime, "standard-library argument conversion")?; }
            let result = emit_builtin_call(state, scratch, &instruction, member, &bound, kwnames)?;
            // `ArgumentParser()` mints a registry index and hands it back as the
            // payload. Recorded against the value that built it, because that is
            // the name every later use resolves to.
            if let Some(id) = argparser_id(result) {
                argparsers.insert(*dst, id);
            }
            // A csv writer's delimiter is a compile-time constant read off the
            // `delimiter=` keyword, remembered here so the writer's `writerow`
            // uses the same one.
            if member == "csv.writer" || member == "csv.DictWriter" {
                let delimiter = csv_delimiter(state, &instruction, &bound, kwnames)?;
                csv_delimiters.insert(*dst, delimiter);
            }
            // A fresh NumPy result (`effects::numpy_fresh`) the escape analysis
            // proved frame-local. Anything else is not a temporary, and this
            // is a no-op for it.
            region.track(state, *dst, result)?;
            values.insert(*dst, result);
        }
        // Nothing to emit: the binding was resolved at compile time, and what
        // the stack wants is the placeholder the `STORE_NAME` or `IMPORT_FROM`
        // after it consumes. Availability was settled by `can_emit`.
        ir::Inst::Import { dst, .. } => {
            values.insert(
                *dst,
                RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_FLOAT)),
            );
        }
        // A class is the one imported thing pyib can carry as a value, and
        // `class_values.py` is why it must: a name bound this way can be called.
        ir::Inst::ImportFrom { dst, offset, .. } => {
            let resolved = state
                .import_from_symbols
                .get(&(func.name.clone(), *offset))
                .map(|target| state.resolve_symbol_key(target));
            let value = match resolved.and_then(|key| state.classes.get(&key)) {
                Some(info) => RuntimeValue::new(
                    state.f64_type.const_float(info.index as f64),
                    tag_const(state, TAG_CLASS),
                ),
                None => RuntimeValue::new(
                    state.f64_type.const_float(0.0),
                    tag_const(state, TAG_FLOAT),
                ),
            };
            values.insert(*dst, value);
        }
        // The same helper `str()` reaches, which is what makes an f-string
        // substitution and an explicit `str(x)` render identically here as they
        // already do on the emitter's path.
        ir::Inst::FormatValue { dst, val, spec, conversion } => {
            let value = lookup(values, *val, &func.name)?;
            let value = tagged_by(value, tags, *val);
            let rendered = match spec {
                Some(spec) => {
                    let text = format_spec_text(func, *spec)
                        .ok_or_else(|| "computed f-string format spec reached codegen".to_owned())?;
                    emit_format_value(state, value, text, *conversion)?
                }
                None if *conversion == 2 => {
                    let id = state
                        .builder
                        .build_call(
                            state.rt.get("pyib_repr_of"),
                            &[value.runtime.payload().into(), value.runtime.tag().into()],
                            "format_repr",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| "pyib_repr_of returned void".to_owned())?
                        .into_float_value();
                    RuntimeValue::new(id, tag_const(state, TAG_STRING))
                }
                None => emit_to_string(state, value)?,
            };
            emit_propagation_check(state, scratch, &placeholder_instruction("FORMAT_VALUE", 0))?;
            region.track(state, *dst, rendered)?;
            values.insert(*dst, rendered);
        }
        ir::Inst::BuildString { dst, parts } => {
            let bound: Vec<StackValueInfo<'ctx>> = parts
                .iter()
                .map(|part| lookup(values, *part, &func.name).map(|v| tagged_by(v, tags, *part)))
                .collect::<Result<Vec<_>, _>>()?;
            let joined = emit_string_parts(state, bound)?;
            region.track(state, *dst, joined)?;
            values.insert(*dst, joined);
        }
        // The landing pad's body, minus the two things SSA removes: there is no
        // `sp` to rewind, and what the pad pushed is a block parameter now.
        // Nothing to release: the file was read in full at open. `False` is
        // what re-raises an exception from the body, and `can_emit` has checked
        // the manager really is a file.
        // `f(*xs)`. Nothing is bound positionally: the sequence goes over as
        // one value, and the callee either takes a sequence by design
        // (`os.path.join`) or takes nothing but `*args`.
        ir::Inst::CallStar { dst, callee, sequence } => {
            let packed = lookup(values, *sequence, &func.name)?;
            let instruction = placeholder_instruction("CALL_FUNCTION_EX", 0);
            let result = match callee {
                ir::StarCallee::Stdlib(_) => {
                    emit_path_join_sequence(state, scratch, packed)?
                }
                ir::StarCallee::Static(name)
                    if !star_takes_only_varargs(state, &resolve_ir_name(state, &scratch.module, name)) =>
                {
                    // Named or keyword-only parameters: the sequence is bound
                    // against the signature at run time, under the "*"
                    // marker `bind_call_arguments` reads -- the binding
                    // `f(*xs, **kw)` already takes.
                    let qualname = resolve_ir_name(state, &scratch.module, name);
                    let sequence = StackValueInfo { runtime: packed, known_tag: None, known_string_id: None,
                        known_argparser_id: None, known_global_name: None };
                    let star = ["*".to_owned()];
                    emit_direct_call(state, scratch, &instruction, &qualname, &[sequence], Some(&star))?
                }
                ir::StarCallee::Static(name) => {
                    let qualname = resolve_ir_name(state, &scratch.module, name);
                    let target = *state
                        .functions
                        .get(&qualname)
                        .ok_or_else(|| format!("IR star call target '{name}' is not compiled"))?;
                    let ret = state
                        .builder
                        .build_call(
                            target,
                            &[packed.payload().into(), packed.tag().into()],
                            "ir_call_ex",
                        )
                        .map_err(builder_error)?
                        .try_as_basic_value()
                        .basic()
                        .ok_or_else(|| format!("{qualname} returned void"))?
                        .into_struct_value();
                    let value = state
                        .builder
                        .build_extract_value(ret, 0, "ir_call_ex_value")
                        .map_err(builder_error)?
                        .into_float_value();
                    let tag = state
                        .builder
                        .build_extract_value(ret, 1, "ir_call_ex_tag")
                        .map_err(builder_error)?
                        .into_int_value();
                    RuntimeValue::new(value, tag)
                }
            };
            // A callee that raised has to redirect here exactly as it would from
            // the emitter, as with any other call.
            emit_propagation_check(state, scratch, &instruction)?;
            values.insert(*dst, result);
        }
        ir::Inst::ContextExit { dst, manager } => {
            let value = lookup(values, *manager, &func.name)?;
            // Leaving the block normally: `manager.__exit__(None, None, None)`
            // for a class's instance; a file's own exit below otherwise.
            if matches!(tags.tag(*manager), ir::tags::Tag::Object | ir::tags::Tag::Top | ir::tags::Tag::Bottom)
                && !state.member_implementations("__exit__", false).is_empty()
            {
                let none = StackValueInfo { runtime: none_value(state), known_tag: Some(TAG_NONE),
                    known_string_id: None, known_argparser_id: None, known_global_name: None };
                let result = emit_context_protocol(state, scratch, "__exit__",
                    tagged_by(value, tags, *manager), &[none, none, none])?;
                values.insert(*dst, result);
                return Ok(());
            }
            // A read file's `__exit__` has nothing to do -- the contents were
            // slurped at `open` and no descriptor survived the call. A write
            // file's holds a live handle, and closing it is the whole reason
            // `with` is the idiom for writing: without this the bytes sit in
            // stdio's buffer and a read later in the same program sees an empty
            // file.
            if tags.tag(*manager) == ir::tags::Tag::WFile {
                state
                    .builder
                    .build_call(
                        state.rt.get("pyib_file_close"),
                        &[value.payload().into()],
                        "",
                    )
                    .map_err(builder_error)?;
            }
            values.insert(
                *dst,
                RuntimeValue::new(state.f64_type.const_float(0.0), tag_const(state, TAG_BOOL)),
            );
        }
        ir::Inst::Catch { dst } => {
            values.insert(*dst, emit_catch_current(state)?);
        }
        ir::Inst::ExcPush { dst, exc } => {
            let exception = lookup(values, *exc, &func.name)?;
            values.insert(*dst, emit_push_exception(state, exception)?);
        }
        // A class is a compile-time code, and keeping it a *constant* matters
        // downstream: the message rendering asks whether the code is KeyError,
        // which only a constant can answer.
        ir::Inst::ExcClass { dst, name } => {
            let code = exception_class_code(state, &scratch.module, name)
                .ok_or_else(|| format!("'{name}' is not an exception class"))?;
            values.insert(
                *dst,
                RuntimeValue::new(
                    state.f64_type.const_float(code as f64),
                    tag_const(state, TAG_EXC_CLASS),
                ),
            );
        }
        ir::Inst::MakeExc { dst, cls, args } => {
            let class = lookup(values, *cls, &func.name)?;
            let code = exception_code_value(state, class.payload(), "exc_class_code")?;
            let bound: Vec<StackValueInfo<'ctx>> = args
                .iter()
                .map(|arg| lookup(values, *arg, &func.name).map(|v| tagged_by(v, tags, *arg)))
                .collect::<Result<Vec<_>, _>>()?;
            let instance = emit_construct_exception(state, scratch, code, &bound)?;
            values.insert(*dst, instance);
        }
        ir::Inst::SetCause { exc, cause } => {
            let raised = tagged_by(lookup(values, *exc, &func.name)?, tags, *exc);
            let from = tagged_by(lookup(values, *cause, &func.name)?, tags, *cause);
            emit_set_cause(state, scratch, raised, from)?;
        }
        // Put it in flight and stop: the transfer is the terminator, which is
        // either a jump into the handler or `Propagate`.
        ir::Inst::Raise { exc } => {
            let raised = tagged_by(lookup(values, *exc, &func.name)?, tags, *exc);
            emit_raise_value(state, scratch, raised)?;
        }
        ir::Inst::Reraise => emit_reraise_current(state, scratch)?,
        ir::Inst::ExcMatches { dst, exc, cls } => {
            let exception = tagged_by(lookup(values, *exc, &func.name)?, tags, *exc);
            let class = tagged_by(lookup(values, *cls, &func.name)?, tags, *cls);
            let matched = emit_exc_match_info(state, scratch, exception, class)?;
            let as_float = state
                .builder
                .build_unsigned_int_to_float(matched, state.f64_type, "exc_matched_f64")
                .map_err(builder_error)?;
            values.insert(
                *dst,
                RuntimeValue::new(as_float, tag_const(state, TAG_BOOL)),
            );
        }
        ir::Inst::ExcHandled { previous } => {
            let previous = lookup(values, *previous, &func.name)?;
            store_exc_type(state, state.i32_type.const_zero())?;
            // The handler finished, and at the sites `handled_exceptions`
            // accepted that is where the instance dies -- DESIGN.md#memory's first
            // open leak. The set is a program *point* rather than a value,
            // because what the release names is the runtime's
            // currently-handled slot; the proof that nothing else names it is
            // in `escape.rs`.
            if released_exceptions.contains(&(block_id, inst_index)) {
                emit_release_handled_exception(state, previous)?;
            }
            emit_restore_exception(state, previous)?;
        }
    }
    Ok(())
}

/// Whether `f(*xs)` can hand the packed sequence straight to `qualname`: its
/// only parameter is `*args`, so the tuple *is* its argument list.
fn star_takes_only_varargs(state: &CompilerState<'_>, qualname: &str) -> bool {
    state.function_params.get(qualname).is_some_and(Vec::is_empty)
        && state.function_varargs.contains_key(qualname)
        && !state.function_kwargs.contains_key(qualname)
}

/// Mint a row in the range table holding `start`, `end` and `step`, returning
/// the id a `TAG_RANGE` value wears as its payload. `pyib_range_new` in
/// runtime/containers.c; a row is grow-only and owns nothing, so there is no
/// release to match it with.
fn emit_range_new<'ctx>(
    state: &mut CompilerState<'ctx>,
    start: FloatValue<'ctx>,
    end: FloatValue<'ctx>,
    step: FloatValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(
            state.rt.get("pyib_range_new"),
            &[start.into(), end.into(), step.into()],
            "range_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_range_new returned void".to_owned())?
        .into_float_value())
}

/// A range's three bounds, read back out of the table its `MakeRange` minted.
///
/// Only for a range that crossed an edge: the same-block case keeps the values
/// in `ranges`. The payload is a row id with no generation, so `emit_id_index`
/// is the whole of decoding it; the columns are declared against
/// runtime/containers.c and grown lazily by `pyib_range_new`.
fn emit_range_bounds<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(FloatValue<'ctx>, FloatValue<'ctx>, FloatValue<'ctx>), String> {
    let id = emit_id_index(state, value.payload(), "range_id")?;
    let read = |column: PointerValue<'ctx>, name: &str| -> Result<FloatValue<'ctx>, String> {
        let slot = emit_id_table_slot(state, column, state.f64_type.into(), id, name)?;
        Ok(state
            .builder
            .build_load(state.f64_type, slot, name)
            .map_err(builder_error)?
            .into_float_value())
    };
    Ok((
        read(state.range_starts_ptr, "range_start_value")?,
        read(state.range_ends_ptr, "range_end_value")?,
        read(state.range_steps_ptr, "range_step_value")?,
    ))
}

/// Call a complex runtime function taking two packed rows and returning one.
fn emit_complex_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_call(
            state.rt.get(name),
            &[lhs.payload().into(), rhs.payload().into()],
            "complex_op",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{name} returned void"))?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_COMPLEX)))
}

/// Lift a real operand into a complex row, so `z * 2` reaches the complex
/// arithmetic as `(2+0j)` the way CPython's coercion does. Only called for an
/// operand the lattice has *proved* is an int, a float or a bool -- an unknown
/// tag goes through `as_complex_checked` instead.
fn as_complex<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_complex_new"),
            &[
                value.payload().into(),
                state.f64_type.const_float(0.0).into(),
            ],
            "complex_lift",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_complex_new returned void".to_owned())?
        .into_float_value();
    Ok(RuntimeValue::new(id, tag_const(state, TAG_COMPLEX)))
}

/// Both operands of a complex operation, each either a complex row already or
/// lifted from a proved number. An operand whose tag did not settle is checked
/// at runtime: a complex passes through, a number is lifted, and anything else
/// stops the program rather than reading a string id as a row.
fn coerce_complex_pair<'ctx>(
    state: &mut CompilerState<'ctx>,
    (lhs, rhs): (RuntimeValue<'ctx>, RuntimeValue<'ctx>),
) -> Result<(RuntimeValue<'ctx>, RuntimeValue<'ctx>), String> {
    let left = coerce_complex(state, lhs)?;
    let right = coerce_complex(state, rhs)?;
    Ok((left, right))
}

/// One operand, settled or not -- see `coerce_complex_pair`.
fn coerce_complex<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let numeric = |tag: u64| matches!(tag, TAG_INT | TAG_FLOAT | TAG_BOOL);
    match value.tag().get_zero_extended_constant() {
        Some(tag) if tag == TAG_COMPLEX => Ok(value),
        Some(tag) if numeric(tag) => as_complex(state, value),
        Some(_) => Err("a complex operation reached a value that is neither".to_owned()),
        None => {
            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| "no current function for a complex coercion".to_owned())?;
            let is_complex = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.tag(),
                    tag_const(state, TAG_COMPLEX),
                    "coerce_is_complex",
                )
                .map_err(builder_error)?;
            let complex_bb = state.context.append_basic_block(function, "coerce_complex");
            let check_number_bb =
                state.context.append_basic_block(function, "coerce_check_number");
            state
                .builder
                .build_conditional_branch(is_complex, complex_bb, check_number_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(check_number_bb);
            let is_number = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.tag(),
                    tag_const(state, TAG_INT),
                    "coerce_is_int",
                )
                .map_err(builder_error)?;
            let is_float = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.tag(),
                    tag_const(state, TAG_FLOAT),
                    "coerce_is_float",
                )
                .map_err(builder_error)?;
            let is_bool = state
                .builder
                .build_int_compare(
                    inkwell::IntPredicate::EQ,
                    value.tag(),
                    tag_const(state, TAG_BOOL),
                    "coerce_is_bool",
                )
                .map_err(builder_error)?;
            let is_number = state
                .builder
                .build_or(
                    state
                        .builder
                        .build_or(is_number, is_float, "coerce_int_float")
                        .map_err(builder_error)?,
                    is_bool,
                    "coerce_is_number",
                )
                .map_err(builder_error)?;
            let number_bb = state.context.append_basic_block(function, "coerce_number");
            let trap_bb = state.context.append_basic_block(function, "coerce_trap");
            let after_bb = state.context.append_basic_block(function, "coerce_after");
            state
                .builder
                .build_conditional_branch(is_number, number_bb, trap_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(complex_bb);
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(number_bb);
            let lifted = as_complex(state, value)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(trap_bb);
            emit_trap(state, "pyib: complex arithmetic on a value that is not a number")?;

            state.builder.position_at_end(after_bb);
            let joined = state
                .builder
                .build_phi(state.f64_type, "coerce_join")
                .map_err(builder_error)?;
            let as_is = value.payload();
            let lifted_value = lifted.payload();
            joined.add_incoming(&[
                (&inkwell::values::BasicValueEnum::FloatValue(as_is), complex_bb),
                (&inkwell::values::BasicValueEnum::FloatValue(lifted_value), number_bb),
            ]);
            Ok(RuntimeValue::new(
                joined.as_basic_value().into_float_value(),
                tag_const(state, TAG_COMPLEX),
            ))
        }
    }
}

/// One part of a complex row, through the runtime's own accessor.
fn emit_complex_part<'ctx>(
    state: &mut CompilerState<'ctx>,
    payload: FloatValue<'ctx>,
    helper: &str,
) -> Result<FloatValue<'ctx>, String> {
    Ok(state
        .builder
        .build_call(state.rt.get(helper), &[payload.into()], "complex_part")
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| format!("{helper} returned void"))?
        .into_float_value())
}

/// The two parts of a complex operand, however it is being carried: from the
/// unboxed map when the emitter already has them, out of the row when it does
/// not, and `(x, 0)` for a number -- the lift `coerce_complex` pays a row for.
fn complex_parts_of<'ctx>(
    state: &mut CompilerState<'ctx>,
    values: &HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    complex_parts: &HashMap<ir::ValueId, (FloatValue<'ctx>, FloatValue<'ctx>)>,
    tags: &ir::tags::TagInfo,
    id: ir::ValueId,
    name: &str,
) -> Result<(FloatValue<'ctx>, FloatValue<'ctx>), String> {
    if let Some(parts) = complex_parts.get(&id) {
        return Ok(*parts);
    }
    let value = lookup(values, id, name)?;
    refuse_bigint(state, value, "complex coercion")?;
    if tags.tag(id) == ir::tags::Tag::Complex {
        let re = emit_complex_part(state, value.payload(), "pyib_complex_real")?;
        let im = emit_complex_part(state, value.payload(), "pyib_complex_imag")?;
        return Ok((re, im));
    }
    Ok((value.payload(), state.f64_type.const_float(0.0)))
}

/// Hand on a complex the emitter computed as parts: kept as parts when the
/// pre-scan proved nothing wants its row, minted into one when something does.
fn deliver_complex<'ctx>(
    state: &mut CompilerState<'ctx>,
    dst: ir::ValueId,
    parts: (FloatValue<'ctx>, FloatValue<'ctx>),
    unboxed_complex: &HashSet<ir::ValueId>,
    complex_parts: &mut HashMap<ir::ValueId, (FloatValue<'ctx>, FloatValue<'ctx>)>,
    values: &mut HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    region: &FrameRegion<'ctx>,
) -> Result<(), String> {
    if unboxed_complex.contains(&dst) {
        complex_parts.insert(dst, parts);
        return Ok(());
    }
    let id = state
        .builder
        .build_call(
            state.rt.get("pyib_complex_new"),
            &[parts.0.into(), parts.1.into()],
            "complex_new",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_complex_new returned void".to_owned())?
        .into_float_value();
    let result = RuntimeValue::new(id, tag_const(state, TAG_COMPLEX));
    region.track(state, dst, result)?;
    values.insert(dst, result);
    Ok(())
}

/// `+`, `-` and `*` over parts, in `pyib_complex_mul`'s own operand order so
/// the answer is bit-identical to the row version. `None` for an operator the
/// registers cannot do: division's Smith algorithm is a branch rather than an
/// expression, and the pre-scan keeps it -- and everything reading its result
/// -- boxed.
fn emit_complex_parts_binary<'ctx>(
    state: &mut CompilerState<'ctx>,
    op: ir::types::BinOp,
    lhs: (FloatValue<'ctx>, FloatValue<'ctx>),
    rhs: (FloatValue<'ctx>, FloatValue<'ctx>),
) -> Result<Option<(FloatValue<'ctx>, FloatValue<'ctx>)>, String> {
    let (ar, ai) = lhs;
    let (br, bi) = rhs;
    let builder = &state.builder;
    let parts = match op {
        ir::types::BinOp::Add => (
            builder.build_float_add(ar, br, "complex_re").map_err(builder_error)?,
            builder.build_float_add(ai, bi, "complex_im").map_err(builder_error)?,
        ),
        ir::types::BinOp::Sub => (
            builder.build_float_sub(ar, br, "complex_re").map_err(builder_error)?,
            builder.build_float_sub(ai, bi, "complex_im").map_err(builder_error)?,
        ),
        ir::types::BinOp::Mul => {
            let rr = builder.build_float_mul(ar, br, "complex_rr").map_err(builder_error)?;
            let ii = builder.build_float_mul(ai, bi, "complex_ii").map_err(builder_error)?;
            let ri = builder.build_float_mul(ar, bi, "complex_ri").map_err(builder_error)?;
            let ir_ = builder.build_float_mul(ai, br, "complex_ir").map_err(builder_error)?;
            (
                builder.build_float_sub(rr, ii, "complex_re").map_err(builder_error)?,
                builder.build_float_add(ri, ir_, "complex_im").map_err(builder_error)?,
            )
        }
        _ => return Ok(None),
    };
    Ok(Some(parts))
}

/// `z ** n` over parts. The exponent is checked for integrality exactly as the
/// row path checks it -- `z ** 0.5` traps rather than silently truncating --
/// and the power itself is the runtime's square-and-multiply, which is
/// `c_powi`'s loop, entered through the door that neither reads a row nor
/// mints one.
fn emit_complex_parts_pow<'ctx>(
    state: &mut CompilerState<'ctx>,
    base: (FloatValue<'ctx>, FloatValue<'ctx>),
    exponent: FloatValue<'ctx>,
) -> Result<(FloatValue<'ctx>, FloatValue<'ctx>), String> {
    let truncated = state
        .builder
        .build_float_to_signed_int(exponent, state.i32_type, "complex_pow_n")
        .map_err(builder_error)?;
    let back = state
        .builder
        .build_signed_int_to_float(truncated, state.f64_type, "complex_pow_n_back")
        .map_err(builder_error)?;
    let integral = state
        .builder
        .build_float_compare(FloatPredicate::OEQ, exponent, back, "complex_pow_integral")
        .map_err(builder_error)?;
    let function = state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_parent())
        .ok_or_else(|| "no current function for a complex power".to_owned())?;
    let bad_bb = state.context.append_basic_block(function, "complex_pow_bad");
    let ok_bb = state.context.append_basic_block(function, "complex_pow_ok");
    state
        .builder
        .build_conditional_branch(integral, ok_bb, bad_bb)
        .map_err(builder_error)?;
    state.builder.position_at_end(bad_bb);
    emit_trap(state, "pyib: complex ** fractional is not supported")?;
    state.builder.position_at_end(ok_bb);
    let out_im = entry_alloca(state, state.f64_type, "complex_pow_im")?;
    let re = state
        .builder
        .build_call(
            state.rt.get("pyib_complex_pow_parts"),
            &[base.0.into(), base.1.into(), truncated.into(), out_im.into()],
            "complex_pow_parts",
        )
        .map_err(builder_error)?
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "pyib_complex_pow_parts returned void".to_owned())?
        .into_float_value();
    let im = state
        .builder
        .build_load(state.f64_type, out_im, "complex_pow_im_value")
        .map_err(builder_error)?
        .into_float_value();
    Ok((re, im))
}

/// Complex arithmetic, one operator at a time. The number side of a mixed
/// operation is lifted; an operator with no complex meaning refuses, naming
/// itself.
fn emit_complex_binary<'ctx>(
    state: &mut CompilerState<'ctx>,
    symbol: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    // The exponent is read *before* any coercion: `**` never lifts its right
    // operand, because the power needs the integer itself, not a row that
    // would carry it.
    if symbol == "**" {
        refuse_bigint(state, rhs, "complex exponentiation")?;
        if rhs.tag().get_zero_extended_constant() == Some(TAG_COMPLEX) {
            return Err("complex ** complex is not supported".to_owned());
        }
        let base = coerce_complex(state, lhs)?;
        let exponent = rhs.payload();
        let truncated = state
            .builder
            .build_float_to_signed_int(exponent, state.i32_type, "complex_pow_n")
            .map_err(builder_error)?;
        let back = state
            .builder
            .build_signed_int_to_float(truncated, state.f64_type, "complex_pow_n_back")
            .map_err(builder_error)?;
        let integral = state
            .builder
            .build_float_compare(FloatPredicate::OEQ, exponent, back, "complex_pow_integral")
            .map_err(builder_error)?;
        let function = state
            .builder
            .get_insert_block()
            .and_then(|block| block.get_parent())
            .ok_or_else(|| "no current function for a complex power".to_owned())?;
        let bad_bb = state.context.append_basic_block(function, "complex_pow_bad");
        let ok_bb = state.context.append_basic_block(function, "complex_pow_ok");
        state
            .builder
            .build_conditional_branch(integral, ok_bb, bad_bb)
            .map_err(builder_error)?;
        state.builder.position_at_end(bad_bb);
        emit_trap(state, "pyib: complex ** fractional is not supported")?;
        state.builder.position_at_end(ok_bb);
        let id = state
            .builder
            .build_call(
                state.rt.get("pyib_complex_pow_int"),
                &[base.payload().into(), truncated.into()],
                "complex_pow",
            )
            .map_err(builder_error)?
            .try_as_basic_value()
            .basic()
            .ok_or_else(|| "pyib_complex_pow_int returned void".to_owned())?
            .into_float_value();
        return Ok(RuntimeValue::new(id, tag_const(state, TAG_COMPLEX)));
    }
    let (lhs, rhs) = coerce_complex_pair(state, (lhs, rhs))?;
    let call = |state: &mut CompilerState<'ctx>, name: &str| {
        emit_complex_call(state, name, lhs, rhs)
    };
    match symbol {
        "+" => call(state, "pyib_complex_add"),
        "-" => call(state, "pyib_complex_sub"),
        "*" => call(state, "pyib_complex_mul"),
        "/" => call(state, "pyib_complex_div"),
        other => Err(format!("complex {other} complex is not supported")),
    }
}

/// Unimplemented integer consumers must never reinterpret a heap id as a
/// numeric payload. Keep this runtime guard for values whose tag is unsettled.
/// `-v` (`negate`) or `~v` on a scalar. An int, bool or float (and a BigInt,
/// for `-`) stays inline; any other kind -- a complex, None, a container --
/// goes to `pyib_value_unary` (runtime/protocol.c), which negates what can be
/// negated and raises CPython's TypeError for the rest. The inline arms alone
/// negated any payload as a number, so `-x` on an untyped list printed the
/// list and on a tuple read list row -1.
fn emit_unary_number<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    operand: RuntimeValue<'ctx>,
    negate: bool,
) -> Result<RuntimeValue<'ctx>, String> {
    let numbers: &[u64] = if negate { &[TAG_INT, TAG_BOOL, TAG_FLOAT, TAG_BIGINT] } else { &[TAG_INT, TAG_BOOL] };
    let inline = |state: &mut CompilerState<'ctx>, _: &mut UnitState<'ctx>| {
        if negate {
            return emit_scalar_neg(state, operand);
        }
        // `~n` on an int is `-n - 1`, exactly representable in the same double.
        let negated = state.builder.build_float_neg(operand.payload(), "ir_invert_neg").map_err(builder_error)?;
        let result = state
            .builder
            .build_float_sub(negated, state.f64_type.const_float(1.0), "ir_invert")
            .map_err(builder_error)?;
        Ok(RuntimeValue::new(result, tag_const(state, TAG_INT)))
    };
    match operand.tag().get_zero_extended_constant() {
        Some(tag) if numbers.contains(&tag) => inline(state, scratch),
        Some(_) => super::protocol::emit_protocol_unary(state, scratch, operand, negate),
        None => {
            let fast = emit_tag_in(state, operand.tag(), numbers)?;
            emit_branch_value(state, scratch, fast, inline, |state, scratch| {
                super::protocol::emit_protocol_unary(state, scratch, operand, negate)
            })
        }
    }
}

fn emit_scalar_neg<'ctx>(state: &mut CompilerState<'ctx>, operand: RuntimeValue<'ctx>) -> Result<RuntimeValue<'ctx>, String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or_else(|| "missing function for integer negation".to_owned())?;
    let big = state.context.append_basic_block(function, "neg_bigint");
    let small = state.context.append_basic_block(function, "neg_payload");
    let done = state.context.append_basic_block(function, "neg_ready");
    let is_big = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        operand.tag(), tag_const(state, TAG_BIGINT), "neg_is_bigint").map_err(builder_error)?;
    let is_int = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        operand.tag(), tag_const(state, TAG_INT), "neg_is_inline_int").map_err(builder_error)?;
    let is_bool = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        operand.tag(), tag_const(state, TAG_BOOL), "neg_is_integer_bool").map_err(builder_error)?;
    let inline = state.builder.build_or(is_int, is_bool, "neg_is_inline_integer").map_err(builder_error)?;
    let integer = state.builder.build_or(is_big, inline, "neg_is_integer").map_err(builder_error)?;
    state.builder.build_conditional_branch(integer, big, small).map_err(builder_error)?;
    state.builder.position_at_end(big);
    let zero = RuntimeValue::new(state.f64_type.const_zero(), tag_const(state, TAG_INT));
    let large_result = emit_checked_scalar_arithmetic(state, None, zero, operand, "-")?;
    let big_end = state.builder.get_insert_block().ok_or("missing integer negation block")?;
    state.builder.build_unconditional_branch(done).map_err(builder_error)?;
    state.builder.position_at_end(small);
    let payload = state.builder.build_float_neg(operand.payload(), "neg_payload_value").map_err(builder_error)?;
    let is_bool = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        operand.tag(), tag_const(state, TAG_BOOL), "neg_is_bool").map_err(builder_error)?;
    let tag = state.builder.build_select(is_bool, tag_const(state, TAG_INT), operand.tag(), "neg_tag")
        .map_err(builder_error)?.into_int_value();
    state.builder.build_unconditional_branch(done).map_err(builder_error)?;
    state.builder.position_at_end(done);
    let result = state.builder.build_phi(state.f64_type, "neg_result").map_err(builder_error)?;
    result.add_incoming(&[(&large_result.payload(), big_end), (&payload, small)]);
    let kind = state.builder.build_phi(state.i32_type, "neg_result_tag").map_err(builder_error)?;
    kind.add_incoming(&[(&large_result.tag(), big_end), (&tag, small)]);
    Ok(RuntimeValue::new(result.as_basic_value().into_float_value(), kind.as_basic_value().into_int_value()))
}

pub(crate) fn refuse_bigint<'ctx>(
    state: &mut CompilerState<'ctx>, value: RuntimeValue<'ctx>, operation: &str,
) -> Result<(), String> {
    if value.tag().get_zero_extended_constant().is_some_and(|tag| tag != TAG_BIGINT) {
        return Ok(());
    }
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or_else(|| "missing function for integer representation guard".to_owned())?;
    let bad = state.context.append_basic_block(function, "bigint_unsupported");
    let ok = state.context.append_basic_block(function, "bigint_operand_ok");
    let is_big = state.builder.build_int_compare(inkwell::IntPredicate::EQ,
        value.tag(), tag_const(state, TAG_BIGINT), "operand_is_bigint").map_err(builder_error)?;
    state.builder.build_conditional_branch(is_big, bad, ok).map_err(builder_error)?;
    state.builder.position_at_end(bad);
    emit_trap(state, &format!("pyib: BigInt {operation} is not supported yet"))?;
    state.builder.position_at_end(ok);
    Ok(())
}

fn emit_const<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    value: &ir::Const,
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(match value {
        ir::Const::None => none_value(state),
        ir::Const::Bool(flag) => RuntimeValue::new(
            state.f64_type.const_float(f64::from(u8::from(*flag))),
            tag_const(state, TAG_BOOL),
        ),
        ir::Const::Int(number) => RuntimeValue::new(
            state.f64_type.const_float(crate::numeric::integer_payload(*number)?),
            tag_const(state, TAG_INT),
        ),
        ir::Const::BigInt(decimal) => emit_bigint_literal(state, decimal)?,
        ir::Const::Float(number) => RuntimeValue::new(
            state.f64_type.const_float(*number),
            tag_const(state, TAG_FLOAT),
        ),
        // Never read: `MakeFunction` is the only consumer, and it discards it.
        // The emitter pushes the same placeholder here.
        ir::Const::CodeObject(_) => RuntimeValue::new(
            state.f64_type.const_float(0.0),
            tag_const(state, TAG_FLOAT),
        ),
        // Built element by element rather than carried across as a literal:
        // the elements are constants themselves, so this emits each one and
        // hands the lot to the sequence builder. Building here rather than
        // pushing the elements and letting `BuildSeq` pop them back is what
        // makes a long literal work: the operand stack is a fixed
        // `STACK_DEPTH` array, and a constant tuple has no bound -- `xs =
        // [...]` over more than a thousand items compiles to one `LOAD_CONST`
        // of the whole tuple. The emitter builds its constant tuples the same
        // way, in `emit_const_array_tuple`.
        ir::Const::Tuple(items) => {
            let mut elements = Vec::with_capacity(items.len());
            for item in items {
                elements.push(emit_const(state, scratch, item)?);
            }
            emit_build_sequence_value(state, scratch, &elements, TAG_TUPLE)?
        }
        ir::Const::Str(text) if text == ir::lower::UNSET_MARK => RuntimeValue::new(
            state.f64_type.const_float(0.0),
            tag_const(state, TAG_UNSET),
        ),
        ir::Const::Str(text) => {
            // Interned by `collect_string_constants` before any unit compiles,
            // and every string in the IR came from a `LOAD_CONST`, so a miss is
            // a bug rather than a runtime condition.
            let id = string_id(state, text)?;
            runtime_string_value(state, id)?
        }
        ir::Const::Complex(re, im) => {
            let id = state
                .builder
                .build_call(
                    state.rt.get("pyib_complex_new"),
                    &[
                        state.f64_type.const_float(*re).into(),
                        state.f64_type.const_float(*im).into(),
                    ],
                    "complex_const",
                )
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "pyib_complex_new returned void".to_owned())?
                .into_float_value();
            RuntimeValue::new(id, tag_const(state, TAG_COMPLEX))
        }
    })
}

fn emit_terminator<'ctx>(
    state: &mut CompilerState<'ctx>,
    scratch: &mut UnitState<'ctx>,
    func_ir: &ir::Func,
    term: &ir::Terminator,
    blocks: &[BasicBlock<'ctx>],
    phis: &[Vec<(PhiValue<'ctx>, PhiValue<'ctx>)>],
    values: &HashMap<ir::ValueId, RuntimeValue<'ctx>>,
    iters: &mut HashMap<ir::ValueId, IteratorSlots<'ctx>>,
    func_name: &str,
    gen_state_ptr: Option<PointerValue<'ctx>>,
    degen: Option<&ir::degen::Degen>,
    region: &FrameRegion<'ctx>,
    slots: &[Slot<'ctx>],
    // The index-loop rewrite's state, shared with `emit_inst`: which
    // `ForIter`s consume an `enumerate`/`zip` result directly, the source lists
    // each call iterates, and the counter each loop's element is.
    for_iter_call: &HashMap<ir::ValueId, ir::ValueId>,
    enumerate_sources: &HashMap<ir::ValueId, Vec<RuntimeValue<'ctx>>>,
    index_loops: &mut HashMap<ir::ValueId, (FloatValue<'ctx>, Vec<RuntimeValue<'ctx>>)>,
) -> Result<(), String> {
    match term {
        ir::Terminator::Jump { target, args } => {
            wire_edge(state, func_ir, phis, *target, args, values, iters, func_name)?;
            state
                .builder
                .build_unconditional_branch(blocks[target.0 as usize])
                .map_err(builder_error)?;
        }
        ir::Terminator::Branch {
            cond,
            then_block,
            then_args,
            else_block,
            else_args,
        } => {
            let value = lookup(values, *cond, func_name)?;
            // Truthiness rather than a bare compare: `if xs:` on a list is
            // emptiness, not a payload test.
            push_value(state, scratch, value)?;
            let info = pop_value_info(state, scratch)?;
            let truthy = emit_truthy(state, scratch, info)?;
            // After `emit_truthy`, which may have split the block -- so both
            // edges are wired from wherever the builder actually is now.
            wire_edge(state, func_ir, phis, *then_block, then_args, values, iters, func_name)?;
            wire_edge(state, func_ir, phis, *else_block, else_args, values, iters, func_name)?;
            state
                .builder
                .build_conditional_branch(
                    truthy,
                    blocks[then_block.0 as usize],
                    blocks[else_block.0 as usize],
                )
                .map_err(builder_error)?;
        }
        ir::Terminator::Return(value) => {
            let runtime = lookup(values, *value, func_name)?;
            // Before the return itself, and after the value is in hand: what is
            // being returned escapes by definition, so it is not tracked, and
            // freeing the frame's temporaries cannot touch it.
            region.exit(state, slots)?;
            // A generator returning means it is *exhausted*, not that it
            // produced a value, and the flag is what the driving loop reads to
            // stop -- `emit_unit_return`'s generator path, which this cannot
            // call because the rest of it runs the end-of-program cleanup.
            if gen_state_ptr.is_some() {
                state
                    .builder
                    .build_store(state.gen_done_ptr, state.i32_type.const_int(1, false))
                    .map_err(builder_error)?;
            }
            // Otherwise `emit_unit_return`'s non-generator, no-cleanup path:
            // neither applies to anything the lowerer accepts.
            emit_tagged_return(state, runtime)?;
        }
        ir::Terminator::ForIter {
            iter,
            element,
            body,
            body_args,
            exit,
            exit_args,
            exhausted,
        } => {
            let slots = *iters
                .get(iter)
                .ok_or_else(|| format!("{func_name}: {iter} has no iterator state"))?;
            let receiver = lookup(values, *iter, func_name)?;
            emit_dict_iteration_check(state, scratch, receiver, slots.end_ptr)?;
            let step = emit_iter_step(state, slots)?;

            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| format!("{func_name}: no function while stepping an iterator"))?;
            let yield_bb = state.context.append_basic_block(function, "ir_iter_yield");

            // A `yield from` over a sequence evaluates to `None`: a list has no
            // return value, and this is the whole of what the exhausted edge
            // leaves behind. `for` leaves nothing, so there is nothing to add.
            let mut done_values = values.clone();
            let mut done_args = exit_args.clone();
            if let Some(exhausted) = exhausted {
                done_values.insert(*exhausted, none_value(state));
                done_args.push(*exhausted);
            }
            // The exhausted edge leaves from here; the taken one leaves from
            // `yield_bb`, after the element exists. Wiring each from where it
            // actually leaves is why `wire_edge` reads the builder's block.
            wire_edge(state, func_ir, phis, *exit, &done_args, &done_values, iters, func_name)?;
            state
                .builder
                .build_conditional_branch(step.has_next, yield_bb, blocks[exit.0 as usize])
                .map_err(builder_error)?;

            state.builder.position_at_end(yield_bb);
            state
                .builder
                .build_store(slots.current_ptr, step.next)
                .map_err(builder_error)?;
            // An index-loop `enumerate`/`zip` needs no element fetch at all:
            // the counter the loop is already stepping *is* the index, and the
            // body's unpacking subscripts read the sources with it. One counter,
            // tagged `Int`, in place of the tuple `pyib_enumerate` would have
            // built.
            let item = match for_iter_call.get(iter) {
                Some(call) => {
                    let sources = enumerate_sources
                        .get(call)
                        .ok_or_else(|| format!("{func_name}: index loop has no sources"))?
                        .clone();
                    index_loops.insert(*element, (step.current, sources));
                    RuntimeValue::new(step.current, tag_const(state, TAG_INT))
                }
                None => {
                    emit_iter_item(state, scratch, tagged(receiver), step.current)?
                }
            };
            // The element is the body's last parameter, so it goes on the end of
            // the edge's arguments -- no edge carries it, the step made it.
            let mut with_element = values.clone();
            with_element.insert(*element, item);
            let mut args = body_args.clone();
            args.push(*element);
            wire_edge(state, func_ir, phis, *body, &args, &with_element, iters, func_name)?;
            state
                .builder
                .build_unconditional_branch(blocks[body.0 as usize])
                .map_err(builder_error)?;
        }
        // The other loop shape: step the generator, and let the `done` flag it
        // sets decide whether what came back is an item or the end. No position
        // to keep and no length to reach -- the generator's own frame is its
        // place, which is what `degen` built.
        ir::Terminator::StepGen {
            gen,
            item,
            body,
            body_args,
            exit,
            exit_args,
            exhausted,
        } => {
            let generator = lookup(values, *gen, func_name)?;
            // `Preset`, not `NoValue`: a `yield from` wrote what it is passing
            // down in this very block (`Inst::SetSent`), and a plain `for` over
            // a generator wrote `None` there for the same reason.
            let stepped = emit_generator_step(state, generator, StepSent::Preset)?;
            emit_propagation_check(state, scratch, &placeholder_instruction("CALL", 0))?;
            let finished = emit_generator_done(state)?;

            let function = state
                .builder
                .get_insert_block()
                .and_then(|block| block.get_parent())
                .ok_or_else(|| format!("{func_name}: no function while stepping a generator"))?;
            let yield_bb = state.context.append_basic_block(function, "ir_gen_yield");

            // The step that reports "done" returns the sub-generator's *return
            // value*, which is exactly what `result = yield from g()` evaluates
            // to -- so the same value is the item on one edge and the result on
            // the other, and which one it is is what `done` says.
            let mut done_values = values.clone();
            let mut done_args = exit_args.clone();
            if let Some(exhausted) = exhausted {
                done_values.insert(*exhausted, stepped);
                done_args.push(*exhausted);
            }
            // Wired from wherever the step left the builder: dispatching on the
            // generator's kind is a switch, so this is not the block the
            // terminator started in.
            wire_edge(state, func_ir, phis, *exit, &done_args, &done_values, iters, func_name)?;
            state
                .builder
                .build_conditional_branch(finished, blocks[exit.0 as usize], yield_bb)
                .map_err(builder_error)?;

            state.builder.position_at_end(yield_bb);
            let mut with_item = values.clone();
            with_item.insert(*item, stepped);
            let mut args = body_args.clone();
            args.push(*item);
            wire_edge(state, func_ir, phis, *body, &args, &with_item, iters, func_name)?;
            state
                .builder
                .build_unconditional_branch(blocks[body.0 as usize])
                .map_err(builder_error)?;
        }
        // Leave with the exception in flight, for the caller's own propagation
        // check to find. No cleanup runs: a list the caller might catch and read
        // has to stay alive.
        ir::Terminator::Propagate => {
            if gen_state_ptr.is_some() {
                state.builder.build_store(state.gen_done_ptr, state.i32_type.const_int(1, false))
                    .map_err(builder_error)?;
            }
            emit_exc_return(state)?;
        }
        ir::Terminator::Trap(reason) => emit_trap(state, reason)?,
        // Record where to come back to, then return the value with `done` clear.
        // Nothing else: `degen` put everything that has to survive into
        // frame-backed locals, so this is the whole of a suspension.
        ir::Terminator::Suspend { value, resume } => {
            let runtime = lookup(values, *value, func_name)?;
            let state_ptr = gen_state_ptr
                .ok_or_else(|| format!("{func_name}: a suspension outside a generator"))?;
            // The index is the resume list's position, which is what the entry
            // switch above was built from -- one list, so the switch and the
            // suspension cannot disagree about which point is which.
            let index = degen
                .and_then(|degen| {
                    degen
                        .resume_blocks
                        .iter()
                        .position(|block| block == resume)
                })
                .ok_or_else(|| format!("{func_name}: bb{} is not a resume point", resume.0))?;
            state
                .builder
                .build_store(state_ptr, state.i32_type.const_int(index as u64, false))
                .map_err(builder_error)?;
            state
                .builder
                .build_store(state.gen_done_ptr, state.i32_type.const_zero())
                .map_err(builder_error)?;
            emit_tagged_return(state, runtime)?;
        }
        // `degen` is what erases these, and it runs on every generator before
        // codegen sees one -- so this is the pass having been skipped rather
        // than an unsupported construct.
        ir::Terminator::Yield { .. } => {
            return Err(format!("{func_name}: a suspension needs the degen pass"));
        }
        ir::Terminator::Unset => {
            return Err(format!("{func_name}: the verifier let an unset terminator through"));
        }
    }
    Ok(())
}


/// The number-first arm of an untyped binary operator (see its caller): two
/// int/bool operands, or two numbers with a float among them, computed
/// directly; every other combination -- and a zero divisor, whose
/// ZeroDivisionError the general path raises -- branches to the block the
/// builder is left in, where the general path is emitted. Returns the
/// numbers' result, the block it is available in, and the merge block both
/// arms branch to.
fn emit_untyped_number_arm<'ctx>(
    state: &mut CompilerState<'ctx>,
    symbol: &str,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<(RuntimeValue<'ctx>, inkwell::basic_block::BasicBlock<'ctx>,
            inkwell::basic_block::BasicBlock<'ctx>), String> {
    let function = state.builder.get_insert_block().and_then(|b| b.get_parent())
        .ok_or("binary operator outside a function")?;
    let rest_bb = state.context.append_basic_block(function, "untyped_bin_rest");
    let number_bb = state.context.append_basic_block(function, "untyped_bin_number");
    let merge_bb = state.context.append_basic_block(function, "untyped_bin_joined");
    let is = |value: RuntimeValue<'ctx>, tag: u64, label: &str| {
        state.builder.build_int_compare(inkwell::IntPredicate::EQ, value.tag(),
            tag_const(state, tag), label).map_err(builder_error)
    };
    let or = |a, b, label: &str| state.builder.build_or(a, b, label).map_err(builder_error);
    let and = |a, b, label: &str| state.builder.build_and(a, b, label).map_err(builder_error);
    let left_int = or(is(lhs, TAG_INT, "fast_lhs_int")?, is(lhs, TAG_BOOL, "fast_lhs_bool")?, "fast_lhs_integral")?;
    let right_int = or(is(rhs, TAG_INT, "fast_rhs_int")?, is(rhs, TAG_BOOL, "fast_rhs_bool")?, "fast_rhs_integral")?;
    let left_number = or(left_int, is(lhs, TAG_FLOAT, "fast_lhs_float")?, "fast_lhs_number")?;
    let right_number = or(right_int, is(rhs, TAG_FLOAT, "fast_rhs_float")?, "fast_rhs_number")?;
    let ints = and(left_int, right_int, "fast_ints")?;
    let numbers = and(left_number, right_number, "fast_numbers")?;
    let nonzero = state.builder.build_float_compare(inkwell::FloatPredicate::ONE, rhs.payload(),
        state.f64_type.const_zero(), "fast_divisor_nonzero").map_err(builder_error)?;
    let mut incoming: Vec<(RuntimeValue<'ctx>, inkwell::basic_block::BasicBlock<'ctx>)> = Vec::new();
    match symbol {
        "+" | "-" | "*" => {
            let integral_bb = state.context.append_basic_block(function, "untyped_bin_ints");
            let float_test_bb = state.context.append_basic_block(function, "untyped_bin_float_test");
            let float_bb = state.context.append_basic_block(function, "untyped_bin_floats");
            state.builder.build_conditional_branch(ints, integral_bb, float_test_bb).map_err(builder_error)?;
            state.builder.position_at_end(float_test_bb);
            // An int's payload is the double float(int) is, so a mixed pair
            // is the float operation on the payloads, as CPython computes it.
            state.builder.build_conditional_branch(numbers, float_bb, rest_bb).map_err(builder_error)?;
            state.builder.position_at_end(integral_bb);
            let integral = super::ops::emit_checked_scalar_arithmetic(state, None, lhs, rhs, symbol)?;
            let integral_end = state.builder.get_insert_block().ok_or("no block after int arm")?;
            state.builder.build_unconditional_branch(number_bb).map_err(builder_error)?;
            incoming.push((integral, integral_end));
            state.builder.position_at_end(float_bb);
            let float = match symbol {
                "+" => state.builder.build_float_add(lhs.payload(), rhs.payload(), "fast_fadd"),
                "-" => state.builder.build_float_sub(lhs.payload(), rhs.payload(), "fast_fsub"),
                _ => state.builder.build_float_mul(lhs.payload(), rhs.payload(), "fast_fmul"),
            }.map_err(builder_error)?;
            state.builder.build_unconditional_branch(number_bb).map_err(builder_error)?;
            incoming.push((RuntimeValue::new(float, tag_const(state, TAG_FLOAT)), float_bb));
        }
        // Small integers are exact doubles, so the correctly rounded f64
        // quotient is CPython's int / int as well as its float division.
        "/" => {
            let divide_bb = state.context.append_basic_block(function, "untyped_bin_fdiv");
            let take = and(numbers, nonzero, "fast_divide")?;
            state.builder.build_conditional_branch(take, divide_bb, rest_bb).map_err(builder_error)?;
            state.builder.position_at_end(divide_bb);
            let quotient = state.builder.build_float_div(lhs.payload(), rhs.payload(), "fast_fdiv")
                .map_err(builder_error)?;
            state.builder.build_unconditional_branch(number_bb).map_err(builder_error)?;
            incoming.push((RuntimeValue::new(quotient, tag_const(state, TAG_FLOAT)), divide_bb));
        }
        // Floor division and modulo of two small integers in i64: neither
        // can overflow there, and both results stay small.
        _ => {
            let fabs = match state.module.get_function("llvm.fabs.f64") {
                Some(function) => function,
                None => state.module.add_function("llvm.fabs.f64",
                    state.f64_type.fn_type(&[state.f64_type.into()], false), None),
            };
            let limit = state.f64_type.const_float(crate::numeric::SMALL_INTEGER_MAX as f64);
            let mut small = ints;
            for value in [lhs, rhs] {
                let magnitude = state.builder.build_call(fabs, &[value.payload().into()], "fast_magnitude")
                    .map_err(builder_error)?.try_as_basic_value().basic()
                    .ok_or("llvm.fabs.f64 returned void")?.into_float_value();
                let within = state.builder.build_float_compare(inkwell::FloatPredicate::OLE, magnitude,
                    limit, "fast_within").map_err(builder_error)?;
                small = and(small, within, "fast_small")?;
            }
            let take = and(small, nonzero, "fast_floor")?;
            let floor_bb = state.context.append_basic_block(function, "untyped_bin_floor");
            state.builder.build_conditional_branch(take, floor_bb, rest_bb).map_err(builder_error)?;
            state.builder.position_at_end(floor_bb);
            let i64_type = state.context.i64_type();
            let a = state.builder.build_float_to_signed_int(lhs.payload(), i64_type, "fast_a").map_err(builder_error)?;
            let b = state.builder.build_float_to_signed_int(rhs.payload(), i64_type, "fast_b").map_err(builder_error)?;
            let quotient = state.builder.build_int_signed_div(a, b, "fast_quotient").map_err(builder_error)?;
            let remainder = state.builder.build_int_signed_rem(a, b, "fast_remainder").map_err(builder_error)?;
            let zero = i64_type.const_zero();
            let inexact = state.builder.build_int_compare(inkwell::IntPredicate::NE, remainder, zero, "fast_inexact")
                .map_err(builder_error)?;
            let remainder_negative = state.builder.build_int_compare(inkwell::IntPredicate::SLT, remainder, zero, "fast_r_negative")
                .map_err(builder_error)?;
            let divisor_negative = state.builder.build_int_compare(inkwell::IntPredicate::SLT, b, zero, "fast_b_negative")
                .map_err(builder_error)?;
            let signs_differ = state.builder.build_xor(remainder_negative, divisor_negative, "fast_signs_differ")
                .map_err(builder_error)?;
            let adjust = and(inexact, signs_differ, "fast_adjust")?;
            let result = if symbol == "//" {
                let lowered = state.builder.build_int_sub(quotient, i64_type.const_int(1, false), "fast_floor_q")
                    .map_err(builder_error)?;
                state.builder.build_select(adjust, lowered, quotient, "fast_floor_div").map_err(builder_error)?
            } else {
                let raised = state.builder.build_int_add(remainder, b, "fast_mod_r").map_err(builder_error)?;
                state.builder.build_select(adjust, raised, remainder, "fast_mod").map_err(builder_error)?
            }.into_int_value();
            let payload = state.builder.build_signed_int_to_float(result, state.f64_type, "fast_floor_payload")
                .map_err(builder_error)?;
            state.builder.build_unconditional_branch(number_bb).map_err(builder_error)?;
            incoming.push((RuntimeValue::new(payload, tag_const(state, TAG_INT)), floor_bb));
        }
    }
    state.builder.position_at_end(number_bb);
    let payload = state.builder.build_phi(state.f64_type, "fast_number_value").map_err(builder_error)?;
    let tag = state.builder.build_phi(state.i32_type, "fast_number_tag").map_err(builder_error)?;
    for (value, block) in &incoming {
        payload.add_incoming(&[(&value.payload(), *block)]);
        tag.add_incoming(&[(&value.tag(), *block)]);
    }
    let number = RuntimeValue::new(payload.as_basic_value().into_float_value(),
        tag.as_basic_value().into_int_value());
    state.builder.build_unconditional_branch(merge_bb).map_err(builder_error)?;
    state.builder.position_at_end(rest_bb);
    Ok((number, number_bb, merge_bb))
}

/// The runtime tag a lattice tag pins down, when it pins one down: a value the
/// lattice proved `Int`, `Float` or `Bool` carries exactly that tag.
fn proven_runtime_tag(tag: ir::tags::Tag) -> Option<u64> {
    match tag {
        ir::tags::Tag::Int => Some(TAG_INT),
        ir::tags::Tag::Float => Some(TAG_FLOAT),
        ir::tags::Tag::Bool => Some(TAG_BOOL),
        _ => None,
    }
}

/// `+`, `-` or `*` on two doubles. The caller admits only those three, so
/// anything that is neither `+` nor `-` is the multiply.
fn emit_float_arithmetic<'ctx>(
    state: &CompilerState<'ctx>,
    op: ir::types::BinOp,
    l: FloatValue<'ctx>,
    r: FloatValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    match op {
        ir::types::BinOp::Add => state.builder.build_float_add(l, r, "float_add"),
        ir::types::BinOp::Sub => state.builder.build_float_sub(l, r, "float_sub"),
        _ => state.builder.build_float_mul(l, r, "float_mul"),
    }
    .map_err(builder_error)
}
