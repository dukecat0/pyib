//! Spike: can serc replace pyib's shell-out to CPython's `dis`?
//!
//! Compiles a Python file with serc, parses the marshalled result back into a
//! code tree, decodes every code object into `dis`-shaped instruction records,
//! and prints them as JSON. `compare_with_dis.py` runs CPython over the same
//! file and diffs the two.
//!
//! What this establishes, and what it does not: it tests whether the
//! *bytecode and its dis presentation* can be reproduced without an
//! interpreter. pyib consumes a further normalization layer on top -- the 197
//! lines of `src/python_bytecode.py` that fuse comprehension patterns, rewrite
//! LOAD_FAST to LOAD_CLOSURE against cellvars, turn CALL_KW into KW_NAMES plus
//! CALL, and so on. That port is a separate job and is not attempted here.
//!
//!     cargo run --release -- script.py > serc.json

use std::path::PathBuf;
use std::process::ExitCode;
use std::rc::Rc;

mod decode;
mod marshal;
mod opcodes_312;

fn main() -> ExitCode {
    let mut args = std::env::args().skip(1);
    let Some(path) = args.next().map(PathBuf::from) else {
        eprintln!("usage: serc_frontend_spike <script.py>");
        return ExitCode::from(2);
    };

    let source = match std::fs::read_to_string(&path) {
        Ok(text) => text,
        Err(error) => {
            eprintln!("cannot read {}: {error}", path.display());
            return ExitCode::FAILURE;
        }
    };

    // serc's own entry point. `filename` only lands in co_filename, but it has
    // to match what CPython was given or every co_filename differs.
    //
    // The target is pinned to 3.12 rather than taken from the default, which is
    // 3.14: the vendored opcode tables are 3.12's, and a 3.14 stream decoded
    // against them would be garbage that still parses. A real integration would
    // need one table per version it supports, selected the same way.
    let options = serc::CompileOptions {
        python_version: serc::PythonVersion::Py312,
        ..serc::CompileOptions::default()
    };
    let module = match serc::compile_with_options(&source, &path.to_string_lossy(), &options) {
        Ok(module) => module,
        Err(error) => {
            eprintln!("serc refused {}: {error}", path.display());
            return ExitCode::FAILURE;
        }
    };

    // The round trip that exists only because `CodeObject` is pub(crate).
    let bytes = module.marshal();
    let mut reader = marshal::Reader::new(&bytes);
    let root = match reader.read_object() {
        Ok(marshal::Value::Code(code)) => code,
        Ok(other) => {
            eprintln!("marshalled module is not a code object: {other:?}");
            return ExitCode::FAILURE;
        }
        Err(error) => {
            eprintln!("cannot parse serc's marshal output: {error}");
            return ExitCode::FAILURE;
        }
    };

    let units = marshal::collect_code_objects(&root);
    let mut out = Vec::new();
    for code in &units {
        out.push(unit_json(code));
    }
    let document = serde_json::json!({
        "python_version": format!("{:?}", module.python_version()),
        "units": out,
    });
    println!("{}", serde_json::to_string_pretty(&document).unwrap());
    ExitCode::SUCCESS
}

fn unit_json(code: &Rc<marshal::Code>) -> serde_json::Value {
    let instructions: Vec<serde_json::Value> = decode::decode(code)
        .into_iter()
        .map(|instruction| {
            serde_json::json!({
                "offset": instruction.offset,
                "opname": instruction.opname,
                "arg": instruction.arg,
                "argval": instruction.argval,
                "argrepr": instruction.argrepr,
            })
        })
        .collect();
    serde_json::json!({
        "name": code.name,
        "qualname": code.qualname,
        "arg_count": code.arg_count,
        "posonly_count": code.posonly_count,
        "kwonly_count": code.kwonly_count,
        "stack_size": code.stack_size,
        "is_generator": code.is_generator_like(),
        "has_varargs": code.has_varargs(),
        "has_varkeywords": code.has_varkeywords(),
        "varnames": code.varnames(),
        "cellvars": code.cellvars(),
        "freevars": code.freevars(),
        "names": code.names,
        "first_line": code.first_line,
        "exception_table_bytes": code.exception_table.len(),
        "instructions": instructions,
    })
}
