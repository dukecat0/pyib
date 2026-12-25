//! Bytecode builders for the analysis-pass unit tests.
//!
//! `infer_unit_return_tag` and the specializer are pure functions over
//! `CodeUnit`, so they can be exercised without CPython to produce the bytecode
//! or LLVM to consume the result. Everything here is `cfg(test)` only.

use super::*;

/// One instruction with every operand defaulted. Chain the setters below for
/// the fields the opcode under test actually reads -- most read one.
pub(crate) fn instruction(opname: &str) -> PyInstruction {
    PyInstruction {
        opname: opname.to_owned(),
        arg: None,
        argval: JsonValue::Null,
        argrepr: String::new(),
        offset: 0,
    }
}

impl PyInstruction {
    /// `argval`: where names, constants, and jump targets arrive.
    pub(crate) fn val(mut self, value: JsonValue) -> Self {
        self.argval = value;
        self
    }

    /// `arg`: the raw operand, read as a count by `CALL` and `BUILD_*`.
    pub(crate) fn count(mut self, value: i64) -> Self {
        self.arg = Some(value);
        self
    }

    /// `argrepr`: carries the operator symbol for `BINARY_OP`.
    pub(crate) fn repr(mut self, value: &str) -> Self {
        self.argrepr = value.to_owned();
        self
    }
}

/// A function unit named `name`. Offsets are assigned two apart, matching
/// CPython's stride, so a jump to instruction `n` targets offset `2 * n`.
pub(crate) fn function(name: &str, instructions: Vec<PyInstruction>) -> CodeUnit {
    let instructions = instructions
        .into_iter()
        .enumerate()
        .map(|(index, mut instruction)| {
            instruction.offset = index * 2;
            instruction
        })
        .collect();

    CodeUnit {
        name: name.to_owned(),
        module: "__main__".to_owned(),
        is_module_body: false,
        is_package: false,
        simple_name: name.to_owned(),
        arg_count: 0,
        positional_count: 0,
        posonly_count: 0,
        method_default_globals: HashMap::new(),
        method_default_error: None,
        method_decorator_global: None,
        runtime_class_bindings: Vec::new(),
        vararg_name: None,
        kwarg_name: None,
        is_generator: false,
        stack_size: 8,
        varnames: Vec::new(),
        freevars: Vec::new(),
        doc: None,
        instructions,
        exception_table: Vec::new(),
    }
}

impl CodeUnit {
    /// Declares `names` as the unit's parameters. The specializer seeds
    /// parameters as unknown, unlike other locals.
    pub(crate) fn with_params(mut self, names: &[&str]) -> Self {
        self.varnames = names.iter().map(|name| (*name).to_owned()).collect();
        self.arg_count = names.len();
        self.positional_count = names.len();
        self
    }

    /// Marks the unit a module body, where `STORE_NAME` binds a global and an
    /// import binding resolves through the alias map.
    pub(crate) fn as_module_body(mut self) -> Self {
        self.is_module_body = true;
        self
    }
}

/// The offset a jump lands on to reach instruction `index`.
pub(crate) fn offset_of(index: usize) -> usize {
    index * 2
}
