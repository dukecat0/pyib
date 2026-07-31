mod compiler;
mod python_bridge;
mod runtime;
mod runtime_api;

use std::env;
use std::error::Error;
use std::fs;
use std::io::{self, Write};
use std::path::{Path, PathBuf};
use std::process::Command;

fn main() {
    if let Err(err) = run() {
        eprintln!("error: {err}");
        std::process::exit(1);
    }
}

fn run() -> Result<(), Box<dyn Error>> {
    let mut args = env::args_os().skip(1);

    let script_path = match args.next() {
        Some(path) => PathBuf::from(path),
        None => PathBuf::from(prompt_line("Enter path to Python script: ")?),
    };

    if !script_path.exists() {
        return Err(io::Error::new(
            io::ErrorKind::NotFound,
            format!("Python script not found: {}", script_path.display()),
        )
        .into());
    }

    let output_path = match args.next() {
        Some(path) => PathBuf::from(path),
        None => default_output_path(&script_path),
    };

    let code_units = python_bridge::extract_code_units(&script_path)?;
    if code_units.is_empty() || code_units.iter().all(|unit| unit.instructions.is_empty()) {
        return Err(
            io::Error::new(io::ErrorKind::InvalidData, "No bytecode instructions found").into(),
        );
    }

    let llvm_ir = compiler::compile_units_to_llvm_ir(&code_units, &script_path).map_err(|msg| {
        io::Error::new(
            io::ErrorKind::InvalidData,
            format!("Bytecode to LLVM IR translation failed: {msg}"),
        )
    })?;

    let ir_path = output_path.with_extension("ll");
    fs::write(&ir_path, llvm_ir)?;
    build_executable(&ir_path, &output_path)?;

    println!("Generated LLVM IR: {}", ir_path.display());
    println!("Generated executable: {}", output_path.display());
    Ok(())
}

fn prompt_line(prompt: &str) -> io::Result<String> {
    print!("{prompt}");
    io::stdout().flush()?;

    let mut input = String::new();
    io::stdin().read_line(&mut input)?;

    let trimmed = input.trim();
    if trimmed.is_empty() {
        return Err(io::Error::new(
            io::ErrorKind::InvalidInput,
            "Input cannot be empty",
        ));
    }

    Ok(trimmed.to_owned())
}

fn default_output_path(script_path: &Path) -> PathBuf {
    let parent = script_path.parent().unwrap_or_else(|| Path::new("."));
    let stem = script_path
        .file_stem()
        .and_then(|value| value.to_str())
        .filter(|value| !value.is_empty())
        .unwrap_or("output");

    let mut output_path = parent.join(stem);
    if cfg!(windows) {
        output_path.set_extension("exe");
    }

    output_path
}

fn build_executable(ir_path: &Path, output_path: &Path) -> Result<(), Box<dyn Error>> {
    // The generated module declares the runtime's functions and string table
    // as externals; this archive is where they resolve. It comes after the IR
    // on the command line because static archives are searched in order.
    let runtime_archive = runtime::archive_path()?;
    let mut command = Command::new("clang");
    command
        .arg("-O2")
        // Per-function sections on the generated module too, not just on the
        // runtime archive (see build.rs) -- a unit whose only caller was
        // constant-folded away is otherwise kept for the same reason.
        .arg("-ffunction-sections")
        .arg("-fdata-sections")
        .arg("-x")
        .arg("ir")
        .arg(ir_path)
        // `-x` sticks to every input after it, so the archive needs the kind
        // reset or clang tries to parse `!<arch>` as LLVM IR.
        .arg("-x")
        .arg("none")
        .arg(&runtime_archive)
        .arg("-o")
        .arg(output_path);
    // math intrinsics (e.g. llvm.floor.f64) lower to libm calls; on macOS and
    // Windows these live in the default system libraries, but ELF targets need
    // libm linked explicitly.
    if !cfg!(any(target_os = "macos", target_os = "windows")) {
        command.arg("-lm");
    }

    // Drop the sections nothing reaches. The spelling is per linker: ld64 calls
    // it -dead_strip, ELF linkers --gc-sections. Windows is left alone because
    // the MSVC linker's equivalent (/OPT:REF) is already on for an optimised
    // link and would reject the GNU spelling.
    if cfg!(target_os = "macos") {
        command.arg("-Wl,-dead_strip");
    } else if !cfg!(target_os = "windows") {
        command.arg("-Wl,--gc-sections");
    }
    let status = command
        .status()
        .map_err(|err| {
            if err.kind() == io::ErrorKind::NotFound {
                io::Error::new(
                    io::ErrorKind::NotFound,
                    "clang not found in PATH. Install LLVM/Clang to build executables.",
                )
            } else {
                err
            }
        })?;

    if !status.success() {
        return Err(io::Error::other(format!(
            "clang failed while producing {}",
            output_path.display()
        ))
        .into());
    }

    Ok(())
}
