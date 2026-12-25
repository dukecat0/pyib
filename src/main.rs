mod aot;
mod backend;
mod compiler;
mod frontend;
mod ir;
mod jit;
mod numeric;
mod python_bridge;
mod runtime;
mod runtime_api;
mod snapshot;
mod telemetry;

use std::env;
use std::error::Error;
use std::fs;
use std::io;
use std::path::{Path, PathBuf};

fn main() {
    match run() {
        Ok(status) => std::process::exit(status),
        Err(err) => {
            telemetry::report();
            eprintln!("error: {err}");
            std::process::exit(1);
        }
    }
}

fn run() -> Result<i32, Box<dyn Error>> {
    let mut args = env::args_os().skip(1);
    let first = args.next();
    if first.as_deref().is_some_and(|arg| arg == "--capi-config") {
        println!(
            "{}",
            serde_json::json!({
                "version": 3,
                "include_dir": runtime::capi_include_path()?,
                "numpy_include_dir": runtime::capi_include_path()?.join("numpy-source"),
                "runtime_archive": runtime::archive_path()?,
            })
        );
        return Ok(0);
    }
    if first.as_deref().and_then(|a| a.to_str()).is_some_and(|a| {
        a == "--ir-snapshot" || a == "--ir-analyze" || a.starts_with("--ir-analyze=")
    }) {
        #[cfg(all(
            feature = "compact-ir",
            target_os = "linux",
            target_pointer_width = "64"
        ))]
        return snapshot::compact_ir::run(first.as_deref().unwrap(), args);
        #[cfg(not(all(feature = "compact-ir", target_os = "linux", target_pointer_width = "64")))]
        return Err("compact IR commands require 64-bit Linux and cargo build --release --features compact-ir".into());
    }
    if first
        .as_deref()
        .is_some_and(|arg| arg == "--help" || arg == "-h")
    {
        print_help();
        return Ok(0);
    }
    let mut use_jit = false;
    let mut sandbox = compiler::SandboxConfig::default();
    if env::var("PYIB_SAFE").is_ok_and(|value| value == "1") {
        sandbox.enabled = true;
    }
    if env::var("PYIB_SAFE_NO_EXEC").is_ok_and(|value| value == "1") {
        sandbox.enabled = true;
        sandbox.no_exec = true;
    }
    for (var, target) in [
        ("PYIB_ALLOW_READ", &mut sandbox.allow_read),
        ("PYIB_ALLOW_WRITE", &mut sandbox.allow_write),
    ] {
        if let Ok(raw) = env::var(var) {
            for entry in raw.split(':').filter(|s| !s.is_empty()) {
                target.push(entry.to_owned());
                sandbox.enabled = true;
            }
        }
    }
    let mut current = first;
    while let Some(arg) = current.as_ref() {
        let Some(flag) = arg.to_str() else {
            break;
        };
        if flag == "--help" || flag == "-h" {
            print_help();
            return Ok(0);
        } else if flag == "--jit" {
            use_jit = true;
            current = args.next();
        } else if flag == "--safe" {
            sandbox.enabled = true;
            current = args.next();
        } else if flag == "--no-exec" {
            sandbox.enabled = true;
            sandbox.no_exec = true;
            current = args.next();
        } else if flag == "--allow-read" || flag == "--allow-write" {
            let value = args.next().ok_or_else(|| {
                io::Error::new(
                    io::ErrorKind::InvalidInput,
                    format!("{flag} requires a path argument"),
                )
            })?;
            let path = value.into_string().map_err(|_| {
                io::Error::new(
                    io::ErrorKind::InvalidInput,
                    format!("{flag} path must be valid UTF-8"),
                )
            })?;
            sandbox.enabled = true;
            if flag == "--allow-read" {
                sandbox.allow_read.push(path);
            } else {
                sandbox.allow_write.push(path);
            }
            current = args.next();
        } else if let Some(path) = flag.strip_prefix("--allow-read=") {
            sandbox.enabled = true;
            sandbox.allow_read.push(path.to_owned());
            current = args.next();
        } else if let Some(path) = flag.strip_prefix("--allow-write=") {
            sandbox.enabled = true;
            sandbox.allow_write.push(path.to_owned());
            current = args.next();
        } else {
            break;
        }
    }
    if sandbox.enabled
        && !cfg!(any(
            all(target_os = "linux", any(target_arch = "x86_64", target_arch = "aarch64")),
            target_os = "macos"
        ))
    {
        return Err("safe mode (--safe / --no-exec / --allow-read / --allow-write) is currently only supported on Linux x86_64/aarch64 and macOS".into());
    }
    if use_jit && env::var_os("PYIB_CAPI_MODULES").is_some() {
        return Err("PYIB_CAPI_MODULES requires executable mode; native C extension linking is not supported in JIT mode".into());
    }

    let script_path = match current {
        Some(path) => PathBuf::from(path),
        None => {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                if use_jit {
                    "Usage: pyib [--safe] [--no-exec] [--allow-read PATH]... [--allow-write PATH]... --jit script.py [script_args...]"
                } else {
                    "Usage: pyib [--safe] [--no-exec] [--allow-read PATH]... [--allow-write PATH]... script.py [output_executable]"
                },
            )
            .into())
        }
    };

    if !script_path.exists() {
        return Err(io::Error::new(
            io::ErrorKind::NotFound,
            format!("Python script not found: {}", script_path.display()),
        )
        .into());
    }

    let frontend_timer = telemetry::Span::new("frontend");
    let frontend_choice = frontend::Choice::from_env(use_jit)?;
    let frontend::Loaded {
        units: code_units,
        source,
        fallback,
    } = frontend::load(&script_path, frontend_choice)?;
    drop(frontend_timer);
    telemetry::metadata(
        serde_json::json!({"frontend": if source.is_some() {"source"} else {"bytecode"},
        "requested_frontend": format!("{frontend_choice:?}"), "fallback_reason":fallback, "units":code_units.len()}),
    );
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

    // Decide once, before codegen: the emitter and the linker must use the
    // same runtime. JIT favors launch time; executable mode favors inlining.
    let context = backend::CompilationContext::new();
    let mut compiled = compiler::compile(
        &context,
        &code_units,
        source.as_ref(),
        runtime::Linkage::for_output(use_jit),
        !use_jit,
        &sandbox,
    )
    .map_err(|msg| {
        io::Error::new(
            io::ErrorKind::InvalidData,
            if source.is_some() {
                format!(
                    "{}:1:1: source lowering failed: {msg}",
                    script_path.display()
                )
            } else {
                format!("Bytecode to LLVM IR translation failed: {msg}")
            },
        )
    })?;

    if use_jit {
        if let Some(report) = compiled.ir_report.take() {
            eprint!("{report}");
        }
        let argv = std::iter::once(script_path.into_os_string())
            .chain(args)
            .collect::<Vec<_>>();
        return jit::execute(compiled, &argv).map_err(Into::into);
    }

    let output_path = match args.next() {
        Some(path) => PathBuf::from(path),
        None => default_output_path(&script_path),
    };

    // The report is produced by the compile rather than assembled here, because
    // it has to describe the units the compile used: pruned, past the retry
    // loop, and tagged by the same `ir::Program` codegen read. Assembled here it
    // described a different program -- see the note on `ir::Program`.
    if let Some(report) = compiled.ir_report.take() {
        fs::write(output_path.with_extension("ir"), report)?;
    }

    let ir_path = output_path.with_extension("ll");
    // clang reads bitcode, which it loads several times faster than the
    // textual IR, and it runs while the readable `.ll` is printed beside it:
    // neither the parse nor the print is on the critical path any more.
    // `pyib.bc`, not `bc`: an executable named `foo.bc` must not be its own input.
    let bitcode_path = output_path.with_extension("pyib.bc");
    if !compiled.module().write_bitcode_to_path(&bitcode_path) {
        return Err(io::Error::other(format!("could not write {}", bitcode_path.display())).into());
    }
    let runtime = compiled.runtime();
    let requirements = compiled.link_requirements();
    let link = {
        let (bitcode_path, output_path) = (bitcode_path.clone(), output_path.clone());
        std::thread::spawn(move || {
            aot::build_executable(&bitcode_path, &output_path, runtime, requirements)
                .map_err(|err| err.to_string())
        })
    };
    let printed = compiled.module().print_to_file(&ir_path).map_err(|err| err.to_string());
    // Release LLVM while clang works; the executable backend only needs the
    // emitted file and the artifact's runtime linkage from this point.
    drop(compiled);
    drop(context);
    let linked = link.join().map_err(|_| "the clang step panicked".to_owned());
    let _ = fs::remove_file(&bitcode_path);
    printed?;
    linked??;
    telemetry::report();

    println!("Generated LLVM IR: {}", ir_path.display());
    println!("Generated executable: {}", output_path.display());
    Ok(0)
}

fn print_help() {
    println!("Usage: pyib [--safe] [--no-exec] [--allow-read PATH]... [--allow-write PATH]... [script.py [output_executable]]\n       pyib [--safe] [--no-exec] [--allow-read PATH]... [--allow-write PATH]... --jit script.py [script_args...]\n       pyib-safe [options...] script.py [output_executable | --jit args...]\n       pyib --capi-config\n\nSafe mode (Linux x86_64/aarch64: seccomp-bpf + Landlock; macOS: Seatbelt; baked into AOT binaries):\n       --safe / PYIB_SAFE=1             block network access\n       --no-exec / PYIB_SAFE_NO_EXEC=1  also block exec/fork (implies --safe)\n       --allow-read PATH                restrict filesystem reads (repeatable; PYIB_ALLOW_READ=a:b; implies --safe)\n       --allow-write PATH               restrict filesystem writes (repeatable; PYIB_ALLOW_WRITE=a:b; implies --safe)\n\nPYIB_CAPI_MODULES=JSON maps native module names to rebuilt C source/object files (executable mode).\n\nOptional compact-ir feature (64-bit Linux):\n       pyib --ir-snapshot script.py output.pysnap\n       pyib --ir-analyze[=rust] input.pysnap [--passes N]");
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
