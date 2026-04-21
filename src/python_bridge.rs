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

const EXTRACT_SCRIPT: &str = r#"
import dis
import json
import pathlib
import sys


def normalize(value):
    if isinstance(value, (bool, int, float, str)) or value is None:
        return value
    return repr(value)


path = pathlib.Path(sys.argv[1])
source = path.read_text(encoding='utf-8')
code = compile(source, str(path), 'exec')

instructions = []
for instruction in dis.get_instructions(code):
    instructions.append(
        {
            "opname": instruction.opname,
            "arg": instruction.arg,
            "argval": normalize(instruction.argval),
            "argrepr": instruction.argrepr or "",
            "offset": instruction.offset,
        }
    )

print(json.dumps(instructions, separators=(",", ":")))
"#;

pub fn extract_instructions(script_path: &Path) -> Result<Vec<PyInstruction>, Box<dyn Error>> {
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

        let instructions: Vec<PyInstruction> = serde_json::from_slice(&output.stdout)?;
        return Ok(instructions);
    }

    Err(io::Error::new(
        io::ErrorKind::NotFound,
        "No Python interpreter found in PATH (tried python, py, python3)",
    )
    .into())
}
