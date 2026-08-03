mod compiler;
mod ir;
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

    if env::var_os("PYIB_EMIT_IR").is_some() {
        write_ir_report(&code_units, &output_path.with_extension("ir"))?;
    }

    let ir_path = output_path.with_extension("ll");
    fs::write(&ir_path, llvm_ir)?;
    build_executable(&ir_path, &output_path)?;

    println!("Generated LLVM IR: {}", ir_path.display());
    println!("Generated executable: {}", output_path.display());
    Ok(())
}

/// Lower every unit and write the result, plus a line per unit the IR refused.
///
/// Behind `PYIB_EMIT_IR` because nothing consumes the IR yet -- Stage 1 is not
/// finished until codegen reads it. Until then this is how the lowerer's
/// coverage is measured against real programs rather than against the hand-built
/// units in its own tests, which is the only way to tell whether the subset was
/// drawn in a useful place.
fn write_ir_report(units: &[compiler::CodeUnit], path: &Path) -> io::Result<()> {
    // A call resolves against bare names, which is what the bytecode carries at
    // the call site; the qualname's last segment is that name.
    let names = ir::lower::function_names(units);

    let classes = ir::lower::class_names(units);
    // The whole-program global tags, so the report's per-unit annotations show
    // the same specialisation codegen sees rather than every global as `Top`.
    let lowered_units: Vec<(String, ir::Func)> = units
        .iter()
        .filter_map(|unit| {
            ir::lower_unit(unit, &names, &classes).ok().map(|func| (unit.module.clone(), func))
        })
        .collect();
    let global_tags = ir::infer_global_tags(&lowered_units);
    let mut text = String::new();
    let mut lowered = 0usize;
    for unit in units {
        match ir::lower_unit(unit, &names, &classes) {
            Ok(func) => match ir::verify_func(&func) {
                Ok(()) => {
                    lowered += 1;
                    // A unit that lowers but whose blocker scan says otherwise
                    // means `blockers` has drifted from the lowerer. It is a
                    // planning aid, so this reports rather than fails.
                    let stale = ir::lower::blockers(unit, &names, &classes);
                    if !stale.is_empty() {
                        text.push_str(&format!(
                            "; {} LOWERED DESPITE BLOCKERS: {}\n",
                            unit.name,
                            stale.into_iter().collect::<Vec<_>>().join(" ")
                        ));
                    }
                    // Tag-annotated, so the lattice is inspectable on real
                    // programs rather than only in its own tests.
                    let tags = ir::infer_tags_with_globals(&func, &unit.module, &global_tags);
                    text.push_str(&ir::print::print_func_tagged(&func, &tags));
                    text.push('\n');
                }
                // A unit that lowers but does not verify is a lowering bug, not
                // an unsupported construct, so it is called out differently.
                Err(error) => {
                    text.push_str(&format!("; {} LOWERED BUT INVALID: {error}\n\n", unit.name));
                }
            },
            Err(error) => {
                // Both the first refusal and the full blocker set: the first is
                // what a reader wants, the set is what planning wants, and they
                // answer different questions.
                let blockers: Vec<String> =
                    ir::lower::blockers(unit, &names, &classes).into_iter().collect();
                text.push_str(&format!(
                    "; {} not lowered: {}\n; {} blockers: {}\n\n",
                    unit.name,
                    error.message,
                    unit.name,
                    blockers.join(" ")
                ));
            }
        }
    }

    eprintln!(
        "ir: {lowered}/{} units lowered and verified",
        units.len()
    );
    fs::write(path, text)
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
    // When the runtime went in as bitcode the IR already contains it, and
    // putting the archive on the command line as well would offer the linker a
    // second, external copy of every definition the module now holds.
    //
    // Otherwise the generated module declares the runtime's functions and string
    // table as externals, and this archive is where they resolve. It comes after
    // the IR because static archives are searched in order.
    let runtime_archive = match runtime::uses_bitcode() {
        true => None,
        false => Some(runtime::archive_path()?),
    };
    let mut command = Command::new("clang");
    command
        .arg("-O2")
        // Per-function sections on the generated module too, not just on the
        // runtime archive (see build.rs) -- a unit whose only caller was
        // constant-folded away is otherwise kept for the same reason.
        .arg("-ffunction-sections")
        .arg("-fdata-sections")
        // With the runtime linked in as bitcode the module carries the triple
        // the *build-time* clang normalised for this host, and the clang running
        // now may spell the same host differently -- `x86_64-pc-linux-gnu`
        // against `x86_64-unknown-linux-gnu` on the machine this was written on.
        // Clang overrides the module's triple with its own and warns; the
        // override is what we want, and the warning is on every compile.
        .arg("-Wno-override-module")
        .arg("-x")
        .arg("ir")
        .arg(ir_path);
    if let Some(archive) = &runtime_archive {
        // `-x` sticks to every input after it, so the archive needs the kind
        // reset or clang tries to parse `!<arch>` as LLVM IR.
        command.arg("-x").arg("none").arg(archive);
    }
    command.arg("-o").arg(output_path);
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
