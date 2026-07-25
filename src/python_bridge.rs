use crate::compiler::CodeUnit;
use serde::Deserialize;
use serde_json::Value;
use std::error::Error;
use std::io;
use std::path::Path;
use std::process::Command;

#[derive(Debug, Deserialize, Clone)]
pub struct PyInstruction {
    pub opname: String,
    pub arg: Option<i64>,
    pub argval: Value,
    pub argrepr: String,
    pub offset: usize,
}

#[derive(Debug, Deserialize, Clone)]
pub struct ExceptionEntry {
    pub start: usize,
    pub end: usize,
    pub target: usize,
    pub depth: usize,
    pub lasti: bool,
}

#[derive(Debug, Deserialize)]
struct ExtractedCodeUnit {
    name: String,
    #[serde(default)]
    simple_name: String,
    #[serde(default)]
    module: String,
    #[serde(default)]
    is_module_body: bool,
    arg_count: usize,
    varnames: Vec<String>,
    instructions: Vec<PyInstruction>,
    #[serde(default)]
    exception_table: Vec<ExceptionEntry>,
}

const EXTRACT_SCRIPT: &str = r#"
import ast
import dis
import json
import pathlib
import sys


def normalize(value):
    if isinstance(value, (bool, int, float, str)) or value is None:
        return value
    if isinstance(value, (tuple, list)):
        return [normalize(item) for item in value]
    return repr(value)


def convert_instruction(instruction):
    return {
        "opname": instruction.opname,
        "arg": instruction.arg,
        "argval": normalize(instruction.argval),
        "argrepr": instruction.argrepr or "",
        "offset": instruction.offset,
    }


def exception_table(code_obj):
    try:
        entries = dis.Bytecode(code_obj).exception_entries
    except AttributeError:
        return []
    return [
        {
            "start": e.start,
            "end": e.end,
            "target": e.target,
            "depth": e.depth,
            "lasti": bool(e.lasti),
        }
        for e in entries
    ]


def convert_code(code_obj, module):
    qualname = getattr(code_obj, "co_qualname", code_obj.co_name)
    units = [
        {
            # Qualified by module *and* by enclosing scope, so neither two
            # modules' `greet` nor two classes' `__init__` can collide.
            "name": module + ":" + qualname,
            "module": module,
            "simple_name": code_obj.co_name,
            "is_module_body": qualname == "<module>",
            "arg_count": code_obj.co_argcount,
            "varnames": list(code_obj.co_varnames),
            "instructions": [convert_instruction(i) for i in dis.get_instructions(code_obj)],
            "exception_table": exception_table(code_obj),
        }
    ]

    for const in code_obj.co_consts:
        if hasattr(const, "co_code"):
            units.extend(convert_code(const, module))

    return units


def local_imports(tree):
    """Module names imported by `tree`, in source order.

    Only plain `import x` and `from x import ...` are reported; relative
    imports and dotted names are left for the compiler to reject, so that an
    unsupported form fails loudly rather than being silently skipped here.
    """
    names = []
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            names.extend(alias.name for alias in node.names)
        elif isinstance(node, ast.ImportFrom):
            if node.level == 0 and node.module:
                names.append(node.module)
    return names


path = pathlib.Path(sys.argv[1]).resolve()
root = path.parent
main_module = "__main__"

# Walk the import graph depth-first, emitting a module's units only after
# everything it imports, so `main` can run the initialisers in list order.
units = []
done = set()


def load(module, file_path):
    if module in done:
        return
    done.add(module)
    source = file_path.read_text(encoding="utf-8")
    tree = ast.parse(source, str(file_path))
    for name in local_imports(tree):
        candidate = root / (name.replace(".", "/") + ".py")
        if candidate.is_file():
            load(name, candidate)
    units.extend(convert_code(compile(source, str(file_path), "exec"), module))


load(main_module, path)
print(json.dumps(units, separators=(",", ":")))
"#;

pub fn extract_code_units(script_path: &Path) -> Result<Vec<CodeUnit>, Box<dyn Error>> {
    for candidate in ["python", "py", "python3"] {
        let mut command = Command::new(candidate);
        if candidate == "py" {
            command.arg("-3");
        }

        let output = match command
            .arg("-c")
            .arg(EXTRACT_SCRIPT)
            .arg(script_path)
            .output()
        {
            Ok(output) => output,
            Err(err) if err.kind() == io::ErrorKind::NotFound => continue,
            Err(err) => return Err(err.into()),
        };

        if !output.status.success() {
            let stderr = String::from_utf8_lossy(&output.stderr);
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                format!("{candidate} failed to extract bytecode: {}", stderr.trim()),
            )
            .into());
        }

        let units: Vec<ExtractedCodeUnit> = serde_json::from_slice(&output.stdout)?;
        return Ok(units
            .into_iter()
            .map(|unit| CodeUnit {
                name: unit.name,
                simple_name: unit.simple_name,
                module: unit.module,
                is_module_body: unit.is_module_body,
                arg_count: unit.arg_count,
                varnames: unit.varnames,
                instructions: unit.instructions,
                exception_table: unit.exception_table,
            })
            .collect());
    }

    Err(io::Error::new(
        io::ErrorKind::NotFound,
        "No Python interpreter found in PATH (tried python, py, python3)",
    )
    .into())
}
