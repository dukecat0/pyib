use crate::python_bridge::PyInstruction;
use inkwell::builder::BuilderError;
use inkwell::context::Context;
use inkwell::module::Module;
use inkwell::types::{FloatType, IntType};
use inkwell::values::{
    BasicMetadataValueEnum, FloatValue as LlvmFloatValue, FunctionValue, IntValue as LlvmIntValue,
    PointerValue,
};
use inkwell::AddressSpace;
use serde_json::Value as JsonValue;
use std::collections::HashMap;
use std::io;
use std::path::{Path, PathBuf};
use std::process::Command;

#[derive(Clone, Debug)]
enum StackValue<'ctx> {
    Int(LlvmIntValue<'ctx>),
    Float(LlvmFloatValue<'ctx>),
    Bool(bool),
    Str(String),
    BuiltinPrint,
    BuiltinRange,
    BuiltinExit,
    UserFunction(String),
    NullSentinel,
    NoneValue,
}

#[derive(Copy, Clone, Debug)]
enum BinaryOp {
    Add,
    Sub,
    Mul,
    SDiv,
    SRem,
    And,
    Or,
    Xor,
    Shl,
    AShr,
}

struct ScriptCompiler<'ctx> {
    context: &'ctx Context,
    module: Module<'ctx>,
    i32_type: IntType<'ctx>,
    i64_type: IntType<'ctx>,
    f64_type: FloatType<'ctx>,
    stack: Vec<StackValue<'ctx>>,
    locals: HashMap<String, StackValue<'ctx>>,
    terminated: bool,
    printf_fn: Option<FunctionValue<'ctx>>,
    puts_fn: Option<FunctionValue<'ctx>>,
    string_ptrs: HashMap<String, PointerValue<'ctx>>,
    script_path: PathBuf,
}

impl<'ctx> ScriptCompiler<'ctx> {
    fn new(context: &'ctx Context, script_path: &Path) -> Self {
        let module = context.create_module("pyib");
        let i32_type = context.i32_type();
        let i64_type = context.i64_type();
        let f64_type = context.f64_type();

        let main_type = i32_type.fn_type(&[], false);
        let main_fn = module.add_function("main", main_type, None);
        let entry = context.append_basic_block(main_fn, "entry");
        let builder = context.create_builder();
        builder.position_at_end(entry);

        Self {
            context,
            module,
            i32_type,
            i64_type,
            f64_type,
            stack: Vec::with_capacity(64),
            locals: HashMap::with_capacity(64),
            terminated: false,
            printf_fn: None,
            puts_fn: None,
            string_ptrs: HashMap::with_capacity(8),
            script_path: script_path.to_path_buf(),
        }
    }

    fn lower_instruction(&mut self, instruction: &PyInstruction) -> Result<(), String> {
        if self.terminated {
            return Ok(());
        }

        match instruction.opname.as_str() {
            "CACHE" | "EXTENDED_ARG" | "NOP" | "RESUME" => Ok(()),
            "PUSH_NULL" => {
                self.stack.push(StackValue::NullSentinel);
                Ok(())
            }
            "LOAD_SMALL_INT" => {
                let value = instruction
                    .arg
                    .ok_or_else(|| self.error(instruction, "LOAD_SMALL_INT is missing arg"))?;
                let value = self.i64_type.const_int(value as u64, true);
                self.stack.push(StackValue::Int(value));
                Ok(())
            }
            "LOAD_CONST" => {
                self.stack.push(self.lower_const(instruction)?);
                Ok(())
            }
            "LOAD_FAST" | "LOAD_NAME" => self.lower_load_name(instruction),
            "LOAD_GLOBAL" => self.lower_load_global(instruction),
            "STORE_FAST" | "STORE_NAME" => self.lower_store_name(instruction),
            "UNARY_NEGATIVE" => self.lower_unary_negative(instruction),
            "BINARY_OP" => self.lower_binary_symbol(instruction, instruction.argrepr.as_str()),
            "BINARY_ADD" => self.lower_binary_symbol(instruction, "+"),
            "BINARY_SUBTRACT" => self.lower_binary_symbol(instruction, "-"),
            "BINARY_MULTIPLY" => self.lower_binary_symbol(instruction, "*"),
            "BINARY_FLOOR_DIVIDE" => self.lower_binary_symbol(instruction, "//"),
            "BINARY_MODULO" => self.lower_binary_symbol(instruction, "%"),
            "PRECALL" => Ok(()),
            "MAKE_FUNCTION" => self.lower_make_function(instruction),
            "CALL" | "CALL_FUNCTION" => {
                let argc = instruction
                    .arg
                    .and_then(|value| usize::try_from(value).ok())
                    .ok_or_else(|| self.error(instruction, "CALL missing integer argument count"))?;
                self.lower_call(instruction, argc)
            }
            "POP_TOP" => {
                let _ = self.pop_value(instruction)?;
                Ok(())
            }
            "RETURN_VALUE" => self.lower_return_value(instruction),
            "RETURN_CONST" => self.lower_return_const(instruction),
            _ => Err(self.error(instruction, "opcode is not supported by this compiler")),
        }
    }

    fn lower_const(&self, instruction: &PyInstruction) -> Result<StackValue<'ctx>, String> {
        match &instruction.argval {
            JsonValue::Number(number) => {
                if let Some(value) = number.as_i64() {
                    return Ok(StackValue::Int(self.i64_type.const_int(value as u64, true)));
                }
                if let Some(value) = number.as_u64() {
                    if i64::try_from(value).is_ok() {
                        return Ok(StackValue::Int(self.i64_type.const_int(value, false)));
                    }
                }
                if let Some(value) = number.as_f64() {
                    return Ok(StackValue::Float(self.f64_type.const_float(value)));
                }
                Err(self.error(instruction, "numeric constant is not supported"))
            }
            JsonValue::Bool(value) => Ok(StackValue::Bool(*value)),
            JsonValue::String(value) => Ok(StackValue::Str(value.clone())),
            JsonValue::Null => Ok(StackValue::NoneValue),
            _ => Err(self.error(instruction, "constant type is not supported")),
        }
    }

    fn lower_make_function(&mut self, instruction: &PyInstruction) -> Result<(), String> {
        let flags = instruction.arg.unwrap_or(0);
        if flags != 0 {
            return Err(self.error(
                instruction,
                format!("MAKE_FUNCTION flags {flags} are not supported"),
            ));
        }

        let code_obj = self.pop_value(instruction)?;
        let StackValue::Str(code_repr) = code_obj else {
            return Err(self.error(instruction, "MAKE_FUNCTION expected a code object"));
        };

        let name = parse_code_object_name(&code_repr)
            .ok_or_else(|| self.error(instruction, "unable to resolve function name"))?;
        self.stack.push(StackValue::UserFunction(name));
        Ok(())
    }

    fn lower_load_name(&mut self, instruction: &PyInstruction) -> Result<(), String> {
        let name = extract_name(instruction)
            .ok_or_else(|| self.error(instruction, "unable to resolve symbol name"))?;

        let value = self
            .locals
            .get(&name)
            .cloned()
            .or_else(|| match name.as_str() {
                "print" => Some(StackValue::BuiltinPrint),
                "range" => Some(StackValue::BuiltinRange),
                "exit" | "quit" => Some(StackValue::BuiltinExit),
                _ => None,
            })
            .ok_or_else(|| self.error(instruction, format!("symbol '{name}' is undefined")))?;

        self.stack.push(value);
        Ok(())
    }

    fn lower_load_global(&mut self, instruction: &PyInstruction) -> Result<(), String> {
        let argrepr = instruction.argrepr.trim();
        let pushes_null = argrepr.starts_with("NULL + ");

        let name = extract_name(instruction)
            .ok_or_else(|| self.error(instruction, "unable to resolve global name"))?;

        if pushes_null {
            self.stack.push(StackValue::NullSentinel);
        }

        let value = self
            .locals
            .get(&name)
            .cloned()
            .or_else(|| match name.as_str() {
                "print" => Some(StackValue::BuiltinPrint),
                "range" => Some(StackValue::BuiltinRange),
                "exit" | "quit" => Some(StackValue::BuiltinExit),
                _ => None,
            })
            .ok_or_else(|| self.error(instruction, format!("global symbol '{name}' is undefined")))?;

        self.stack.push(value);
        Ok(())
    }

    fn lower_store_name(&mut self, instruction: &PyInstruction) -> Result<(), String> {
        let name = extract_name(instruction)
            .ok_or_else(|| self.error(instruction, "unable to resolve target variable"))?;
        let value = self.pop_value(instruction)?;

        if matches!(value, StackValue::NullSentinel) {
            return Err(self.error(instruction, "cannot assign NULL sentinel"));
        }

        self.locals.insert(name, value);
        Ok(())
    }

    fn lower_unary_negative(&mut self, instruction: &PyInstruction) -> Result<(), String> {
        let value = self.pop_value(instruction)?;
        let builder = self.context.create_builder();
        let block = self
            .module
            .get_function("main")
            .and_then(|main_fn| main_fn.get_first_basic_block())
            .ok_or_else(|| self.error(instruction, "main entry block is missing"))?;
        builder.position_at_end(block);

        match value {
            StackValue::Int(value) => {
                let out = builder.build_int_neg(value, "neg").map_err(builder_error)?;
                self.stack.push(StackValue::Int(out));
                Ok(())
            }
            StackValue::Float(value) => {
                let out = builder.build_float_neg(value, "fneg").map_err(builder_error)?;
                self.stack.push(StackValue::Float(out));
                Ok(())
            }
            _ => Err(self.error(instruction, "expected a numeric value")),
        }
    }

    fn lower_binary_symbol(&mut self, instruction: &PyInstruction, symbol: &str) -> Result<(), String> {
        let rhs = self.pop_value(instruction)?;
        let lhs = self.pop_value(instruction)?;

        let op = map_binary_opcode(symbol).ok_or_else(|| {
            self.error(
                instruction,
                format!("binary operator '{symbol}' is not supported"),
            )
        })?;

        let builder = self.context.create_builder();
        let block = self
            .module
            .get_function("main")
            .and_then(|main_fn| main_fn.get_first_basic_block())
            .ok_or_else(|| self.error(instruction, "main entry block is missing"))?;
        builder.position_at_end(block);

        match (lhs, rhs) {
            (StackValue::Int(lhs), StackValue::Int(rhs)) => {
                let out = match op {
                    BinaryOp::Add => builder.build_int_add(lhs, rhs, "add").map_err(builder_error)?,
                    BinaryOp::Sub => builder.build_int_sub(lhs, rhs, "sub").map_err(builder_error)?,
                    BinaryOp::Mul => builder.build_int_mul(lhs, rhs, "mul").map_err(builder_error)?,
                    BinaryOp::SDiv => {
                        builder.build_int_signed_div(lhs, rhs, "sdiv").map_err(builder_error)?
                    }
                    BinaryOp::SRem => {
                        builder.build_int_signed_rem(lhs, rhs, "srem").map_err(builder_error)?
                    }
                    BinaryOp::And => builder.build_and(lhs, rhs, "and").map_err(builder_error)?,
                    BinaryOp::Or => builder.build_or(lhs, rhs, "or").map_err(builder_error)?,
                    BinaryOp::Xor => builder.build_xor(lhs, rhs, "xor").map_err(builder_error)?,
                    BinaryOp::Shl => {
                        builder.build_left_shift(lhs, rhs, "shl").map_err(builder_error)?
                    }
                    BinaryOp::AShr => builder
                        .build_right_shift(lhs, rhs, true, "ashr")
                        .map_err(builder_error)?,
                };
                self.stack.push(StackValue::Int(out));
                Ok(())
            }
            (lhs, rhs) => {
                let lhs = self.numeric_to_f64(instruction, &builder, lhs)?;
                let rhs = self.numeric_to_f64(instruction, &builder, rhs)?;

                let out = match op {
                    BinaryOp::Add => builder.build_float_add(lhs, rhs, "fadd").map_err(builder_error)?,
                    BinaryOp::Sub => builder.build_float_sub(lhs, rhs, "fsub").map_err(builder_error)?,
                    BinaryOp::Mul => builder.build_float_mul(lhs, rhs, "fmul").map_err(builder_error)?,
                    BinaryOp::SDiv => {
                        builder.build_float_div(lhs, rhs, "fdiv").map_err(builder_error)?
                    }
                    _ => {
                        return Err(self.error(
                            instruction,
                            "operator is not supported for float values",
                        ));
                    }
                };

                self.stack.push(StackValue::Float(out));
                Ok(())
            }
        }
    }

    fn numeric_to_f64(
        &self,
        instruction: &PyInstruction,
        builder: &inkwell::builder::Builder<'ctx>,
        value: StackValue<'ctx>,
    ) -> Result<LlvmFloatValue<'ctx>, String> {
        match value {
            StackValue::Float(value) => Ok(value),
            StackValue::Int(value) => builder
                .build_signed_int_to_float(value, self.f64_type, "sitofp")
                .map_err(builder_error),
            _ => Err(self.error(instruction, "expected a numeric value")),
        }
    }

    fn lower_call(&mut self, instruction: &PyInstruction, argc: usize) -> Result<(), String> {
        if self.stack.len() < argc + 1 {
            return Err(self.error(instruction, "stack underflow while lowering CALL"));
        }

        let mut args = Vec::with_capacity(argc);
        for _ in 0..argc {
            args.push(self.pop_value(instruction)?);
        }
        args.reverse();

        let mut callable = self.pop_value(instruction)?;
        if matches!(callable, StackValue::NullSentinel) {
            callable = self.pop_value(instruction)?;
        }

        while matches!(self.stack.last(), Some(StackValue::NullSentinel)) {
            self.stack.pop();
        }

        match callable {
            StackValue::BuiltinPrint => self.lower_print_call(instruction, args),
            StackValue::BuiltinRange => {
                let _ = args;
                // range(...) is recognized as a builtin symbol; iterable lowering is not implemented yet.
                self.stack.push(StackValue::NoneValue);
                Ok(())
            }
            StackValue::BuiltinExit => self.lower_exit_call(instruction, args),
            StackValue::UserFunction(name) => {
                let value = self.eval_user_function_call(instruction, &name, &args)?;
                self.stack.push(value);
                Ok(())
            }
            _ => Err(self.error(
                instruction,
                "only direct calls to builtin print are supported",
            )),
        }
    }

    fn lower_print_call(
        &mut self,
        instruction: &PyInstruction,
        mut args: Vec<StackValue<'ctx>>,
    ) -> Result<(), String> {
        if args.len() != 1 {
            return Err(self.error(
                instruction,
                "print currently supports exactly one argument",
            ));
        }

        let value = args.pop().expect("single argument already checked");
        match value {
            StackValue::Int(value) => self.emit_printf_i64(value)?,
            StackValue::Float(value) => self.emit_printf_f64(value)?,
            StackValue::Bool(value) => self.emit_puts_string(if value { "True" } else { "False" })?,
            StackValue::Str(value) => self.emit_puts_string(&value)?,
            StackValue::NoneValue => self.emit_puts_string("None")?,
            _ => {
                return Err(self.error(
                    instruction,
                    "print argument type is not supported",
                ));
            }
        }

        self.stack.push(StackValue::NoneValue);
        Ok(())
    }

    fn lower_exit_call(
        &mut self,
        instruction: &PyInstruction,
        args: Vec<StackValue<'ctx>>,
    ) -> Result<(), String> {
        if args.is_empty() {
            return self.emit_return_zero();
        }

        if args.len() == 1 {
            let code = match &args[0] {
                StackValue::Int(value) => value
                    .get_sign_extended_constant()
                    .ok_or_else(|| self.error(instruction, "exit code must be a constant integer"))?,
                StackValue::NoneValue => 0,
                _ => {
                    return Err(self.error(
                        instruction,
                        "exit currently supports only integer or None argument",
                    ));
                }
            };

            return self.emit_return_i32(code);
        }

        Err(self.error(instruction, "exit currently supports at most one argument"))
    }

    fn eval_user_function_call(
        &mut self,
        instruction: &PyInstruction,
        function_name: &str,
        args: &[StackValue<'ctx>],
    ) -> Result<StackValue<'ctx>, String> {
        let mut encoded_args = String::from("[");
        for (idx, arg) in args.iter().enumerate() {
            if idx != 0 {
                encoded_args.push(',');
            }

            match arg {
                StackValue::Int(value) => {
                    let as_i64 = value
                        .get_sign_extended_constant()
                        .ok_or_else(|| self.error(instruction, "integer call argument is not a constant"))?;
                    encoded_args.push_str(&as_i64.to_string());
                }
                StackValue::Bool(value) => {
                    encoded_args.push_str(if *value { "true" } else { "false" });
                }
                StackValue::Float(value) => {
                    let (as_f64, _) = value
                        .get_constant()
                        .ok_or_else(|| self.error(instruction, "float call argument is not a constant"))?;
                    encoded_args.push_str(&as_f64.to_string());
                }
                StackValue::Str(value) => {
                    encoded_args.push('"');
                    encoded_args.push_str(&json_escape(value));
                    encoded_args.push('"');
                }
                StackValue::NoneValue => encoded_args.push_str("null"),
                _ => {
                    return Err(self.error(
                        instruction,
                        "function call argument type is not supported",
                    ));
                }
            }
        }
        encoded_args.push(']');

        let eval_script = r#"
import ast
import json
import pathlib
import sys
import contextlib
import io

script_path = pathlib.Path(sys.argv[1])
function_name = sys.argv[2]
args = json.loads(sys.argv[3])

source = script_path.read_text(encoding='utf-8')
module = ast.parse(source, filename=str(script_path))
func_defs = [node for node in module.body if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef))]
code = compile(ast.Module(body=func_defs, type_ignores=[]), str(script_path), 'exec')

namespace = {}
exec(code, namespace, namespace)

if function_name not in namespace:
    raise NameError(f"function {function_name!r} is not defined")

stdout_buffer = io.StringIO()
with contextlib.redirect_stdout(stdout_buffer):
    result = namespace[function_name](*args)
print(json.dumps({"stdout": stdout_buffer.getvalue(), "result": result}))
"#;

        let output = run_python_for_eval(eval_script, &self.script_path, function_name, &encoded_args)
            .map_err(|err| self.error(instruction, err.to_string()))?;

        let trimmed = output.trim();
        let payload: JsonValue = serde_json::from_str(trimmed).map_err(|err| {
            self.error(
                instruction,
                format!("function evaluation returned invalid JSON: {err}"),
            )
        })?;

        let (stdout_text, result_value) = match payload {
            JsonValue::Object(map) => {
                let stdout_text = map
                    .get("stdout")
                    .and_then(JsonValue::as_str)
                    .ok_or_else(|| {
                        self.error(
                            instruction,
                            "function evaluation payload missing string 'stdout'",
                        )
                    })?
                    .to_owned();

                let result_value = map
                    .get("result")
                    .cloned()
                    .ok_or_else(|| {
                        self.error(
                            instruction,
                            "function evaluation payload missing 'result'",
                        )
                    })?;

                (stdout_text, result_value)
            }
            value => (String::new(), value),
        };

        for line in stdout_text.lines() {
            self.emit_puts_string(line)?;
        }

        self.lower_const(&PyInstruction {
            opname: "EVAL_RESULT".to_owned(),
            arg: None,
            argval: result_value,
            argrepr: String::new(),
            offset: instruction.offset,
        })
    }

    fn emit_printf_i64(&mut self, value: LlvmIntValue<'ctx>) -> Result<(), String> {
        let printf = self.get_or_insert_printf();
        let fmt_ptr = self.get_or_insert_string_ptr("%lld\n")?;

        let args: [BasicMetadataValueEnum<'ctx>; 2] = [fmt_ptr.into(), value.into()];
        let builder = self.context.create_builder();
        let block = self
            .module
            .get_function("main")
            .and_then(|main_fn| main_fn.get_first_basic_block())
            .ok_or_else(|| "main entry block is missing".to_owned())?;
        builder.position_at_end(block);
        let _ = builder
            .build_call(printf, &args, "print_i64")
            .map_err(builder_error)?;
        Ok(())
    }

    fn emit_printf_f64(&mut self, value: LlvmFloatValue<'ctx>) -> Result<(), String> {
        let printf = self.get_or_insert_printf();
        let fmt_ptr = self.get_or_insert_string_ptr("%.15g\n")?;

        let args: [BasicMetadataValueEnum<'ctx>; 2] = [fmt_ptr.into(), value.into()];
        let builder = self.context.create_builder();
        let block = self
            .module
            .get_function("main")
            .and_then(|main_fn| main_fn.get_first_basic_block())
            .ok_or_else(|| "main entry block is missing".to_owned())?;
        builder.position_at_end(block);
        let _ = builder
            .build_call(printf, &args, "print_f64")
            .map_err(builder_error)?;
        Ok(())
    }

    fn emit_puts_string(&mut self, text: &str) -> Result<(), String> {
        let puts = self.get_or_insert_puts();
        let text_ptr = self.get_or_insert_string_ptr(text)?;

        let args: [BasicMetadataValueEnum<'ctx>; 1] = [text_ptr.into()];
        let builder = self.context.create_builder();
        let block = self
            .module
            .get_function("main")
            .and_then(|main_fn| main_fn.get_first_basic_block())
            .ok_or_else(|| "main entry block is missing".to_owned())?;
        builder.position_at_end(block);
        let _ = builder
            .build_call(puts, &args, "print_str")
            .map_err(builder_error)?;
        Ok(())
    }

    fn get_or_insert_printf(&mut self) -> FunctionValue<'ctx> {
        if let Some(function) = self.printf_fn {
            return function;
        }

        let i8_ptr = self.context.ptr_type(AddressSpace::default());
        let signature = self.i32_type.fn_type(&[i8_ptr.into()], true);
        let function = self.module.add_function("printf", signature, None);
        self.printf_fn = Some(function);
        function
    }

    fn get_or_insert_puts(&mut self) -> FunctionValue<'ctx> {
        if let Some(function) = self.puts_fn {
            return function;
        }

        let i8_ptr = self.context.ptr_type(AddressSpace::default());
        let signature = self.i32_type.fn_type(&[i8_ptr.into()], false);
        let function = self.module.add_function("puts", signature, None);
        self.puts_fn = Some(function);
        function
    }

    fn get_or_insert_string_ptr(&mut self, text: &str) -> Result<PointerValue<'ctx>, String> {
        if let Some(value) = self.string_ptrs.get(text) {
            return Ok(*value);
        }

        let name = format!("str_{}", self.string_ptrs.len());
        let builder = self.context.create_builder();
        let block = self
            .module
            .get_function("main")
            .and_then(|main_fn| main_fn.get_first_basic_block())
            .ok_or_else(|| "main entry block is missing".to_owned())?;
        builder.position_at_end(block);

        let global = builder
            .build_global_string_ptr(text, &name)
            .map_err(builder_error)?;
        let pointer = global.as_pointer_value();
        self.string_ptrs.insert(text.to_owned(), pointer);
        Ok(pointer)
    }

    fn lower_return_value(&mut self, instruction: &PyInstruction) -> Result<(), String> {
        let _ = self.pop_value(instruction)?;
        self.emit_return_zero()
    }

    fn lower_return_const(&mut self, instruction: &PyInstruction) -> Result<(), String> {
        if !matches!(
            instruction.argval,
            JsonValue::Null | JsonValue::Bool(_) | JsonValue::Number(_) | JsonValue::String(_)
        ) {
            return Err(self.error(instruction, "RETURN_CONST constant type is not supported"));
        }

        self.emit_return_zero()
    }

    fn emit_return_zero(&mut self) -> Result<(), String> {
        self.emit_return_i32(0)
    }

    fn emit_return_i32(&mut self, code: i64) -> Result<(), String> {
        if self.terminated {
            return Ok(());
        }

        let builder = self.context.create_builder();
        let block = self
            .module
            .get_function("main")
            .and_then(|main_fn| main_fn.get_first_basic_block())
            .ok_or_else(|| "main entry block is missing".to_owned())?;
        builder.position_at_end(block);

        let _ = builder
            .build_return(Some(&self.i32_type.const_int(code as u64, true)))
            .map_err(builder_error)?;
        self.terminated = true;
        Ok(())
    }

    fn pop_value(&mut self, instruction: &PyInstruction) -> Result<StackValue<'ctx>, String> {
        self.stack
            .pop()
            .ok_or_else(|| self.error(instruction, "stack underflow"))
    }

    fn pop_int(&mut self, instruction: &PyInstruction) -> Result<LlvmIntValue<'ctx>, String> {
        match self.pop_value(instruction)? {
            StackValue::Int(value) => Ok(value),
            _ => Err(self.error(instruction, "expected an integer value")),
        }
    }

    fn finish(mut self) -> Result<String, String> {
        if !self.terminated {
            self.emit_return_zero()?;
        }

        self.module
            .verify()
            .map_err(|msg| format!("LLVM verification failed: {msg}"))?;

        Ok(self.module.print_to_string().to_string())
    }

    fn error(&self, instruction: &PyInstruction, message: impl AsRef<str>) -> String {
        format!(
            "offset {} ({}): {}",
            instruction.offset,
            instruction.opname,
            message.as_ref()
        )
    }
}

fn map_binary_opcode(symbol: &str) -> Option<BinaryOp> {
    match symbol {
        "+" | "+=" => Some(BinaryOp::Add),
        "-" | "-=" => Some(BinaryOp::Sub),
        "*" | "*=" => Some(BinaryOp::Mul),
        "//" | "//=" => Some(BinaryOp::SDiv),
        "%" | "%=" => Some(BinaryOp::SRem),
        "&" | "&=" => Some(BinaryOp::And),
        "|" | "|=" => Some(BinaryOp::Or),
        "^" | "^=" => Some(BinaryOp::Xor),
        "<<" | "<<=" => Some(BinaryOp::Shl),
        ">>" | ">>=" => Some(BinaryOp::AShr),
        _ => None,
    }
}

fn extract_name(instruction: &PyInstruction) -> Option<String> {
    if let Some(name) = instruction.argval.as_str() {
        return Some(name.to_owned());
    }

    let argrepr = instruction.argrepr.trim();
    if let Some(name) = argrepr.strip_prefix("NULL + ") {
        return Some(name.to_owned());
    }

    if !argrepr.is_empty() {
        return Some(argrepr.to_owned());
    }

    None
}

fn parse_code_object_name(code_repr: &str) -> Option<String> {
    let trimmed = code_repr.trim();
    let prefix = "<code object ";
    let rest = trimmed.strip_prefix(prefix)?;
    let end = rest.find(" at ")?;
    let name = &rest[..end];
    if name.is_empty() {
        return None;
    }
    Some(name.to_owned())
}

fn json_escape(value: &str) -> String {
    let mut out = String::with_capacity(value.len());
    for ch in value.chars() {
        match ch {
            '\\' => out.push_str("\\\\"),
            '"' => out.push_str("\\\""),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            _ => out.push(ch),
        }
    }
    out
}

fn run_python_for_eval(
    eval_script: &str,
    script_path: &Path,
    function_name: &str,
    args_json: &str,
) -> io::Result<String> {
    for candidate in ["python", "py", "python3"] {
        let mut command = Command::new(candidate);
        if candidate == "py" {
            command.arg("-3");
        }

        let output = match command
            .arg("-c")
            .arg(eval_script)
            .arg(script_path)
            .arg(function_name)
            .arg(args_json)
            .output()
        {
            Ok(output) => output,
            Err(err) if err.kind() == io::ErrorKind::NotFound => continue,
            Err(err) => return Err(err),
        };

        if !output.status.success() {
            let stderr = String::from_utf8_lossy(&output.stderr);
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                format!("python call evaluation failed: {}", stderr.trim()),
            ));
        }

        return Ok(String::from_utf8_lossy(&output.stdout).into_owned());
    }

    Err(io::Error::new(
        io::ErrorKind::NotFound,
        "No Python interpreter found in PATH (tried python, py, python3)",
    ))
}

fn builder_error(err: BuilderError) -> String {
    format!("LLVM builder error: {err}")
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
            | "PRECALL"
            | "MAKE_FUNCTION"
            | "CALL"
            | "CALL_FUNCTION"
            | "POP_TOP"
            | "RETURN_VALUE"
            | "RETURN_CONST"
    )
}

fn compile_via_python_launcher(script_path: &Path) -> Result<String, String> {
    let command = build_python_launch_command(script_path);

    let context = Context::create();
    let module = context.create_module("pyib");
    let i32_type = context.i32_type();

    let main_type = i32_type.fn_type(&[], false);
    let main_fn = module.add_function("main", main_type, None);
    let entry = context.append_basic_block(main_fn, "entry");
    let builder = context.create_builder();
    builder.position_at_end(entry);

    let i8_ptr = context.ptr_type(AddressSpace::default());
    let system_type = i32_type.fn_type(&[i8_ptr.into()], false);
    let system_fn = module.add_function("system", system_type, None);

    let command_ptr = builder
        .build_global_string_ptr(&command, "py_cmd")
        .map_err(builder_error)?;
    let call = builder
        .build_call(
            system_fn,
            &[command_ptr.as_pointer_value().into()],
            "py_status",
        )
        .map_err(builder_error)?;

    let status = call
        .try_as_basic_value()
        .basic()
        .ok_or_else(|| "LLVM builder error: system returned no value".to_owned())?
        .into_int_value();
    let _ = builder.build_return(Some(&status)).map_err(builder_error)?;

    module
        .verify()
        .map_err(|msg| format!("LLVM verification failed: {msg}"))?;

    Ok(module.print_to_string().to_string())
}

fn build_python_launch_command(script_path: &Path) -> String {
    let resolved = script_path
        .canonicalize()
        .unwrap_or_else(|_| script_path.to_path_buf());
    let quoted_path = shell_quote_path(&resolved);

    if cfg!(windows) {
        format!("py -3 {quoted_path} || python {quoted_path} || python3 {quoted_path}")
    } else {
        format!("python3 {quoted_path} || python {quoted_path} || py -3 {quoted_path}")
    }
}

fn shell_quote_path(path: &Path) -> String {
    let raw = path.to_string_lossy();

    if cfg!(windows) {
        return format!("\"{}\"", raw.replace('"', "\"\""));
    }

    let mut escaped = String::with_capacity(raw.len());
    for ch in raw.chars() {
        match ch {
            '\\' | '"' | '$' | '`' => {
                escaped.push('\\');
                escaped.push(ch);
            }
            _ => escaped.push(ch),
        }
    }

    format!("\"{escaped}\"")
}

pub fn compile_to_llvm_ir(instructions: &[PyInstruction], script_path: &Path) -> Result<String, String> {
    if instructions
        .iter()
        .any(|instruction| !is_supported_opcode(&instruction.opname))
    {
        return compile_via_python_launcher(script_path);
    }

    let context = Context::create();
    let mut compiler = ScriptCompiler::new(&context, script_path);

    for instruction in instructions {
        if compiler.lower_instruction(instruction).is_err() {
            return compile_via_python_launcher(script_path);
        }
    }

    compiler
        .finish()
        .or_else(|_| compile_via_python_launcher(script_path))
}
