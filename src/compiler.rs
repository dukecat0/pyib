use crate::python_bridge::PyInstruction;
use inkwell::basic_block::BasicBlock;
use inkwell::builder::{Builder, BuilderError};
use inkwell::context::Context;
use inkwell::module::Module;
use inkwell::types::{ArrayType, FloatType, IntType};
use inkwell::values::{FloatValue, FunctionValue, IntValue, PointerValue};
use inkwell::{AddressSpace, FloatPredicate};
use serde_json::Value as JsonValue;
use std::collections::{BTreeMap, BTreeSet, HashMap, HashSet};
use std::path::Path;

const STACK_DEPTH: u32 = 1024;
const TAG_NUMBER: u64 = 0;
const TAG_BOOL: u64 = 1;
const TAG_RANGE: u64 = 2;
const TAG_STRING: u64 = 4;
const TAG_LIST: u64 = 5;
const MAX_LISTS: u32 = 16;
const LIST_CAPACITY: u32 = 32;

#[derive(Clone, Debug)]
pub struct CodeUnit {
    pub name: String,
    pub arg_count: usize,
    pub varnames: Vec<String>,
    pub instructions: Vec<PyInstruction>,
}

struct CompilerState<'ctx> {
    context: &'ctx Context,
    module: Module<'ctx>,
    builder: Builder<'ctx>,
    f64_type: FloatType<'ctx>,
    i32_type: IntType<'ctx>,
    stack_type: ArrayType<'ctx>,
    tag_stack_type: ArrayType<'ctx>,
    list_values_type: ArrayType<'ctx>,
    list_tags_type: ArrayType<'ctx>,
    list_lengths_type: ArrayType<'ctx>,
    floor_fn: FunctionValue<'ctx>,
    printf_fn: FunctionValue<'ctx>,
    exit_fn: FunctionValue<'ctx>,
    functions: HashMap<String, FunctionValue<'ctx>>,
    function_names: HashSet<String>,
    function_return_tags: HashMap<String, u64>,
    string_ids: HashMap<String, usize>,
    string_values: Vec<String>,
}

struct UnitState<'ctx> {
    stack_ptr: PointerValue<'ctx>,
    tag_stack_ptr: PointerValue<'ctx>,
    sp_ptr: PointerValue<'ctx>,
    locals: HashMap<String, PointerValue<'ctx>>,
    local_tags: HashMap<String, PointerValue<'ctx>>,
    list_values_ptr: PointerValue<'ctx>,
    list_tags_ptr: PointerValue<'ctx>,
    list_lengths_ptr: PointerValue<'ctx>,
    next_list_id_ptr: PointerValue<'ctx>,
    known_string_locals: HashMap<String, usize>,
    known_tag_locals: HashMap<String, u64>,
    call_targets: Vec<CallTarget>,
    blocks: Vec<BasicBlock<'ctx>>,
    offset_to_block: HashMap<usize, BasicBlock<'ctx>>,
    get_iter_to_for_iter: HashMap<usize, usize>,
    iterators: HashMap<usize, IteratorSlots<'ctx>>,
    known_string_stack: Vec<Option<usize>>,
    known_tag_stack: Vec<Option<u64>>,
}

#[derive(Copy, Clone)]
struct RuntimeValue<'ctx> {
    value: FloatValue<'ctx>,
    tag: IntValue<'ctx>,
}

#[derive(Copy, Clone)]
struct StackValueInfo<'ctx> {
    runtime: RuntimeValue<'ctx>,
    known_string_id: Option<usize>,
    known_tag: Option<u64>,
}

#[derive(Copy, Clone)]
struct IteratorSlots<'ctx> {
    current_ptr: PointerValue<'ctx>,
    end_ptr: PointerValue<'ctx>,
}

#[derive(Clone, Debug)]
enum CallTarget {
    Print,
    Range,
    Exit,
    Format,
    List,
    Reversed,
    ListMethod(String),
    UserFunction(String),
}

pub fn compile_units_to_llvm_ir(units: &[CodeUnit], _script_path: &Path) -> Result<String, String> {
    let context = Context::create();
    let module = context.create_module("pyib");
    let builder = context.create_builder();
    let f64_type = context.f64_type();
    let i32_type = context.i32_type();
    let i8_ptr = context.ptr_type(AddressSpace::default());
    let stack_type = f64_type.array_type(STACK_DEPTH);
    let tag_stack_type = i32_type.array_type(STACK_DEPTH);
    let list_values_type = f64_type.array_type(LIST_CAPACITY).array_type(MAX_LISTS);
    let list_tags_type = i32_type.array_type(LIST_CAPACITY).array_type(MAX_LISTS);
    let list_lengths_type = i32_type.array_type(MAX_LISTS);

    let floor_fn = module.add_function(
        "llvm.floor.f64",
        f64_type.fn_type(&[f64_type.into()], false),
        None,
    );
    let printf_fn = module.add_function("printf", i32_type.fn_type(&[i8_ptr.into()], true), None);
    let exit_fn = module.add_function(
        "exit",
        context.void_type().fn_type(&[i32_type.into()], false),
        None,
    );
    let (string_ids, string_values) = collect_string_constants(units);

    let function_names: HashSet<String> = units
        .iter()
        .filter(|unit| unit.name != "<module>")
        .map(|unit| unit.name.clone())
        .collect();

    let mut functions = HashMap::new();
    for unit in units {
        let function_name = if unit.name == "<module>" {
            "py_main".to_owned()
        } else {
            format!("py_fn_{}", sanitize_ident(&unit.name))
        };
        let params = vec![f64_type.into(); unit.arg_count];
        let function = module.add_function(&function_name, f64_type.fn_type(&params, false), None);
        functions.insert(unit.name.clone(), function);
    }

    if !functions.contains_key("<module>") {
        let function = module.add_function("py_main", f64_type.fn_type(&[], false), None);
        functions.insert("<module>".to_owned(), function);
    }

    let mut state = CompilerState {
        context: &context,
        module,
        builder,
        f64_type,
        i32_type,
        stack_type,
        tag_stack_type,
        list_values_type,
        list_tags_type,
        list_lengths_type,
        floor_fn,
        printf_fn,
        exit_fn,
        functions,
        function_names,
        function_return_tags: infer_function_return_tags(units),
        string_ids,
        string_values,
    };

    for unit in units {
        emit_code_unit(&mut state, unit)?;
    }

    let main_fn = state
        .module
        .add_function("main", state.i32_type.fn_type(&[], false), None);
    let entry = state.context.append_basic_block(main_fn, "entry");
    state.builder.position_at_end(entry);
    let py_main = *state
        .functions
        .get("<module>")
        .ok_or_else(|| "missing <module> function".to_owned())?;
    state
        .builder
        .build_call(py_main, &[], "py_main_ret")
        .map_err(builder_error)?;
    state
        .builder
        .build_return(Some(&state.i32_type.const_zero()))
        .map_err(builder_error)?;

    state
        .module
        .verify()
        .map_err(|msg| format!("LLVM verification failed: {msg}"))?;
    Ok(state.module.print_to_string().to_string())
}

fn emit_code_unit<'ctx>(state: &mut CompilerState<'ctx>, unit: &CodeUnit) -> Result<(), String> {
    validate_supported_unit(unit)?;

    let function = *state
        .functions
        .get(&unit.name)
        .ok_or_else(|| format!("missing function for code unit {}", unit.name))?;

    let entry = state.context.append_basic_block(function, "entry");
    state.builder.position_at_end(entry);

    let stack_ptr = state
        .builder
        .build_alloca(state.stack_type, "stack")
        .map_err(builder_error)?;
    let tag_stack_ptr = state
        .builder
        .build_alloca(state.tag_stack_type, "stack_tags")
        .map_err(builder_error)?;
    let sp_ptr = state
        .builder
        .build_alloca(state.i32_type, "sp")
        .map_err(builder_error)?;
    let list_values_ptr = state
        .builder
        .build_alloca(state.list_values_type, "list_values")
        .map_err(builder_error)?;
    let list_tags_ptr = state
        .builder
        .build_alloca(state.list_tags_type, "list_tags")
        .map_err(builder_error)?;
    let list_lengths_ptr = state
        .builder
        .build_alloca(state.list_lengths_type, "list_lengths")
        .map_err(builder_error)?;
    let next_list_id_ptr = state
        .builder
        .build_alloca(state.i32_type, "next_list_id")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(sp_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(next_list_id_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;

    let mut locals = HashMap::new();
    let mut local_tags = HashMap::new();
    for name in collect_variable_names(unit) {
        let ptr = state
            .builder
            .build_alloca(state.f64_type, &format!("{}_ptr", sanitize_ident(&name)))
            .map_err(builder_error)?;
        let tag_ptr = state
            .builder
            .build_alloca(
                state.i32_type,
                &format!("{}_tag_ptr", sanitize_ident(&name)),
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_store(ptr, state.f64_type.const_float(0.0))
            .map_err(builder_error)?;
        state
            .builder
            .build_store(tag_ptr, tag_const(state, TAG_NUMBER))
            .map_err(builder_error)?;
        locals.insert(name.clone(), ptr);
        local_tags.insert(name, tag_ptr);
    }

    let fast_names = collect_fast_index_names(unit);
    for (index, arg) in function.get_param_iter().enumerate() {
        if let Some(name) = fast_names.get(&index) {
            if let Some(ptr) = locals.get(name) {
                state
                    .builder
                    .build_store(*ptr, arg.into_float_value())
                    .map_err(builder_error)?;
                if let Some(tag_ptr) = local_tags.get(name) {
                    state
                        .builder
                        .build_store(*tag_ptr, tag_const(state, TAG_NUMBER))
                        .map_err(builder_error)?;
                }
            }
        }
    }

    if unit.instructions.is_empty() {
        state
            .builder
            .build_return(Some(&state.f64_type.const_float(0.0)))
            .map_err(builder_error)?;
        return Ok(());
    }

    let leaders = build_cfg_leaders(&unit.instructions);
    let blocks = split_blocks(&unit.instructions, &leaders);
    let mut llvm_blocks = Vec::with_capacity(blocks.len());
    let mut offset_to_block = HashMap::new();
    for block in &blocks {
        let offset = block
            .first()
            .map(|instruction| instruction.offset)
            .unwrap_or(0);
        let bb = state
            .context
            .append_basic_block(function, &format!("b{offset}"));
        llvm_blocks.push(bb);
        offset_to_block.entry(offset).or_insert(bb);
    }

    let first_offset = unit
        .instructions
        .first()
        .map(|instruction| instruction.offset)
        .ok_or_else(|| format!("code unit {} has no instructions", unit.name))?;
    let first_bb = *offset_to_block
        .get(&first_offset)
        .ok_or_else(|| format!("missing first basic block for offset {first_offset}"))?;
    state
        .builder
        .build_unconditional_branch(first_bb)
        .map_err(builder_error)?;

    let mut unit_state = UnitState {
        stack_ptr,
        tag_stack_ptr,
        sp_ptr,
        locals,
        local_tags,
        list_values_ptr,
        list_tags_ptr,
        list_lengths_ptr,
        next_list_id_ptr,
        known_string_locals: HashMap::new(),
        known_tag_locals: HashMap::new(),
        call_targets: Vec::new(),
        blocks: llvm_blocks,
        offset_to_block,
        get_iter_to_for_iter: collect_get_iter_successors(&unit.instructions),
        iterators: HashMap::new(),
        known_string_stack: Vec::new(),
        known_tag_stack: Vec::new(),
    };

    for (block_index, block) in blocks.iter().enumerate() {
        let bb = unit_state.blocks[block_index];
        let next_bb = unit_state.blocks.get(block_index + 1).copied();
        state.builder.position_at_end(bb);

        for instruction in block {
            if block_has_terminator(state) {
                break;
            }
            emit_instruction(state, &mut unit_state, instruction, next_bb)?;
        }

        if !block_has_terminator(state) {
            if let Some(next_bb) = next_bb {
                state
                    .builder
                    .build_unconditional_branch(next_bb)
                    .map_err(builder_error)?;
            } else {
                state
                    .builder
                    .build_return(Some(&state.f64_type.const_float(0.0)))
                    .map_err(builder_error)?;
            }
        }
    }

    Ok(())
}

fn emit_instruction<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    next_bb: Option<BasicBlock<'ctx>>,
) -> Result<(), String> {
    match instruction.opname.as_str() {
        "CACHE" | "EXTENDED_ARG" | "NOP" | "RESUME" | "PUSH_NULL" | "PRECALL" => Ok(()),
        "LOAD_CONST" => {
            if instruction.argval.as_array().is_some() {
                return emit_const_array_list(state, unit, instruction);
            }
            let value = const_runtime_value(state, instruction)?;
            push_value(state, unit, value)
        }
        "LOAD_SMALL_INT" => {
            let value = instruction
                .arg
                .ok_or_else(|| error_at(instruction, "LOAD_SMALL_INT is missing arg"))?;
            push_number(state, unit, state.f64_type.const_float(value as f64))
        }
        "LOAD_NAME" | "LOAD_FAST" | "LOAD_GLOBAL" => emit_load(state, unit, instruction),
        "STORE_NAME" | "STORE_FAST" => {
            let name = extract_name(instruction)
                .ok_or_else(|| error_at(instruction, "unable to resolve store target"))?;
            let value_info = pop_value_info(state, unit)?;
            let value = value_info.runtime;
            let ptr = unit
                .locals
                .get(&name)
                .ok_or_else(|| error_at(instruction, format!("local '{name}' is not allocated")))?;
            let tag_ptr = unit.local_tags.get(&name).ok_or_else(|| {
                error_at(instruction, format!("local tag '{name}' is not allocated"))
            })?;
            state
                .builder
                .build_store(*ptr, value.value)
                .map_err(builder_error)?;
            state
                .builder
                .build_store(*tag_ptr, value.tag)
                .map_err(builder_error)?;
            if let Some(id) = value_info
                .known_string_id
                .or_else(|| const_string_id(state, value.value))
            {
                if is_const_string_tag(state, value.tag) || state.string_values.get(id).is_some() {
                    unit.known_string_locals.insert(name.clone(), id);
                } else {
                    unit.known_string_locals.remove(&name);
                }
            } else {
                unit.known_string_locals.remove(&name);
            }
            if let Some(tag) = value_info
                .known_tag
                .or_else(|| value.tag.get_zero_extended_constant())
            {
                unit.known_tag_locals.insert(name, tag);
            } else {
                unit.known_tag_locals.remove(&name);
            }
            Ok(())
        }
        "UNARY_NEGATIVE" => {
            let value = pop_value(state, unit)?;
            let out = state
                .builder
                .build_float_neg(value.value, "fneg")
                .map_err(builder_error)?;
            push_number(state, unit, out)
        }
        "BINARY_OP" => emit_binary_op(state, unit, instruction.argrepr.as_str()),
        "BINARY_ADD" => emit_binary_op(state, unit, "+"),
        "BINARY_SUBTRACT" => emit_binary_op(state, unit, "-"),
        "BINARY_MULTIPLY" => emit_binary_op(state, unit, "*"),
        "BINARY_FLOOR_DIVIDE" => emit_binary_op(state, unit, "//"),
        "BINARY_MODULO" => emit_binary_op(state, unit, "%"),
        "COMPARE_OP" => emit_compare_op(state, unit, instruction.argrepr.as_str()),
        "FORMAT_VALUE" => Ok(()),
        "BUILD_STRING" => emit_build_string(state, unit, instruction),
        "BUILD_LIST" => emit_build_list(state, unit, instruction),
        "LIST_EXTEND" => emit_list_extend(state, unit, instruction),
        "BINARY_SUBSCR" => emit_binary_subscr(state, unit, instruction),
        "STORE_SUBSCR" => emit_store_subscr(state, unit, instruction),
        "LOAD_ATTR" => emit_load_attr(state, unit, instruction),
        "GET_ITER" => emit_get_iter(state, unit, instruction),
        "FOR_ITER" => emit_for_iter(state, unit, instruction, next_bb),
        "END_FOR" => Ok(()),
        "CALL" | "CALL_FUNCTION" => emit_call(state, unit, instruction),
        "POP_TOP" => {
            let _ = pop_value(state, unit)?;
            Ok(())
        }
        "POP_JUMP_IF_FALSE"
        | "POP_JUMP_FORWARD_IF_FALSE"
        | "POP_JUMP_BACKWARD_IF_FALSE"
        | "POP_JUMP_IF_TRUE"
        | "POP_JUMP_FORWARD_IF_TRUE"
        | "POP_JUMP_BACKWARD_IF_TRUE" => emit_conditional_jump(state, unit, instruction, next_bb),
        "JUMP_FORWARD" | "JUMP_BACKWARD" | "JUMP_ABSOLUTE" => {
            let target = jump_target(instruction)?;
            let target_bb = *unit
                .offset_to_block
                .get(&target)
                .ok_or_else(|| error_at(instruction, format!("jump target {target} not found")))?;
            state
                .builder
                .build_unconditional_branch(target_bb)
                .map_err(builder_error)?;
            Ok(())
        }
        "MAKE_FUNCTION" => {
            let _ = pop_value(state, unit)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "RETURN_VALUE" => {
            let ret = pop_value(state, unit)?;
            state
                .builder
                .build_return(Some(&ret.value))
                .map_err(builder_error)?;
            Ok(())
        }
        "RETURN_CONST" => {
            let ret = const_runtime_value(state, instruction).unwrap_or_else(|_| RuntimeValue {
                value: state.f64_type.const_float(0.0),
                tag: tag_const(state, TAG_NUMBER),
            });
            state
                .builder
                .build_return(Some(&ret.value))
                .map_err(builder_error)?;
            Ok(())
        }
        _ => Err(error_at(
            instruction,
            "opcode is not supported by native lowering",
        )),
    }
}

fn emit_load<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let name = extract_name(instruction)
        .ok_or_else(|| error_at(instruction, "unable to resolve symbol name"))?;

    if instruction.opname != "LOAD_FAST" && name == "print" {
        unit.call_targets.push(CallTarget::Print);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "range" {
        unit.call_targets.push(CallTarget::Range);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "list" {
        unit.call_targets.push(CallTarget::List);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && name == "reversed" {
        unit.call_targets.push(CallTarget::Reversed);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && matches!(name.as_str(), "exit" | "quit") {
        unit.call_targets.push(CallTarget::Exit);
        return Ok(());
    }

    if instruction.opname != "LOAD_FAST" && state.function_names.contains(&name) {
        unit.call_targets.push(CallTarget::UserFunction(name));
        return Ok(());
    }

    if let Some(id) = unit.known_string_locals.get(&name).copied() {
        return push_string_id(state, unit, id);
    }

    let ptr = unit
        .locals
        .get(&name)
        .ok_or_else(|| error_at(instruction, format!("symbol '{name}' is undefined")))?;
    let value = state
        .builder
        .build_load(state.f64_type, *ptr, "load_var")
        .map_err(builder_error)?
        .into_float_value();
    let tag_ptr = unit
        .local_tags
        .get(&name)
        .ok_or_else(|| error_at(instruction, format!("symbol tag '{name}' is undefined")))?;
    let tag = state
        .builder
        .build_load(state.i32_type, *tag_ptr, "load_tag")
        .map_err(builder_error)?
        .into_int_value();
    let known_tag = unit
        .known_tag_locals
        .get(&name)
        .copied()
        .or_else(|| tag.get_zero_extended_constant());
    push_value_info(
        state,
        unit,
        StackValueInfo {
            runtime: RuntimeValue { value, tag },
            known_string_id: None,
            known_tag,
        },
    )
}

fn emit_call<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let argc = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "CALL missing argument count"))?;

    let mut args = Vec::with_capacity(argc);
    for _ in 0..argc {
        args.push(pop_value_info(state, unit)?);
    }
    args.reverse();

    match unit.call_targets.pop() {
        Some(CallTarget::Print) => {
            for arg in args {
                emit_print_value(state, unit, arg.runtime)?;
            }
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        Some(CallTarget::Range) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("range currently supports exactly one argument, got {argc}"),
                ));
            }
            push_value(
                state,
                unit,
                RuntimeValue {
                    value: args[0].runtime.value,
                    tag: tag_const(state, TAG_RANGE),
                },
            )
        }
        Some(CallTarget::List) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("list currently supports exactly one argument, got {argc}"),
                ));
            }
            emit_list_copy(state, unit, args[0].runtime, false)
        }
        Some(CallTarget::Reversed) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("reversed currently supports exactly one argument, got {argc}"),
                ));
            }
            emit_list_copy(state, unit, args[0].runtime, true)
        }
        Some(CallTarget::ListMethod(name)) => emit_list_method(state, unit, instruction, &name, args),
        Some(CallTarget::Exit) => {
            let code = if args.is_empty() {
                state.i32_type.const_zero()
            } else if args.len() == 1 {
                state
                    .builder
                    .build_float_to_signed_int(args[0].runtime.value, state.i32_type, "exit_code")
                    .map_err(builder_error)?
            } else {
                return Err(error_at(
                    instruction,
                    format!("exit currently supports at most one argument, got {argc}"),
                ));
            };
            state
                .builder
                .build_call(state.exit_fn, &[code.into()], "exit_call")
                .map_err(builder_error)?;
            state.builder.build_unreachable().map_err(builder_error)?;
            Ok(())
        }
        Some(CallTarget::Format) => {
            if args.len() != 1 {
                return Err(error_at(
                    instruction,
                    format!("format currently supports exactly one argument, got {argc}"),
                ));
            }
            let template = pop_value_info(state, unit)?;
            let result = emit_string_format(state, instruction, template, args[0])?;
            push_value(state, unit, result)
        }
        Some(CallTarget::UserFunction(name)) => {
            let callee = *state
                .functions
                .get(&name)
                .ok_or_else(|| error_at(instruction, format!("function '{name}' is undefined")))?;
            if callee.count_params() as usize != argc {
                return Err(error_at(
                    instruction,
                    format!(
                        "function '{name}' expects {} arguments, got {argc}",
                        callee.count_params()
                    ),
                ));
            }
            let args = args
                .iter()
                .map(|arg| arg.runtime.value.into())
                .collect::<Vec<_>>();
            let ret = state
                .builder
                .build_call(callee, &args, "call")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| error_at(instruction, "function returned void"))?
                .into_float_value();
            let tag = *state.function_return_tags.get(&name).unwrap_or(&TAG_NUMBER);
            push_value(
                state,
                unit,
                RuntimeValue {
                    value: ret,
                    tag: tag_const(state, tag),
                },
            )
        }
        None => Err(error_at(instruction, "CALL has no callable target")),
    }
}

fn emit_build_list<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let count = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "BUILD_LIST missing element count"))?;
    let mut items = Vec::with_capacity(count);
    for _ in 0..count {
        items.push(pop_value(state, unit)?);
    }
    items.reverse();

    let id = allocate_list(state, unit)?;
    let list = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(id, state.f64_type, "list_id_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_LIST),
    };
    for item in items {
        emit_list_append_value(state, unit, list, item)?;
    }
    push_value(state, unit, list)
}

fn emit_const_array_list<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let items = const_array_values(state, instruction)?;
    let id = allocate_list(state, unit)?;
    let list = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(id, state.f64_type, "const_list_id_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_LIST),
    };
    for item in items {
        emit_list_append_value(state, unit, list, item)?;
    }
    push_value(state, unit, list)
}

fn emit_list_extend<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let count = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "LIST_EXTEND missing argument count"))?;
    if count != 1 {
        return Err(error_at(
            instruction,
            format!("LIST_EXTEND currently supports exactly one source, got {count}"),
        ));
    }
    let source = pop_value_info(state, unit)?;
    let target = pop_value(state, unit)?;
    if known_or_const_tag(source, TAG_LIST) {
        let length = emit_list_length(state, unit, source.runtime)?;
        let index_ptr = state
            .builder
            .build_alloca(state.i32_type, "list_extend_i")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(index_ptr, state.i32_type.const_zero())
            .map_err(builder_error)?;
        emit_counted_loop(state, "list_extend", index_ptr, length, |state| {
            let index = state
                .builder
                .build_load(state.i32_type, index_ptr, "list_extend_index")
                .map_err(builder_error)?
                .into_int_value();
            let item = emit_list_load_index(state, unit, source.runtime, index)?;
            emit_list_append_value(state, unit, target, item)
        })?;
    } else {
        return Err(error_at(
            instruction,
            "LIST_EXTEND source is not a supported list value",
        ));
    }
    push_value(state, unit, target)
}

fn emit_binary_subscr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let index = pop_value(state, unit)?;
    let list = pop_value(state, unit)?;
    let index = float_to_i32(state, index.value, "subscr_index")?;
    let value = emit_list_load_index(state, unit, list, index)
        .map_err(|msg| error_at(instruction, msg))?;
    push_value(state, unit, value)
}

fn emit_store_subscr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let index = pop_value(state, unit)?;
    let list = pop_value(state, unit)?;
    let value = pop_value(state, unit)?;
    let index = float_to_i32(state, index.value, "store_subscr_index")?;
    emit_list_store_index(state, unit, list, index, value)
        .map_err(|msg| error_at(instruction, msg))
}

fn emit_list_method<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    name: &str,
    args: Vec<StackValueInfo<'ctx>>,
) -> Result<(), String> {
    let receiver = pop_value(state, unit)?;
    match name {
        "append" => {
            if args.len() != 1 {
                return Err(error_at(instruction, "append expects one argument"));
            }
            emit_list_append_value(state, unit, receiver, args[0].runtime)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "pop" => {
            if !args.is_empty() {
                return Err(error_at(instruction, "pop currently supports no arguments"));
            }
            let value = emit_list_pop_value(state, unit, receiver)?;
            push_value(state, unit, value)
        }
        "count" => {
            if args.len() != 1 {
                return Err(error_at(instruction, "count expects one argument"));
            }
            let value = emit_list_count_value(state, unit, receiver, args[0].runtime)?;
            push_number(state, unit, value)
        }
        "index" => {
            if args.len() != 1 {
                return Err(error_at(instruction, "index expects one argument"));
            }
            let value = emit_list_index_value(state, unit, receiver, args[0].runtime)?;
            push_number(state, unit, value)
        }
        "sort" => {
            if !args.is_empty() {
                return Err(error_at(instruction, "sort currently supports no arguments"));
            }
            emit_list_sort(state, unit, receiver)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        "reverse" => {
            if !args.is_empty() {
                return Err(error_at(instruction, "reverse currently supports no arguments"));
            }
            emit_list_reverse_in_place(state, unit, receiver)?;
            push_number(state, unit, state.f64_type.const_float(0.0))
        }
        _ => Err(error_at(
            instruction,
            format!("list method '{name}' is not supported"),
        )),
    }
}

fn emit_load_attr<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let name = extract_name(instruction)
        .ok_or_else(|| error_at(instruction, "unable to resolve attribute name"))?;
    if matches!(
        name.as_str(),
        "append" | "pop" | "count" | "index" | "sort" | "reverse"
    ) {
        let receiver = pop_value(state, unit)?;
        unit.call_targets
            .push(CallTarget::ListMethod(name.to_owned()));
        return push_value(state, unit, receiver);
    }
    if name == "format" {
        unit.call_targets.push(CallTarget::Format);
        Ok(())
    } else {
        Err(error_at(
            instruction,
            format!("attribute '{name}' is not supported by native lowering"),
        ))
    }
}

fn emit_build_string<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let count = instruction
        .arg
        .and_then(|value| usize::try_from(value).ok())
        .ok_or_else(|| error_at(instruction, "BUILD_STRING missing part count"))?;
    if count == 0 {
        let id = string_id(state, "")?;
        return push_string_id(state, unit, id);
    }

    let mut parts = Vec::with_capacity(count);
    for _ in 0..count {
        parts.push(pop_value_info(state, unit)?);
    }
    parts.reverse();

    let mut result = parts[0];
    for part in parts.into_iter().skip(1) {
        let runtime = emit_string_concat(state, result, part)?;
        result = StackValueInfo {
            known_string_id: const_string_id(state, runtime.value),
            runtime,
            known_tag: runtime.tag.get_zero_extended_constant(),
        };
    }
    push_value(state, unit, result.runtime)
}

fn emit_get_iter<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
) -> Result<(), String> {
    let iterable = pop_value_info(state, unit)?;
    let for_iter_offset = *unit
        .get_iter_to_for_iter
        .get(&instruction.offset)
        .ok_or_else(|| error_at(instruction, "GET_ITER is not followed by FOR_ITER"))?;

    let current_ptr = state
        .builder
        .build_alloca(state.f64_type, &format!("iter{for_iter_offset}_current"))
        .map_err(builder_error)?;
    let end_ptr = state
        .builder
        .build_alloca(state.f64_type, &format!("iter{for_iter_offset}_end"))
        .map_err(builder_error)?;
    state
        .builder
        .build_store(current_ptr, state.f64_type.const_float(0.0))
        .map_err(builder_error)?;
    let list_len = emit_list_length(state, unit, iterable.runtime)?;
    let list_len_f64 = state
        .builder
        .build_unsigned_int_to_float(list_len, state.f64_type, "list_iter_len_f64")
        .map_err(builder_error)?;
    let is_list = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            iterable.runtime.tag,
            tag_const(state, TAG_LIST),
            "iterable_is_list",
        )
        .map_err(builder_error)?;
    let end_value = state
        .builder
        .build_select(is_list, list_len_f64, iterable.runtime.value, "iter_end_value")
        .map_err(builder_error)?
        .into_float_value();
    state
        .builder
        .build_store(end_ptr, end_value)
        .map_err(builder_error)?;

    unit.iterators.insert(
        for_iter_offset,
        IteratorSlots {
            current_ptr,
            end_ptr,
        },
    );

    push_value(state, unit, iterable.runtime)
}

fn emit_for_iter<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    next_bb: Option<BasicBlock<'ctx>>,
) -> Result<(), String> {
    let iter_marker_info = pop_value_info(state, unit)?;
    let iter_marker = iter_marker_info.runtime;
    let slots = *unit
        .iterators
        .get(&instruction.offset)
        .ok_or_else(|| error_at(instruction, "FOR_ITER missing iterator state"))?;
    let body_bb = next_bb.ok_or_else(|| error_at(instruction, "FOR_ITER has no body block"))?;
    let end_offset = jump_target(instruction)?;
    let end_bb = *unit.offset_to_block.get(&end_offset).ok_or_else(|| {
        error_at(
            instruction,
            format!("FOR_ITER target offset {end_offset} not found"),
        )
    })?;

    let current = state
        .builder
        .build_load(state.f64_type, slots.current_ptr, "iter_current")
        .map_err(builder_error)?
        .into_float_value();
    let end = state
        .builder
        .build_load(state.f64_type, slots.end_ptr, "iter_end")
        .map_err(builder_error)?
        .into_float_value();
    let in_range = state
        .builder
        .build_float_compare(FloatPredicate::OLT, current, end, "iter_has_next")
        .map_err(builder_error)?;

    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| error_at(instruction, "missing current block for FOR_ITER"))?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| error_at(instruction, "missing current function for FOR_ITER"))?;
    let yield_bb = state
        .context
        .append_basic_block(function, &format!("for{}_yield", instruction.offset));
    state
        .builder
        .build_conditional_branch(in_range, yield_bb, end_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(yield_bb);
    let next = state
        .builder
        .build_float_add(current, state.f64_type.const_float(1.0), "iter_next")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(slots.current_ptr, next)
        .map_err(builder_error)?;
    push_value(state, unit, iter_marker)?;
    emit_push_iter_item(state, unit, iter_marker, current)?;
    state
        .builder
        .build_unconditional_branch(body_bb)
        .map_err(builder_error)?;
    Ok(())
}

fn allocate_list<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let id = state
        .builder
        .build_load(state.i32_type, unit.next_list_id_ptr, "list_id")
        .map_err(builder_error)?
        .into_int_value();
    let next = state
        .builder
        .build_int_add(id, state.i32_type.const_int(1, false), "next_list_id")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(unit.next_list_id_ptr, next)
        .map_err(builder_error)?;
    let len_ptr = emit_list_length_ptr(state, unit, id)?;
    state
        .builder
        .build_store(len_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    Ok(id)
}

fn emit_list_copy<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    source: RuntimeValue<'ctx>,
    reverse: bool,
) -> Result<(), String> {
    let target_id = allocate_list(state, unit)?;
    let target = RuntimeValue {
        value: state
            .builder
            .build_unsigned_int_to_float(target_id, state.f64_type, "copy_list_id_f64")
            .map_err(builder_error)?,
        tag: tag_const(state, TAG_LIST),
    };
    let length = emit_list_length(state, unit, source)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_copy_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "list_copy", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "list_copy_index")
            .map_err(builder_error)?
            .into_int_value();
        let source_index = if reverse {
            let last = state
                .builder
                .build_int_sub(length, state.i32_type.const_int(1, false), "copy_last")
                .map_err(builder_error)?;
            state
                .builder
                .build_int_sub(last, index, "copy_reverse_index")
                .map_err(builder_error)?
        } else {
            index
        };
        let item = emit_list_load_index(state, unit, source, source_index)?;
        emit_list_append_value(state, unit, target, item)
    })?;
    push_value(state, unit, target)
}

fn emit_push_iter_item<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    iter_marker: RuntimeValue<'ctx>,
    current: FloatValue<'ctx>,
) -> Result<(), String> {
    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing current block while yielding iterator item".to_owned())?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| "missing function while yielding iterator item".to_owned())?;
    let list_bb = state.context.append_basic_block(function, "iter_yield_list");
    let range_bb = state.context.append_basic_block(function, "iter_yield_range");
    let after_bb = state.context.append_basic_block(function, "iter_yield_after");
    let value_ptr = state
        .builder
        .build_alloca(state.f64_type, "iter_item_value")
        .map_err(builder_error)?;
    let tag_ptr = state
        .builder
        .build_alloca(state.i32_type, "iter_item_tag")
        .map_err(builder_error)?;
    let is_list = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            iter_marker.tag,
            tag_const(state, TAG_LIST),
            "iter_marker_is_list",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_list, list_bb, range_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(list_bb);
    let index = float_to_i32(state, current, "list_iter_index")?;
    let item = emit_list_load_index(state, unit, iter_marker, index)?;
    state
        .builder
        .build_store(value_ptr, item.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, item.tag)
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(range_bb);
    state
        .builder
        .build_store(value_ptr, current)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, tag_const(state, TAG_NUMBER))
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    let value = state
        .builder
        .build_load(state.f64_type, value_ptr, "iter_item_value_load")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_ptr, "iter_item_tag_load")
        .map_err(builder_error)?
        .into_int_value();
    push_value(state, unit, RuntimeValue { value, tag })
}

fn emit_list_append_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let id = float_to_i32(state, list.value, "append_list_id")?;
    let len_ptr = emit_list_length_ptr(state, unit, id)?;
    let len = state
        .builder
        .build_load(state.i32_type, len_ptr, "list_len")
        .map_err(builder_error)?
        .into_int_value();
    emit_list_store_index(state, unit, list, len, value)?;
    let next_len = state
        .builder
        .build_int_add(len, state.i32_type.const_int(1, false), "list_len_inc")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(len_ptr, next_len)
        .map_err(builder_error)?;
    Ok(())
}

fn emit_list_pop_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = float_to_i32(state, list.value, "pop_list_id")?;
    let len_ptr = emit_list_length_ptr(state, unit, id)?;
    let len = state
        .builder
        .build_load(state.i32_type, len_ptr, "list_len")
        .map_err(builder_error)?
        .into_int_value();
    let index = state
        .builder
        .build_int_sub(len, state.i32_type.const_int(1, false), "pop_index")
        .map_err(builder_error)?;
    let value = emit_list_load_index(state, unit, list, index)?;
    state
        .builder
        .build_store(len_ptr, index)
        .map_err(builder_error)?;
    Ok(value)
}

fn emit_list_count_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    let length = emit_list_length(state, unit, list)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_count_i")
        .map_err(builder_error)?;
    let count_ptr = state
        .builder
        .build_alloca(state.f64_type, "list_count")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(count_ptr, state.f64_type.const_float(0.0))
        .map_err(builder_error)?;
    emit_counted_loop(state, "list_count", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "list_count_index")
            .map_err(builder_error)?
            .into_int_value();
        let item = emit_list_load_index(state, unit, list, index)?;
        let eq = emit_runtime_equal(state, item, needle)?;
        let current = state
            .builder
            .build_load(state.f64_type, count_ptr, "list_count_current")
            .map_err(builder_error)?
            .into_float_value();
        let addend = state
            .builder
            .build_unsigned_int_to_float(eq, state.f64_type, "list_count_addend")
            .map_err(builder_error)?;
        let next = state
            .builder
            .build_float_add(current, addend, "list_count_next")
            .map_err(builder_error)?;
        state.builder.build_store(count_ptr, next).map_err(builder_error)?;
        Ok(())
    })?;
    Ok(state
        .builder
        .build_load(state.f64_type, count_ptr, "list_count_result")
        .map_err(builder_error)?
        .into_float_value())
}

fn emit_list_index_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    needle: RuntimeValue<'ctx>,
) -> Result<FloatValue<'ctx>, String> {
    let length = emit_list_length(state, unit, list)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_index_i")
        .map_err(builder_error)?;
    let result_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_index_result")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    state
        .builder
        .build_store(result_ptr, state.i32_type.const_int(u32::MAX as u64, false))
        .map_err(builder_error)?;
    emit_counted_loop(state, "list_index", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "list_index_index")
            .map_err(builder_error)?
            .into_int_value();
        let result = state
            .builder
            .build_load(state.i32_type, result_ptr, "list_index_current")
            .map_err(builder_error)?
            .into_int_value();
        let not_found = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                result,
                state.i32_type.const_int(u32::MAX as u64, false),
                "list_index_not_found",
            )
            .map_err(builder_error)?;
        let item = emit_list_load_index(state, unit, list, index)?;
        let eq = emit_runtime_equal(state, item, needle)?;
        let should_store = state
            .builder
            .build_and(not_found, eq, "list_index_should_store")
            .map_err(builder_error)?;
        let next_result = state
            .builder
            .build_select(should_store, index, result, "list_index_next_result")
            .map_err(builder_error)?
            .into_int_value();
        state
            .builder
            .build_store(result_ptr, next_result)
            .map_err(builder_error)?;
        Ok(())
    })?;
    let result = state
        .builder
        .build_load(state.i32_type, result_ptr, "list_index_result")
        .map_err(builder_error)?
        .into_int_value();
    state
        .builder
        .build_signed_int_to_float(result, state.f64_type, "list_index_result_f64")
        .map_err(builder_error)
}

fn emit_list_sort<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let length = emit_list_length(state, unit, list)?;
    let i_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_sort_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(i_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "list_sort_outer", i_ptr, length, |state| {
        let j_ptr = state
            .builder
            .build_alloca(state.i32_type, "list_sort_j")
            .map_err(builder_error)?;
        state
            .builder
            .build_store(j_ptr, state.i32_type.const_zero())
            .map_err(builder_error)?;
        emit_counted_loop(state, "list_sort_inner", j_ptr, length, |state| {
            let j = state
                .builder
                .build_load(state.i32_type, j_ptr, "list_sort_j_value")
                .map_err(builder_error)?
                .into_int_value();
            let next = state
                .builder
                .build_int_add(j, state.i32_type.const_int(1, false), "list_sort_j_next")
                .map_err(builder_error)?;
            let in_bounds = state
                .builder
                .build_int_compare(inkwell::IntPredicate::ULT, next, length, "sort_next_in_bounds")
                .map_err(builder_error)?;
            let current_block = state
                .builder
                .get_insert_block()
                .ok_or_else(|| "missing current block while sorting list".to_owned())?;
            let function = current_block
                .get_parent()
                .ok_or_else(|| "missing function while sorting list".to_owned())?;
            let compare_bb = state.context.append_basic_block(function, "list_sort_compare");
            let after_bb = state.context.append_basic_block(function, "list_sort_after_compare");
            state
                .builder
                .build_conditional_branch(in_bounds, compare_bb, after_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(compare_bb);
            let lhs = emit_list_load_index(state, unit, list, j)?;
            let rhs = emit_list_load_index(state, unit, list, next)?;
            let swap = state
                .builder
                .build_float_compare(FloatPredicate::OGT, lhs.value, rhs.value, "list_sort_swap")
                .map_err(builder_error)?;
            let swap_bb = state.context.append_basic_block(function, "list_sort_swap");
            state
                .builder
                .build_conditional_branch(swap, swap_bb, after_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(swap_bb);
            emit_list_store_index(state, unit, list, j, rhs)?;
            emit_list_store_index(state, unit, list, next, lhs)?;
            state
                .builder
                .build_unconditional_branch(after_bb)
                .map_err(builder_error)?;
            state.builder.position_at_end(after_bb);
            Ok(())
        })
    })
}

fn emit_list_reverse_in_place<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let length = emit_list_length(state, unit, list)?;
    let half = state
        .builder
        .build_int_unsigned_div(length, state.i32_type.const_int(2, false), "list_reverse_half")
        .map_err(builder_error)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "list_reverse_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "list_reverse", index_ptr, half, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "list_reverse_index")
            .map_err(builder_error)?
            .into_int_value();
        let last = state
            .builder
            .build_int_sub(length, state.i32_type.const_int(1, false), "list_reverse_last")
            .map_err(builder_error)?;
        let opposite = state
            .builder
            .build_int_sub(last, index, "list_reverse_opposite")
            .map_err(builder_error)?;
        let lhs = emit_list_load_index(state, unit, list, index)?;
        let rhs = emit_list_load_index(state, unit, list, opposite)?;
        emit_list_store_index(state, unit, list, index, rhs)?;
        emit_list_store_index(state, unit, list, opposite, lhs)
    })
}

fn emit_list_length<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let id = float_to_i32(state, list.value, "list_len_id")?;
    let ptr = emit_list_length_ptr(state, unit, id)?;
    Ok(state
        .builder
        .build_load(state.i32_type, ptr, "list_len")
        .map_err(builder_error)?
        .into_int_value())
}

fn emit_list_load_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let id = float_to_i32(state, list.value, "list_load_id")?;
    let value_ptr = emit_list_value_ptr(state, unit, id, index)?;
    let tag_ptr = emit_list_tag_ptr(state, unit, id, index)?;
    let value = state
        .builder
        .build_load(state.f64_type, value_ptr, "list_value")
        .map_err(builder_error)?
        .into_float_value();
    let tag = state
        .builder
        .build_load(state.i32_type, tag_ptr, "list_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(RuntimeValue { value, tag })
}

fn emit_list_store_index<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    index: IntValue<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let id = float_to_i32(state, list.value, "list_store_id")?;
    let value_ptr = emit_list_value_ptr(state, unit, id, index)?;
    let tag_ptr = emit_list_tag_ptr(state, unit, id, index)?;
    state
        .builder
        .build_store(value_ptr, value.value)
        .map_err(builder_error)?;
    state
        .builder
        .build_store(tag_ptr, value.tag)
        .map_err(builder_error)?;
    Ok(())
}

fn emit_list_length_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    let zero = state.i32_type.const_zero();
    unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.list_lengths_type,
                unit.list_lengths_ptr,
                &[zero, id],
                "list_length_ptr",
            )
            .map_err(builder_error)
    }
}

fn emit_list_value_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    let zero = state.i32_type.const_zero();
    unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.list_values_type,
                unit.list_values_ptr,
                &[zero, id, index],
                "list_value_ptr",
            )
            .map_err(builder_error)
    }
}

fn emit_list_tag_ptr<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    id: IntValue<'ctx>,
    index: IntValue<'ctx>,
) -> Result<PointerValue<'ctx>, String> {
    let zero = state.i32_type.const_zero();
    unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.list_tags_type,
                unit.list_tags_ptr,
                &[zero, id, index],
                "list_tag_ptr",
            )
            .map_err(builder_error)
    }
}

fn emit_print_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing current basic block while printing".to_owned())?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| "missing current function while printing".to_owned())?;
    let bool_bb = state.context.append_basic_block(function, "print_bool");
    let string_bb = state.context.append_basic_block(function, "print_string");
    let list_bb = state.context.append_basic_block(function, "print_list");
    let number_bb = state.context.append_basic_block(function, "print_number");
    let after_bb = state.context.append_basic_block(function, "print_after");

    let is_bool = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag,
            tag_const(state, TAG_BOOL),
            "is_bool",
        )
        .map_err(builder_error)?;
    let dispatch_non_bool = state
        .context
        .append_basic_block(function, "print_dispatch_non_bool");
    state
        .builder
        .build_conditional_branch(is_bool, bool_bb, dispatch_non_bool)
        .map_err(builder_error)?;

    state.builder.position_at_end(dispatch_non_bool);
    let is_list = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag,
            tag_const(state, TAG_LIST),
            "is_list",
        )
        .map_err(builder_error)?;
    let dispatch_non_list = state
        .context
        .append_basic_block(function, "print_dispatch_non_list");
    state
        .builder
        .build_conditional_branch(is_list, list_bb, dispatch_non_list)
        .map_err(builder_error)?;

    state.builder.position_at_end(dispatch_non_list);
    let is_string = state
        .builder
        .build_int_compare(
            inkwell::IntPredicate::EQ,
            value.tag,
            tag_const(state, TAG_STRING),
            "is_string",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(is_string, string_bb, number_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(bool_bb);
    let is_true = state
        .builder
        .build_float_compare(
            FloatPredicate::ONE,
            value.value,
            state.f64_type.const_float(0.0),
            "bool_true",
        )
        .map_err(builder_error)?;
    let true_bb = state.context.append_basic_block(function, "print_true");
    let false_bb = state.context.append_basic_block(function, "print_false");
    state
        .builder
        .build_conditional_branch(is_true, true_bb, false_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(true_bb);
    let true_text = state
        .builder
        .build_global_string_ptr("True\n", "true_text")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[true_text.as_pointer_value().into()],
            "print_true_call",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(false_bb);
    let false_text = state
        .builder
        .build_global_string_ptr("False\n", "false_text")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[false_text.as_pointer_value().into()],
            "print_false_call",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(string_bb);
    emit_print_string_value(state, value.value, after_bb)?;

    state.builder.position_at_end(list_bb);
    emit_print_list_value(state, unit, value, after_bb)?;

    state.builder.position_at_end(number_bb);
    let fmt = state
        .builder
        .build_global_string_ptr("%.15g\n", "fmt_print")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[fmt.as_pointer_value().into(), value.value.into()],
            "print_number_call",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(after_bb);
    let _ = unit;
    Ok(())
}

fn emit_print_list_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &UnitState<'ctx>,
    list: RuntimeValue<'ctx>,
    after_bb: BasicBlock<'ctx>,
) -> Result<(), String> {
    let open = state
        .builder
        .build_global_string_ptr("[", "list_open")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(state.printf_fn, &[open.as_pointer_value().into()], "print_list_open")
        .map_err(builder_error)?;
    let length = emit_list_length(state, unit, list)?;
    let index_ptr = state
        .builder
        .build_alloca(state.i32_type, "print_list_i")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(index_ptr, state.i32_type.const_zero())
        .map_err(builder_error)?;
    emit_counted_loop(state, "print_list", index_ptr, length, |state| {
        let index = state
            .builder
            .build_load(state.i32_type, index_ptr, "print_list_index")
            .map_err(builder_error)?
            .into_int_value();
        let is_first = state
            .builder
            .build_int_compare(
                inkwell::IntPredicate::EQ,
                index,
                state.i32_type.const_zero(),
                "print_list_is_first",
            )
            .map_err(builder_error)?;
        let current_block = state
            .builder
            .get_insert_block()
            .ok_or_else(|| "missing current block while printing list".to_owned())?;
        let function = current_block
            .get_parent()
            .ok_or_else(|| "missing function while printing list".to_owned())?;
        let comma_bb = state.context.append_basic_block(function, "print_list_comma");
        let value_bb = state.context.append_basic_block(function, "print_list_value");
        state
            .builder
            .build_conditional_branch(is_first, value_bb, comma_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(comma_bb);
        let comma = state
            .builder
            .build_global_string_ptr(", ", "list_comma")
            .map_err(builder_error)?;
        state
            .builder
            .build_call(
                state.printf_fn,
                &[comma.as_pointer_value().into()],
                "print_list_comma_call",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(value_bb)
            .map_err(builder_error)?;

        state.builder.position_at_end(value_bb);
        let item = emit_list_load_index(state, unit, list, index)?;
        emit_print_inline_value(state, unit, item)
    })?;
    let close = state
        .builder
        .build_global_string_ptr("]\n", "list_close")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[close.as_pointer_value().into()],
            "print_list_close",
        )
        .map_err(builder_error)?;
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;
    Ok(())
}

fn emit_print_inline_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    _unit: &UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let fmt = state
        .builder
        .build_global_string_ptr("%.15g", "fmt_print_inline")
        .map_err(builder_error)?;
    state
        .builder
        .build_call(
            state.printf_fn,
            &[fmt.as_pointer_value().into(), value.value.into()],
            "print_inline_number_call",
        )
        .map_err(builder_error)?;
    Ok(())
}

fn emit_print_string_value<'ctx>(
    state: &mut CompilerState<'ctx>,
    value: FloatValue<'ctx>,
    after_bb: BasicBlock<'ctx>,
) -> Result<(), String> {
    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| "missing current block while printing string".to_owned())?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| "missing current function while printing string".to_owned())?;
    let id = state
        .builder
        .build_float_to_unsigned_int(value, state.i32_type, "string_id")
        .map_err(builder_error)?;

    let default_bb = state
        .context
        .append_basic_block(function, "print_string_default");
    let cases = state
        .string_values
        .iter()
        .enumerate()
        .map(|(idx, _)| {
            (
                state.i32_type.const_int(idx as u64, false),
                state
                    .context
                    .append_basic_block(function, &format!("print_string_{idx}")),
            )
        })
        .collect::<Vec<_>>();
    state
        .builder
        .build_switch(id, default_bb, &cases)
        .map_err(builder_error)?;

    let string_values = state.string_values.clone();
    for (idx, text) in string_values.iter().enumerate() {
        let case_bb = cases[idx].1;
        state.builder.position_at_end(case_bb);
        let text = format!("{text}\n");
        let ptr = state
            .builder
            .build_global_string_ptr(&text, &format!("str_const_{idx}"))
            .map_err(builder_error)?;
        state
            .builder
            .build_call(
                state.printf_fn,
                &[ptr.as_pointer_value().into()],
                "print_string_call",
            )
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(after_bb)
            .map_err(builder_error)?;
    }

    state.builder.position_at_end(default_bb);
    state
        .builder
        .build_unconditional_branch(after_bb)
        .map_err(builder_error)?;
    Ok(())
}

fn emit_string_concat<'ctx>(
    state: &CompilerState<'ctx>,
    lhs: StackValueInfo<'ctx>,
    rhs: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let Some(lhs_id) = lhs
        .known_string_id
        .or_else(|| const_string_id(state, lhs.runtime.value))
    else {
        return Err("left string operand must be a known string constant".to_owned());
    };
    let Some(rhs_id) = rhs
        .known_string_id
        .or_else(|| const_string_id(state, rhs.runtime.value))
    else {
        return Err("right string operand must be a known string constant".to_owned());
    };
    let combined = format!(
        "{}{}",
        state.string_values[lhs_id], state.string_values[rhs_id]
    );
    runtime_string_value(state, string_id(state, &combined)?)
}

fn emit_percent_string_format<'ctx>(
    state: &CompilerState<'ctx>,
    template: StackValueInfo<'ctx>,
    arg: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let Some(template_id) = template
        .known_string_id
        .or_else(|| const_string_id(state, template.runtime.value))
    else {
        return Err("format template must be a known string constant".to_owned());
    };
    let Some(arg_id) = arg
        .known_string_id
        .or_else(|| const_string_id(state, arg.runtime.value))
    else {
        return Err("format argument must be a known string constant".to_owned());
    };
    let rendered = state.string_values[template_id].replace("%s", &state.string_values[arg_id]);
    runtime_string_value(state, string_id(state, &rendered)?)
}

fn emit_string_format<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
    template: StackValueInfo<'ctx>,
    arg: StackValueInfo<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    let Some(template_id) = template
        .known_string_id
        .or_else(|| const_string_id(state, template.runtime.value))
    else {
        return Err(error_at(
            instruction,
            "format template must be a known string constant",
        ));
    };
    let Some(arg_id) = arg
        .known_string_id
        .or_else(|| const_string_id(state, arg.runtime.value))
    else {
        return Err(error_at(
            instruction,
            "format argument must be a known string constant",
        ));
    };
    let rendered = state.string_values[template_id].replacen("{}", &state.string_values[arg_id], 1);
    runtime_string_value(state, string_id(state, &rendered)?)
}

fn push_string_id<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    id: usize,
) -> Result<(), String> {
    push_value(state, unit, runtime_string_value(state, id)?)
}

fn runtime_string_value<'ctx>(
    state: &CompilerState<'ctx>,
    id: usize,
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(RuntimeValue {
        value: state.f64_type.const_float(id as f64),
        tag: tag_const(state, TAG_STRING),
    })
}

fn string_id(state: &CompilerState<'_>, value: &str) -> Result<usize, String> {
    state
        .string_ids
        .get(value)
        .copied()
        .ok_or_else(|| format!("string value '{value}' is missing from string table"))
}

fn const_string_id(state: &CompilerState<'_>, value: FloatValue<'_>) -> Option<usize> {
    let (raw, _) = value.get_constant()?;
    if raw < 0.0 || raw.fract() != 0.0 {
        return None;
    }
    let id = raw as usize;
    (id < state.string_values.len()).then_some(id)
}

fn is_const_string_tag(_state: &CompilerState<'_>, tag: IntValue<'_>) -> bool {
    tag.get_zero_extended_constant() == Some(TAG_STRING)
}

fn emit_binary_op<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    symbol: &str,
) -> Result<(), String> {
    let rhs = pop_value_info(state, unit)?;
    let lhs = pop_value_info(state, unit)?;
    if matches!(symbol, "+" | "+=")
        && (lhs.known_string_id.is_some()
            || rhs.known_string_id.is_some()
            || is_const_string_tag(state, lhs.runtime.tag)
            || is_const_string_tag(state, rhs.runtime.tag))
    {
        let value = emit_string_concat(state, lhs, rhs)?;
        return push_value(state, unit, value);
    }
    if matches!(symbol, "%" | "%=")
        && (lhs.known_string_id.is_some() || is_const_string_tag(state, lhs.runtime.tag))
    {
        let value = emit_percent_string_format(state, lhs, rhs)?;
        return push_value(state, unit, value);
    }

    let out = match symbol {
        "+" | "+=" => state
            .builder
            .build_float_add(lhs.runtime.value, rhs.runtime.value, "fadd")
            .map_err(builder_error)?,
        "-" | "-=" => state
            .builder
            .build_float_sub(lhs.runtime.value, rhs.runtime.value, "fsub")
            .map_err(builder_error)?,
        "*" | "*=" => state
            .builder
            .build_float_mul(lhs.runtime.value, rhs.runtime.value, "fmul")
            .map_err(builder_error)?,
        "/" | "/=" => state
            .builder
            .build_float_div(lhs.runtime.value, rhs.runtime.value, "fdiv")
            .map_err(builder_error)?,
        "//" | "//=" => {
            let div = state
                .builder
                .build_float_div(lhs.runtime.value, rhs.runtime.value, "floor_div")
                .map_err(builder_error)?;
            state
                .builder
                .build_call(state.floor_fn, &[div.into()], "floor")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "llvm.floor.f64 returned void".to_owned())?
                .into_float_value()
        }
        "%" | "%=" => {
            let div = state
                .builder
                .build_float_div(lhs.runtime.value, rhs.runtime.value, "mod_div")
                .map_err(builder_error)?;
            let floor = state
                .builder
                .build_call(state.floor_fn, &[div.into()], "mod_floor")
                .map_err(builder_error)?
                .try_as_basic_value()
                .basic()
                .ok_or_else(|| "llvm.floor.f64 returned void".to_owned())?
                .into_float_value();
            let mul = state
                .builder
                .build_float_mul(floor, rhs.runtime.value, "mod_mul")
                .map_err(builder_error)?;
            state
                .builder
                .build_float_sub(lhs.runtime.value, mul, "mod")
                .map_err(builder_error)?
        }
        _ => return Err(format!("binary operator '{symbol}' is not supported")),
    };
    push_number(state, unit, out)
}

fn emit_compare_op<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    symbol: &str,
) -> Result<(), String> {
    let rhs = pop_value(state, unit)?;
    let lhs = pop_value(state, unit)?;
    let pred = match symbol {
        "<" => FloatPredicate::OLT,
        "<=" => FloatPredicate::OLE,
        ">" => FloatPredicate::OGT,
        ">=" => FloatPredicate::OGE,
        "==" => FloatPredicate::OEQ,
        "!=" => FloatPredicate::ONE,
        _ => return Err(format!("compare operator '{symbol}' is not supported")),
    };
    let cmp = state
        .builder
        .build_float_compare(pred, lhs.value, rhs.value, "cmp")
        .map_err(builder_error)?;
    let out = state
        .builder
        .build_unsigned_int_to_float(cmp, state.f64_type, "cmp_f64")
        .map_err(builder_error)?;
    push_bool(state, unit, out)
}

fn emit_runtime_equal<'ctx>(
    state: &mut CompilerState<'ctx>,
    lhs: RuntimeValue<'ctx>,
    rhs: RuntimeValue<'ctx>,
) -> Result<IntValue<'ctx>, String> {
    let tag_eq = state
        .builder
        .build_int_compare(inkwell::IntPredicate::EQ, lhs.tag, rhs.tag, "value_tag_eq")
        .map_err(builder_error)?;
    let value_eq = state
        .builder
        .build_float_compare(FloatPredicate::OEQ, lhs.value, rhs.value, "value_eq")
        .map_err(builder_error)?;
    state
        .builder
        .build_and(tag_eq, value_eq, "runtime_eq")
        .map_err(builder_error)
}

fn emit_counted_loop<'ctx, F>(
    state: &mut CompilerState<'ctx>,
    name: &str,
    index_ptr: PointerValue<'ctx>,
    end: IntValue<'ctx>,
    mut body: F,
) -> Result<(), String>
where
    F: FnMut(&mut CompilerState<'ctx>) -> Result<(), String>,
{
    let current_block = state
        .builder
        .get_insert_block()
        .ok_or_else(|| format!("missing current block before {name} loop"))?;
    let function = current_block
        .get_parent()
        .ok_or_else(|| format!("missing current function before {name} loop"))?;
    let cond_bb = state.context.append_basic_block(function, &format!("{name}_cond"));
    let body_bb = state.context.append_basic_block(function, &format!("{name}_body"));
    let after_bb = state.context.append_basic_block(function, &format!("{name}_after"));
    state
        .builder
        .build_unconditional_branch(cond_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(cond_bb);
    let index = state
        .builder
        .build_load(state.i32_type, index_ptr, &format!("{name}_index"))
        .map_err(builder_error)?
        .into_int_value();
    let keep_going = state
        .builder
        .build_int_compare(inkwell::IntPredicate::ULT, index, end, &format!("{name}_keep_going"))
        .map_err(builder_error)?;
    state
        .builder
        .build_conditional_branch(keep_going, body_bb, after_bb)
        .map_err(builder_error)?;

    state.builder.position_at_end(body_bb);
    body(state)?;
    if !block_has_terminator(state) {
        let current = state
            .builder
            .build_load(state.i32_type, index_ptr, &format!("{name}_current"))
            .map_err(builder_error)?
            .into_int_value();
        let next = state
            .builder
            .build_int_add(current, state.i32_type.const_int(1, false), &format!("{name}_next"))
            .map_err(builder_error)?;
        state
            .builder
            .build_store(index_ptr, next)
            .map_err(builder_error)?;
        state
            .builder
            .build_unconditional_branch(cond_bb)
            .map_err(builder_error)?;
    }

    state.builder.position_at_end(after_bb);
    Ok(())
}

fn float_to_i32<'ctx>(
    state: &CompilerState<'ctx>,
    value: FloatValue<'ctx>,
    name: &str,
) -> Result<IntValue<'ctx>, String> {
    state
        .builder
        .build_float_to_unsigned_int(value, state.i32_type, name)
        .map_err(builder_error)
}

fn known_or_const_tag(value: StackValueInfo<'_>, expected: u64) -> bool {
    value
        .known_tag
        .or_else(|| value.runtime.tag.get_zero_extended_constant())
        == Some(expected)
}

fn emit_conditional_jump<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    next_bb: Option<BasicBlock<'ctx>>,
) -> Result<(), String> {
    let cond = pop_value(state, unit)?;
    let cmp = state
        .builder
        .build_float_compare(
            FloatPredicate::ONE,
            cond.value,
            state.f64_type.const_float(0.0),
            "if_cmp",
        )
        .map_err(builder_error)?;
    let target = jump_target(instruction)?;
    let target_bb = *unit
        .offset_to_block
        .get(&target)
        .ok_or_else(|| error_at(instruction, format!("jump target {target} not found")))?;
    let fallthrough =
        next_bb.ok_or_else(|| error_at(instruction, "conditional jump has no fallthrough"))?;
    let jumps_on_true = instruction.opname.contains("IF_TRUE");
    let (then_bb, else_bb) = if jumps_on_true {
        (target_bb, fallthrough)
    } else {
        (fallthrough, target_bb)
    };
    state
        .builder
        .build_conditional_branch(cmp, then_bb, else_bb)
        .map_err(builder_error)?;
    Ok(())
}

fn push_number<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<(), String> {
    push_value(
        state,
        unit,
        RuntimeValue {
            value,
            tag: tag_const(state, TAG_NUMBER),
        },
    )
}

fn push_bool<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: FloatValue<'ctx>,
) -> Result<(), String> {
    push_value(
        state,
        unit,
        RuntimeValue {
            value,
            tag: tag_const(state, TAG_BOOL),
        },
    )
}

fn push_value<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value: RuntimeValue<'ctx>,
) -> Result<(), String> {
    let known_string_id = if is_const_string_tag(state, value.tag) {
        const_string_id(state, value.value)
    } else {
        None
    };
    let known_tag = value.tag.get_zero_extended_constant();
    push_value_info(
        state,
        unit,
        StackValueInfo {
            runtime: value,
            known_string_id,
            known_tag,
        },
    )
}

fn push_value_info<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    value_info: StackValueInfo<'ctx>,
) -> Result<(), String> {
    let value = value_info.runtime;
    let sp = state
        .builder
        .build_load(state.i32_type, unit.sp_ptr, "sp")
        .map_err(builder_error)?
        .into_int_value();
    let zero = state.i32_type.const_zero();
    let slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(state.stack_type, unit.stack_ptr, &[zero, sp], "push_slot")
            .map_err(builder_error)?
    };
    state
        .builder
        .build_store(slot, value.value)
        .map_err(builder_error)?;
    let tag_slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.tag_stack_type,
                unit.tag_stack_ptr,
                &[zero, sp],
                "push_tag_slot",
            )
            .map_err(builder_error)?
    };
    state
        .builder
        .build_store(tag_slot, value.tag)
        .map_err(builder_error)?;
    let next_sp = state
        .builder
        .build_int_add(sp, state.i32_type.const_int(1, false), "sp_inc")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(unit.sp_ptr, next_sp)
        .map_err(builder_error)?;
    unit.known_string_stack.push(value_info.known_string_id);
    unit.known_tag_stack.push(value_info.known_tag);
    Ok(())
}

fn pop_value<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<RuntimeValue<'ctx>, String> {
    Ok(pop_value_info(state, unit)?.runtime)
}

fn pop_value_info<'ctx>(
    state: &CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
) -> Result<StackValueInfo<'ctx>, String> {
    let known_string_id = unit.known_string_stack.pop().flatten();
    let known_tag = unit.known_tag_stack.pop().flatten();
    let sp = state
        .builder
        .build_load(state.i32_type, unit.sp_ptr, "sp")
        .map_err(builder_error)?
        .into_int_value();
    let next_sp = state
        .builder
        .build_int_sub(sp, state.i32_type.const_int(1, false), "sp_dec")
        .map_err(builder_error)?;
    state
        .builder
        .build_store(unit.sp_ptr, next_sp)
        .map_err(builder_error)?;
    let zero = state.i32_type.const_zero();
    let slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.stack_type,
                unit.stack_ptr,
                &[zero, next_sp],
                "pop_slot",
            )
            .map_err(builder_error)?
    };
    let value = state
        .builder
        .build_load(state.f64_type, slot, "pop_val")
        .map_err(builder_error)?
        .into_float_value();
    let tag_slot = unsafe {
        state
            .builder
            .build_in_bounds_gep(
                state.tag_stack_type,
                unit.tag_stack_ptr,
                &[zero, next_sp],
                "pop_tag_slot",
            )
            .map_err(builder_error)?
    };
    let tag = state
        .builder
        .build_load(state.i32_type, tag_slot, "pop_tag")
        .map_err(builder_error)?
        .into_int_value();
    Ok(StackValueInfo {
        runtime: RuntimeValue { value, tag },
        known_string_id,
        known_tag,
    })
}

fn validate_supported_unit(unit: &CodeUnit) -> Result<(), String> {
    for instruction in &unit.instructions {
        if !is_supported_opcode(&instruction.opname) {
            return Err(error_at(
                instruction,
                "opcode is not supported by native lowering",
            ));
        }
        if instruction.opname == "LOAD_CONST" {
            validate_const(instruction)?;
        }
    }
    Ok(())
}

fn validate_const(instruction: &PyInstruction) -> Result<(), String> {
    match &instruction.argval {
        JsonValue::String(_) => Ok(()),
        JsonValue::Array(values) => values
            .iter()
            .try_for_each(|value| validate_json_const(instruction, value)),
        _ => const_number(instruction).map(|_| ()),
    }
}

fn validate_json_const(instruction: &PyInstruction, value: &JsonValue) -> Result<(), String> {
    match value {
        JsonValue::String(_) | JsonValue::Number(_) | JsonValue::Bool(_) | JsonValue::Null => {
            Ok(())
        }
        _ => Err(error_at(instruction, "constant type is not supported")),
    }
}

fn const_number(instruction: &PyInstruction) -> Result<f64, String> {
    match &instruction.argval {
        JsonValue::Number(number) => number
            .as_f64()
            .ok_or_else(|| error_at(instruction, "numeric constant is not supported")),
        JsonValue::Bool(value) => Ok(if *value { 1.0 } else { 0.0 }),
        JsonValue::Null => Ok(0.0),
        JsonValue::String(value) if value.starts_with("<code object ") => Ok(0.0),
        JsonValue::String(_) => Err(error_at(instruction, "internal error: expected string ID")),
        _ => Err(error_at(instruction, "constant type is not supported")),
    }
}

fn const_runtime_value<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
) -> Result<RuntimeValue<'ctx>, String> {
    if let JsonValue::String(value) = &instruction.argval {
        if !value.starts_with("<code object ") {
            let id = *state.string_ids.get(value).ok_or_else(|| {
                error_at(instruction, "string constant missing from string table")
            })?;
            return Ok(RuntimeValue {
                value: state.f64_type.const_float(id as f64),
                tag: tag_const(state, TAG_STRING),
            });
        }
    }

    Ok(RuntimeValue {
        value: state.f64_type.const_float(const_number(instruction)?),
        tag: tag_const(state, const_tag(instruction)),
    })
}

fn const_array_values<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
) -> Result<Vec<RuntimeValue<'ctx>>, String> {
    let values = instruction
        .argval
        .as_array()
        .ok_or_else(|| error_at(instruction, "LIST_EXTEND source constant is not an array"))?;
    values
        .iter()
        .map(|value| const_json_runtime_value(state, instruction, value))
        .collect()
}

fn const_json_runtime_value<'ctx>(
    state: &CompilerState<'ctx>,
    instruction: &PyInstruction,
    value: &JsonValue,
) -> Result<RuntimeValue<'ctx>, String> {
    match value {
        JsonValue::Number(number) => Ok(RuntimeValue {
            value: state.f64_type.const_float(
                number
                    .as_f64()
                    .ok_or_else(|| error_at(instruction, "numeric list constant is not supported"))?,
            ),
            tag: tag_const(state, TAG_NUMBER),
        }),
        JsonValue::Bool(value) => Ok(RuntimeValue {
            value: state
                .f64_type
                .const_float(if *value { 1.0 } else { 0.0 }),
            tag: tag_const(state, TAG_BOOL),
        }),
        JsonValue::Null => Ok(RuntimeValue {
            value: state.f64_type.const_float(0.0),
            tag: tag_const(state, TAG_NUMBER),
        }),
        JsonValue::String(text) => {
            let id = *state
                .string_ids
                .get(text)
                .ok_or_else(|| error_at(instruction, "string list constant missing from string table"))?;
            Ok(RuntimeValue {
                value: state.f64_type.const_float(id as f64),
                tag: tag_const(state, TAG_STRING),
            })
        }
        JsonValue::Array(_) | JsonValue::Object(_) => Err(error_at(
            instruction,
            "nested constant list extension is not supported",
        )),
    }
}

fn const_tag(instruction: &PyInstruction) -> u64 {
    match instruction.argval {
        JsonValue::Bool(_) => TAG_BOOL,
        JsonValue::String(ref value) if !value.starts_with("<code object ") => TAG_STRING,
        _ => TAG_NUMBER,
    }
}

fn tag_const<'ctx>(state: &CompilerState<'ctx>, tag: u64) -> IntValue<'ctx> {
    state.i32_type.const_int(tag, false)
}

fn infer_function_return_tags(units: &[CodeUnit]) -> HashMap<String, u64> {
    let mut tags = HashMap::new();
    for unit in units.iter().filter(|unit| unit.name != "<module>") {
        let tag = infer_unit_return_tag(unit);
        tags.insert(unit.name.clone(), tag);
    }
    tags
}

fn infer_unit_return_tag(unit: &CodeUnit) -> u64 {
    for (index, instruction) in unit.instructions.iter().enumerate() {
        match instruction.opname.as_str() {
            "RETURN_CONST" => return const_tag(instruction),
            "RETURN_VALUE" => {
                if index > 0 && matches!(unit.instructions[index - 1].opname.as_str(), "COMPARE_OP")
                {
                    return TAG_BOOL;
                }
            }
            _ => {}
        }
    }
    TAG_NUMBER
}

fn collect_variable_names(unit: &CodeUnit) -> BTreeSet<String> {
    let mut vars = BTreeSet::new();
    for instruction in &unit.instructions {
        if matches!(
            instruction.opname.as_str(),
            "LOAD_NAME" | "STORE_NAME" | "LOAD_FAST" | "STORE_FAST" | "LOAD_GLOBAL"
        ) {
            if let Some(name) = extract_name(instruction) {
                if !matches!(name.as_str(), "print" | "range" | "exit" | "quit") && !name.is_empty()
                {
                    vars.insert(name);
                }
            }
        }
    }
    vars
}

fn collect_fast_index_names(unit: &CodeUnit) -> BTreeMap<usize, String> {
    unit.varnames
        .iter()
        .enumerate()
        .map(|(index, name)| (index, name.clone()))
        .collect()
}

fn collect_string_constants(units: &[CodeUnit]) -> (HashMap<String, usize>, Vec<String>) {
    let mut ids = HashMap::new();
    let mut values = Vec::new();
    for unit in units {
        collect_unit_string_constants(unit, &mut ids, &mut values);
    }
    (ids, values)
}

fn collect_unit_string_constants(
    unit: &CodeUnit,
    ids: &mut HashMap<String, usize>,
    values: &mut Vec<String>,
) {
    let mut stack: Vec<Option<String>> = Vec::new();
    let mut locals: HashMap<String, Option<String>> = HashMap::new();
    for instruction in &unit.instructions {
        match instruction.opname.as_str() {
            "LOAD_CONST" => {
                if let JsonValue::String(value) = &instruction.argval {
                    if value.starts_with("<code object ") {
                        stack.push(None);
                    } else {
                        intern_string(ids, values, value);
                        stack.push(Some(value.clone()));
                    }
                } else {
                    stack.push(None);
                }
            }
            "LOAD_NAME" | "LOAD_FAST" | "LOAD_GLOBAL" => {
                let value = extract_name(instruction)
                    .and_then(|name| locals.get(&name).cloned())
                    .flatten();
                stack.push(value);
            }
            "FORMAT_VALUE" => {}
            "BUILD_STRING" => {
                let count = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let mut parts = Vec::new();
                for _ in 0..count {
                    parts.push(stack.pop().flatten());
                }
                parts.reverse();
                if parts.iter().all(Option::is_some) {
                    let rendered = parts.into_iter().flatten().collect::<String>();
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "BINARY_OP" if instruction.argrepr == "+" => {
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                if let (Some(lhs), Some(rhs)) = (lhs, rhs) {
                    let rendered = format!("{lhs}{rhs}");
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "BINARY_OP" if instruction.argrepr == "%" => {
                let rhs = stack.pop().flatten();
                let lhs = stack.pop().flatten();
                if let (Some(lhs), Some(rhs)) = (lhs, rhs) {
                    let rendered = lhs.replace("%s", &rhs);
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "LOAD_ATTR" => {}
            "CALL" | "CALL_FUNCTION" => {
                let argc = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .unwrap_or(0);
                let mut args = Vec::new();
                for _ in 0..argc {
                    args.push(stack.pop().flatten());
                }
                args.reverse();
                let template = stack.pop().flatten();
                if let (Some(template), Some(Some(arg))) = (template, args.first()) {
                    let rendered = template.replacen("{}", arg, 1);
                    intern_string(ids, values, &rendered);
                    stack.push(Some(rendered));
                } else {
                    stack.push(None);
                }
            }
            "STORE_NAME" | "STORE_FAST" => {
                let value = stack.pop().flatten();
                if let Some(name) = extract_name(instruction) {
                    locals.insert(name, value);
                }
            }
            "POP_TOP" => {
                let _ = stack.pop();
            }
            _ => {}
        }
    }
}

fn intern_string(ids: &mut HashMap<String, usize>, values: &mut Vec<String>, value: &str) -> usize {
    if let Some(id) = ids.get(value) {
        return *id;
    }
    let id = values.len();
    ids.insert(value.to_owned(), id);
    values.push(value.to_owned());
    id
}

fn build_cfg_leaders(instructions: &[PyInstruction]) -> BTreeSet<usize> {
    let mut leaders = BTreeSet::new();
    if let Some(first) = instructions.first() {
        leaders.insert(first.offset);
    }

    for (index, instruction) in instructions.iter().enumerate() {
        if (is_conditional_jump(&instruction.opname)
            || is_unconditional_jump(&instruction.opname)
            || instruction.opname == "FOR_ITER")
            && jump_target(instruction).is_ok()
        {
            if let Ok(target) = jump_target(instruction) {
                leaders.insert(target);
            }
        }

        if is_conditional_jump(&instruction.opname)
            || is_unconditional_jump(&instruction.opname)
            || instruction.opname == "FOR_ITER"
            || instruction.opname == "RETURN_VALUE"
            || instruction.opname == "RETURN_CONST"
        {
            if let Some(next) = instructions.get(index + 1) {
                leaders.insert(next.offset);
            }
        }
    }
    leaders
}

fn collect_get_iter_successors(instructions: &[PyInstruction]) -> HashMap<usize, usize> {
    let mut out = HashMap::new();
    for (index, instruction) in instructions.iter().enumerate() {
        if instruction.opname == "GET_ITER" {
            if let Some(next) = instructions[index + 1..]
                .iter()
                .find(|candidate| candidate.opname == "FOR_ITER")
            {
                out.insert(instruction.offset, next.offset);
            }
        }
    }
    out
}

fn split_blocks(
    instructions: &[PyInstruction],
    leaders: &BTreeSet<usize>,
) -> Vec<Vec<PyInstruction>> {
    let mut blocks = Vec::new();
    let mut current = Vec::new();
    for (index, instruction) in instructions.iter().enumerate() {
        if index > 0 && leaders.contains(&instruction.offset) && !current.is_empty() {
            blocks.push(current);
            current = Vec::new();
        }
        current.push(instruction.clone());
    }
    if !current.is_empty() {
        blocks.push(current);
    }
    blocks
}

fn extract_name(instruction: &PyInstruction) -> Option<String> {
    if let Some(name) = instruction.argval.as_str() {
        if let Some(name) = parse_code_object_name(name) {
            return Some(name);
        }
        return Some(normalize_symbol_name(name));
    }

    let argrepr = instruction.argrepr.trim();
    if !argrepr.is_empty() {
        return Some(normalize_symbol_name(argrepr));
    }
    None
}

fn parse_code_object_name(code_repr: &str) -> Option<String> {
    let trimmed = code_repr.trim();
    let prefix = "<code object ";
    let rest = trimmed.strip_prefix(prefix)?;
    let end = rest.find(" at ")?;
    let name = &rest[..end];
    (!name.is_empty()).then(|| name.to_owned())
}

fn normalize_symbol_name(name: &str) -> String {
    let mut out = name.trim().to_owned();
    if let Some(name) = out.strip_prefix("NULL + ") {
        out = name.trim().to_owned();
    }
    if let Some(name) = out.strip_prefix("NULL|self + ") {
        out = name.trim().to_owned();
    }
    out
}

fn sanitize_ident(name: &str) -> String {
    let mut out = String::with_capacity(name.len());
    for ch in name.chars() {
        if ch.is_ascii_alphanumeric() || ch == '_' {
            out.push(ch);
        } else {
            out.push('_');
        }
    }
    if out.is_empty() {
        "unnamed".to_owned()
    } else if out.as_bytes()[0].is_ascii_digit() {
        format!("v_{out}")
    } else {
        out
    }
}

fn jump_target(instruction: &PyInstruction) -> Result<usize, String> {
    if let Some(target) = instruction.argval.as_u64() {
        return usize::try_from(target)
            .map_err(|_| error_at(instruction, "jump target is out of range"));
    }
    instruction
        .argrepr
        .split_whitespace()
        .last()
        .and_then(|value| value.parse::<usize>().ok())
        .ok_or_else(|| error_at(instruction, "unable to resolve jump target"))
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
    matches!(opname, "JUMP_FORWARD" | "JUMP_BACKWARD" | "JUMP_ABSOLUTE")
}

fn is_supported_opcode(opname: &str) -> bool {
    matches!(
        opname,
        "CACHE"
            | "EXTENDED_ARG"
            | "NOP"
            | "RESUME"
            | "PUSH_NULL"
            | "LOAD_SMALL_INT"
            | "LOAD_CONST"
            | "LOAD_FAST"
            | "LOAD_NAME"
            | "LOAD_GLOBAL"
            | "STORE_FAST"
            | "STORE_NAME"
            | "UNARY_NEGATIVE"
            | "BINARY_OP"
            | "BINARY_ADD"
            | "BINARY_SUBTRACT"
            | "BINARY_MULTIPLY"
            | "BINARY_FLOOR_DIVIDE"
            | "BINARY_MODULO"
            | "COMPARE_OP"
            | "FORMAT_VALUE"
            | "BUILD_STRING"
            | "BUILD_LIST"
            | "LIST_EXTEND"
            | "BINARY_SUBSCR"
            | "STORE_SUBSCR"
            | "LOAD_ATTR"
            | "GET_ITER"
            | "FOR_ITER"
            | "END_FOR"
            | "PRECALL"
            | "MAKE_FUNCTION"
            | "CALL"
            | "CALL_FUNCTION"
            | "POP_TOP"
            | "POP_JUMP_IF_FALSE"
            | "POP_JUMP_FORWARD_IF_FALSE"
            | "POP_JUMP_BACKWARD_IF_FALSE"
            | "POP_JUMP_IF_TRUE"
            | "POP_JUMP_FORWARD_IF_TRUE"
            | "POP_JUMP_BACKWARD_IF_TRUE"
            | "JUMP_FORWARD"
            | "JUMP_BACKWARD"
            | "JUMP_ABSOLUTE"
            | "RETURN_VALUE"
            | "RETURN_CONST"
    )
}

fn block_has_terminator(state: &CompilerState<'_>) -> bool {
    state
        .builder
        .get_insert_block()
        .and_then(|block| block.get_terminator())
        .is_some()
}

fn error_at(instruction: &PyInstruction, message: impl AsRef<str>) -> String {
    format!(
        "offset {} ({}): {}",
        instruction.offset,
        instruction.opname,
        message.as_ref()
    )
}

fn builder_error(err: BuilderError) -> String {
    format!("LLVM builder error: {err}")
}
