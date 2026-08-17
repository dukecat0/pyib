mod compiler;
mod frontend;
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

    let frontend::Loaded {
        units: code_units,
        source,
    } = frontend::load(&script_path, frontend::Choice::from_env()?)?;
    // A source unit carries no instructions by design -- its body is the IR the
    // frontend handed over -- so the emptiness check only means anything for
    // the bytecode path.
    if code_units.is_empty()
        || (source.is_none() && code_units.iter().all(|unit| unit.instructions.is_empty()))
    {
        return Err(
            io::Error::new(io::ErrorKind::InvalidData, "No bytecode instructions found").into(),
        );
    }

    let compiler::Compiled { llvm_ir, ir_report } =
        compiler::compile_units_to_llvm_ir(&code_units, &script_path, source.as_ref()).map_err(|msg| {
            io::Error::new(
                io::ErrorKind::InvalidData,
                format!("Bytecode to LLVM IR translation failed: {msg}"),
            )
        })?;

    // The report is produced by the compile rather than assembled here, because
    // it has to describe the units the compile used: pruned, past the retry
    // loop, and tagged by the same `ir::Program` codegen read. Assembled here it
    // described a different program -- see the note on `ir::Program`.
    if let Some(report) = ir_report {
        fs::write(output_path.with_extension("ir"), report)?;
    }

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

#[cfg(target_os = "macos")]
fn macos_sdk_path() -> Option<String> {
    let output = Command::new("xcrun").args(["--show-sdk-path"]).output().ok()?;
    if !output.status.success() {
        return None;
    }
    let sdk = String::from_utf8_lossy(&output.stdout).trim().to_owned();
    if sdk.is_empty() {
        None
    } else {
        Some(sdk)
    }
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
    // The level clang links at, overridable with `PYIB_CLANG_OPT` so it can be
    // moved independently of the module pipeline in `optimize_module_for_output`
    // and the two measured apart. Codon links at `-O3`.
    let clang_opt =
        std::env::var("PYIB_CLANG_OPT").unwrap_or_else(|_| "-O2".to_owned());
    let mut command = Command::new("clang");
    // A non-Apple clang (Homebrew LLVM) has no default SDK and guesses
    // CommandLineTools' path, which does not exist on a machine that has full
    // Xcode instead -- the link then dies with "library 'System' not found".
    // Pin the sysroot from xcrun so `clang` works whichever toolchain provides
    // the SDK. An Apple clang already knows its own sysroot and ignores the
    // explicit one, so this is a no-op there.
    #[cfg(target_os = "macos")]
    if let Some(sdk) = macos_sdk_path() {
        command.arg("-isysroot").arg(sdk);
    }
    // A pyib built with `PYIB_SANITIZE=1` carries an instrumented runtime, so
    // every program it compiles has to link the sanitizer runtime that
    // instrumentation calls into. Set at build time rather than read from the
    // environment here: the two have to agree, and the archive was already
    // decided when pyib was built.
    #[cfg(pyib_sanitize)]
    command
        .arg("-fsanitize=address,undefined")
        .arg("-fno-omit-frame-pointer")
        .arg("-fno-sanitize-recover=all");
    command
        .arg(&clang_opt)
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
