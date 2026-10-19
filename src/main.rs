mod backend;
mod compiler;
mod frontend;
mod ir;
mod jit;
mod numeric;
mod python_bridge;
mod runtime;
mod runtime_api;
mod telemetry;

use std::env;
use std::error::Error;
use std::fs;
use std::io;
use std::path::{Path, PathBuf};
use std::process::{Child, Command, ExitStatus, Stdio};
use std::thread;
use std::time::{Duration, Instant};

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
    if first
        .as_deref()
        .is_some_and(|arg| arg == "--help" || arg == "-h")
    {
        println!("Usage: pyib [script.py [output_executable]]\n       pyib --jit script.py [script_args...]");
        return Ok(0);
    }
    let use_jit = first.as_deref().is_some_and(|arg| arg == "--jit");

    let script_path = match if use_jit {
        Some(args.next().ok_or_else(|| {
            io::Error::new(
                io::ErrorKind::InvalidInput,
                "Usage: pyib --jit script.py [script_args...]",
            )
        })?)
    } else {
        first
    } {
        Some(path) => PathBuf::from(path),
        None => {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                "Usage: pyib [script.py [output_executable]]",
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
    telemetry::metadata(serde_json::json!({"frontend": if source.is_some() {"source"} else {"bytecode"},
        "requested_frontend": format!("{frontend_choice:?}"), "fallback_reason":fallback, "units":code_units.len()}));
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
    )
    .map_err(|msg| {
        io::Error::new(
            io::ErrorKind::InvalidData,
            if source.is_some() {
                format!("{}:1:1: source lowering failed: {msg}", script_path.display())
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
    compiled
        .module()
        .print_to_file(&ir_path)
        .map_err(|err| err.to_string())?;
    let runtime = compiled.runtime();
    // Release LLVM before spawning clang; the executable backend only needs
    // the emitted file and the artifact's runtime linkage from this point.
    drop(compiled);
    drop(context);
    build_executable(&ir_path, &output_path, runtime)?;
    telemetry::report();

    println!("Generated LLVM IR: {}", ir_path.display());
    println!("Generated executable: {}", output_path.display());
    Ok(0)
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

/// The clang that links a compiled program.
///
/// Not a bare `clang`, because the emitter writes textual IR at *inkwell's*
/// LLVM version and an older clang rejects syntax it has never seen -- Apple's
/// clang could not parse the `icmp samesign` this LLVM emits, and the failure
/// reads as a broken program rather than as a toolchain mismatch. `build.rs`
/// already found a clang on that exact LLVM for the runtime bitcode, so this
/// reuses its answer.
///
/// `PYIB_CLANG` overrides, for a cross-compile or a machine whose matching
/// clang moved after the build. Falling back to `clang` keeps a build that
/// found none working exactly as it did before: that build also emits no
/// bitcode, so the archive path and whatever clang is on PATH are what it had
/// anyway.
fn link_clang() -> String {
    if let Ok(explicit) = std::env::var("PYIB_CLANG") {
        return explicit;
    }
    option_env!("PYIB_BUILD_CLANG").unwrap_or("clang").to_owned()
}

fn build_executable(
    ir_path: &Path,
    output_path: &Path,
    runtime: runtime::Linkage,
) -> Result<(), Box<dyn Error>> {
    let _timer = telemetry::Span::new("aot_link");
    // When the runtime went in as bitcode the IR already contains it, and
    // putting the archive on the command line as well would offer the linker a
    // second, external copy of every definition the module now holds.
    //
    // Otherwise the generated module declares the runtime's functions and string
    // table as externals, and this archive is where they resolve. It comes after
    // the IR because static archives are searched in order.
    let runtime_archive = match runtime {
        runtime::Linkage::Bitcode => None,
        runtime::Linkage::Archive => Some(runtime::archive_path()?),
    };
    // One builder for the whole clang invocation, because `PYIB_PGO=1` needs it
    // twice: once to link the instrumented *training* binary, once for the real
    // one. Everything here derives from the IR, so both links agree by
    // construction.
    let clang = |output: &Path| -> Command {
        let mut command = Command::new(link_clang());
        // The level clang links at, overridable with `PYIB_CLANG_OPT` so it can be
        // moved independently of the module pipeline in `optimize_module_for_output`
        // and the two measured apart. Codon links at `-O3`. Split on whitespace so
        // an override can carry several flags.
        let clang_opt =
            std::env::var("PYIB_CLANG_OPT").unwrap_or_else(|_| "-O2".to_owned());
        for flag in clang_opt.split_whitespace() {
            command.arg(flag);
        }
        // Codegen for the machine the program will run on, not the baseline ISA --
        // the same decision `optimize_module_for_output` makes for the module's own
        // pass pipeline. Auto-vectorization of string scans and container loops is
        // what this buys. The flag's spelling is per architecture: x86 clang
        // rejects `-mcpu=` outright (the error names it unsupported for
        // x86_64-unknown-linux-gnu), while ARM takes `-mcpu`. A cross-compile
        // target can override through `PYIB_CLANG_OPT="-O2 -march=x86-64"` plus
        // a matching second flag if it needs to cancel this one.
        command.arg(if cfg!(any(target_arch = "x86", target_arch = "x86_64")) {
            "-march=native"
        } else {
            "-mcpu=native"
        });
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
        // Tk: only when the program imported `tkinter`. The import set is known
        // before clang runs (`pruning.rs` already decided which modules are compiled
        // in), so the flags are a lookup, not an analysis. A program that never uses
        // tkinter must not link Tcl -- `DESIGN.md#tkinter` and the
        // `otool -L` check there. The IR is the cheapest place to look: a tkinter
        // program calls `pyib_tk_new`/`pyib_label_new` etc.
        if ir_needs_tk(ir_path) {
            if let Some(args) = tcl_link_args() {
                for arg in args {
                    command.arg(arg);
                }
            }
        }
        // Readline: same shape as the Tcl block above. `ir_needs_readline` greps
        // for readline configuration or input, so only those programs pay the
        // link -- and on a machine without the library the stub runtime
        // references no readline symbols, so every other program still links.
        if ir_needs_readline(ir_path) {
            if let Some(args) = readline_link_args() {
                for arg in args {
                    command.arg(arg);
                }
            }
        }
        command.arg("-o").arg(output);
        // math intrinsics (e.g. llvm.floor.f64) lower to libm calls; on macOS and
        // Windows these live in the default system libraries, but ELF targets need
        // libm linked explicitly.
        if !cfg!(any(target_os = "macos", target_os = "windows")) {
            command.arg("-lm");
        }
        if cfg!(target_os = "linux") {
            command.arg("-ldl");
        }
        if cfg!(unix) {
            command.arg("-pthread");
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
        command
    };

    // Profile-guided optimization, opt-in with `PYIB_PGO=1`. Clang's IR-level
    // PGO fits this pipeline exactly: the same `.ll` is linked twice, first
    // with `-fprofile-generate`, and the training run's profile feeds the
    // final link through `-fprofile-use`. Branch-layout decisions and
    // inlining thresholds then come from how the program actually ran rather
    // than from static heuristics -- which is most of what is left on the table
    // now that codegen targets the host CPU.
    //
    // Training runs the *program itself*, no arguments and empty stdin, so the
    // profile describes its real hot paths; a workload-shaped run is the
    // standard way to use PGO and this is that. Two shapes are skipped:
    // tkinter programs (the training run would open windows and block) and,
    // implicitly, anything whose behaviour depends on argv. A failure at any
    // stage degrades to an ordinary build -- usually a missing profile runtime
    // (`libclang-rt-*-dev`) -- rather than failing the compile.
    //
    // `-fprofile-generate`, not `-fprofile-instr-generate`. The two names are a
    // letter apart and only one of them works here: `-fprofile-instr-*` is
    // clang's *frontend* instrumenter and counts from the AST, and the input on
    // this command line is `-x ir`. There is no AST. It instruments nothing and
    // writes a header-only profile with `Total functions: 0` in it -- and
    // because a file does get written, `train_profile`'s "no profile was
    // written" check passes, the final link gets a profile flag, and there is
    // nothing to apply. This code passed the frontend flags for exactly that
    // reason: everything it checks succeeded. DESIGN.md#performance finding 22 has the
    // measurement, both directions: 0 functions against 492 on one module, and
    // -- with a profile that is not empty -- a geometric mean of 1.112x over
    // the benchmark corpus, best 1.713x, at roughly triple the compile time.
    //
    // Filled by the training run when `PYIB_PGO=1`; `Some` adds
    // `-fprofile-use` to the final link.
    let mut pgo_profile: Option<PathBuf> = None;
    if std::env::var("PYIB_PGO").is_ok_and(|value| value == "1") && !ir_needs_tk(ir_path) {
        match train_profile(&clang, output_path) {
            Ok(profile) => {
                // Only the final link reads the profile; the flag is what turns
                // instrumentation off and interpretation on.
                pgo_profile = Some(profile);
            }
            Err(err) => {
                eprintln!("pyib: PGO skipped ({err}); linking without a profile");
            }
        }
    }
    let mut command = clang(output_path);
    if let Some(profile) = &pgo_profile {
        command.arg(format!(
            "-fprofile-use={}",
            profile.display()
        ));
    }
    // Captured rather than inherited: the error below is the only thing a
    // caller sees, and "clang failed" without clang's own diagnosis has cost
    // an hour of guessing at every link-level surprise -- an unknown -mcpu,
    // a missing profile runtime, a linker that rejects one of the section
    // flags. The last lines are what name the cause.
    let output = command
        .stderr(Stdio::piped())
        .output()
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

    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        let tail: Vec<&str> = stderr.lines().rev().take(6).collect();
        let mut detail = tail.into_iter().rev().collect::<Vec<_>>().join("\n");
        if detail.is_empty() {
            detail = "(clang wrote nothing to stderr)".to_owned();
        }
        return Err(io::Error::other(format!(
            "clang failed while producing {}:\n{detail}",
            output_path.display()
        ))
        .into());
    }

    // The profile served its purpose; the binary is standalone.
    if let Some(profile) = &pgo_profile {
        let _ = fs::remove_file(profile);
    }

    Ok(())
}

/// How long the training run may take before it is killed and PGO abandoned.
/// The benchmark corpus tops out around twenty seconds under CPython; twice
/// that is generous, and a hung program must not hang the compile.
const TRAIN_TIMEOUT: u64 = 120;

/// Link an instrumented copy of the program, run it, merge its profile, and
/// return the profdata path. Every failure is soft: the caller links without
/// PGO rather than failing the compile.
///
/// The training binary and raw profile are deleted on both paths; the merged
/// profile is deleted by the caller once the final link is done -- or leaked,
/// when that link fails, which keeps it available for a manual retry.
fn train_profile(
    clang: &dyn Fn(&Path) -> Command,
    output_path: &Path,
) -> Result<PathBuf, String> {
    let train_binary = sibling_path(output_path, "pgo_train");
    let profraw = sibling_path(output_path, "pgo.profraw");
    let profdata = sibling_path(output_path, "profdata");

    let result = (|| {
        // 1. Instrumented link.
        let mut build = clang(&train_binary);
        build.arg("-fprofile-generate").stderr(Stdio::piped());
        let built = build.output().map_err(|err| err.to_string())?;
        if !built.status.success() {
            let stderr = String::from_utf8_lossy(&built.stderr);
            let tail: Vec<&str> = stderr.lines().rev().take(4).collect();
            return Err(format!(
                "instrumented link failed: {}",
                tail.into_iter().rev().collect::<Vec<_>>().join(" | ")
            ));
        }

        // 2. Run it. No arguments, empty stdin, output discarded: only the
        // counters matter.
        let mut run = Command::new(&train_binary);
        run.env("LLVM_PROFILE_FILE", &profraw)
            .stdin(Stdio::null())
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            // The program may read files relative to where it sits, as the test
            // corpus's own runs do.
            .current_dir(train_binary.parent().unwrap_or(Path::new(".")));
        let mut child = run.spawn().map_err(|err| format!("training run: {err}"))?;
        match wait_up_to(&mut child, TRAIN_TIMEOUT) {
            Some(status) if status.success() => {}
            Some(_) => return Err("training run exited non-zero".to_owned()),
            None => {
                let _ = child.kill();
                let _ = child.wait();
                return Err(format!(
                    "training run exceeded {TRAIN_TIMEOUT}s and was killed"
                ));
            }
        }
        if !profraw.exists() {
            return Err("no profile was written".to_owned());
        }

        // 3. Merge. `llvm-profdata` ships with clang; the CI puts LLVM's bin
        // directory on PATH for exactly this kind of companion tool.
        let merge = Command::new("llvm-profdata")
            .args(["merge", "-o"])
            .arg(&profdata)
            .arg(&profraw)
            .status()
            .map_err(|_| "llvm-profdata not found in PATH".to_owned())?;
        if !merge.success() {
            return Err("llvm-profdata merge failed".to_owned());
        }
        Ok(profdata)
    })();

    let _ = fs::remove_file(&train_binary);
    let _ = fs::remove_file(&profraw);
    result
}

/// `<stem>.<tag>` beside `path`, whatever the platform's extension rules are.
fn sibling_path(path: &Path, tag: &str) -> PathBuf {
    let mut name = path.file_name().unwrap_or_default().to_os_string();
    name.push(format!(".{tag}"));
    path.with_file_name(name)
}

/// `Some(exit)` when the child finished inside the budget, `None` on timeout.
/// `std` has no wait-with-timeout, so this polls.
fn wait_up_to(child: &mut Child, seconds: u64) -> Option<ExitStatus> {
    let deadline = Instant::now() + Duration::from_secs(seconds);
    loop {
        if let Ok(Some(status)) = child.try_wait() {
            return Some(status);
        }
        if Instant::now() >= deadline {
            return None;
        }
        thread::sleep(Duration::from_millis(50));
    }
}

/// Whether the emitted module refers to Tcl or Tk at all.
///
/// The question the *linker* is about to ask, asked the same way: does anything
/// in this module name a `Tcl_`/`Tk_` symbol. It used to be a list of pyib's own
/// entry points -- `pyib_tk_new`, `pyib_label_new` and so on -- and that list
/// reads the wrong artefact: the `.ll` is written after optimisation, and a
/// small enough program has those calls *inlined away*. `import tkinter; tk.Tk()`
/// is exactly small enough, so it compiled and then failed to link with
/// `undefined reference to Tcl_CreateInterp`.
///
/// The library's own symbols cannot be inlined away, because there is no body
/// for them here to inline -- they are what the module declares and the linker
/// resolves. A program that never touches tkinter names none of them and still
/// links without Tcl, which is the property `DESIGN.md#tkinter: Paying the cost` is
/// about -- and that file's own check, `ldd` over a compiled `hello.py`, is what
/// says so.
///
/// **That is true of the bitcode link and false of the archive link**, which is
/// the other half and was missing. When the runtime is linked as bitcode, its
/// `tcl.c` is merged into this module and its calls to `Tcl_NewStringObj` and
/// friends are right there to be found. When it is linked as an *archive* --
/// which is what a `PYIB_SANITIZE=1` build does, for the reason build.rs
/// records -- `tcl.c` stays on the far side of the linker: the module names
/// `@pyib_var_set`, the archive's `tcl.o` names `Tcl_SetVar2Ex`, and nothing in
/// the `.ll` says `Tcl_` at all. So the flags were dropped and the link failed
/// on exactly the symbols `tcl.o` needed.
///
/// Both are covered by asking both questions. In the archive build pyib's own
/// entry points *cannot* be inlined away -- they are external there, which is
/// the whole difference -- so naming one is a reliable signal precisely where
/// the `Tcl_` grep goes blind, and the two blind spots do not overlap.
fn ir_needs_tk(ir_path: &Path) -> bool {
    let Ok(text) = fs::read_to_string(ir_path) else {
        return false;
    };
    if text.contains("@Tcl_") || text.contains("@Tk_") {
        return true;
    }
    let defined = tcl_runtime_symbols();
    // One pass over the module's `@name` references rather than a search per
    // entry point: there are 130-odd of them and the `.ll` can be megabytes.
    text.split("@").skip(1).any(|rest| {
        let name: &str = rest
            .split(|c: char| !(c.is_alphanumeric() || c == '_'))
            .next()
            .unwrap_or("");
        !name.is_empty() && defined.contains(name)
    })
}

/// The `pyib_*` functions `runtime/tcl.c` defines.
///
/// Read out of the file itself rather than written down here. A hand-kept list
/// is what this check used to be, and the note above is about how it went
/// wrong; a list that is *derived* cannot drift from the file it describes, so
/// a widget added to `tcl.c` is covered without anyone remembering this.
///
/// A definition starts at column 0 and has its name immediately before the
/// `(`; a call is indented, and a declaration ends in `;` before any body. That
/// is enough to tell them apart in this file, and a name matched too eagerly
/// would only ever link Tcl into a program that did not need it -- the failure
/// direction that is a bigger binary rather than a broken one.
fn tcl_runtime_symbols() -> &'static std::collections::HashSet<&'static str> {
    static SYMBOLS: std::sync::OnceLock<std::collections::HashSet<&'static str>> =
        std::sync::OnceLock::new();
    SYMBOLS.get_or_init(|| {
        const TCL_C: &str = include_str!("../runtime/tcl.c");
        let mut names = std::collections::HashSet::new();
        for line in TCL_C.lines() {
            if line.starts_with(|c: char| c.is_whitespace()) {
                continue;
            }
            let Some(open) = line.find('(') else { continue };
            let head = &line[..open];
            let name = head
                .rsplit(|c: char| !(c.is_alphanumeric() || c == '_'))
                .next()
                .unwrap_or("");
            if name.starts_with("pyib_") {
                names.insert(name);
            }
        }
        names
    })
}

fn tcl_link_args() -> Option<Vec<String>> {
    let mut args = Vec::new();
    // Prefer pkg-config for the link search path, then brew prefix.
    if let Ok(out) = Command::new("pkg-config")
        .args(["--libs-only-L", "tcl", "tk"])
        .output()
    {
        if out.status.success() {
            for tok in String::from_utf8_lossy(&out.stdout).split_whitespace() {
                if let Some(dir) = tok.strip_prefix("-L") {
                    args.push("-L".to_owned());
                    args.push(dir.to_owned());
                }
            }
        }
    }
    if let Ok(out) = Command::new("brew").args(["--prefix", "tcl-tk"]).output() {
        if out.status.success() {
            let prefix = String::from_utf8_lossy(&out.stdout).trim().to_owned();
            let lib = format!("{prefix}/lib");
            if Path::new(&lib).exists() && !args.contains(&lib) {
                args.push("-L".to_owned());
                args.push(lib);
            }
        }
    }
    // The libraries themselves, exactly as `tk_bridge_probe.c` links them.
    // If the headers were not found at pyib build time the runtime is a stub
    // and the program will trap at `Tk()` with a message naming the build
    // reason; linking against Tcl then is optional and this still succeeds
    // because the stub references no Tcl symbols. The `DESIGN.md#tkinter` fallback.
    // Probe whether Tcl is available on this machine at all -- without it the
    // link would fail with "library not found" rather than the nicer build-time
    // trap. If nothing was found above, do not add the libs.
    let has_tcl = args.iter().any(|a| a.contains("tcl-tk"))
        || Command::new("pkg-config")
            .args(["--exists", "tcl"])
            .output()
            .is_ok_and(|o| o.status.success())
        || Path::new("/opt/homebrew/opt/tcl-tk/lib/libtcl8.6.dylib").exists();
    if !has_tcl {
        return None;
    }
    args.push("-ltcl8.6".to_owned());
    args.push("-ltk8.6".to_owned());
    Some(args)
}

/// Both readline configuration and `input()` need the library when available.
/// Runtime bitcode can inline `pyib_input`, leaving a direct `readline` call.
fn ir_needs_readline(ir_path: &Path) -> bool {
    let Ok(text) = fs::read_to_string(ir_path) else {
        return false;
    };
    text.contains("pyib_rl_") || text.contains("pyib_input") || text.contains("@readline(")
}

/// The `-L`/`-l` pair for readline, mirroring what `build.rs` probed -- the
/// same facts arrive here as the `pyib_readline*` cfgs it prints. Homebrew
/// needs the explicit search path; system installs need neither, and libedit
/// links as `-ledit`.
fn readline_link_args() -> Option<Vec<String>> {
    if !cfg!(pyib_readline) {
        return None;
    }
    let mut args = Vec::new();
    if let Ok(out) = Command::new("pkg-config")
        .args(["--libs-only-L", "readline"])
        .output()
    {
        if out.status.success() {
            for tok in String::from_utf8_lossy(&out.stdout).split_whitespace() {
                if let Some(dir) = tok.strip_prefix("-L") {
                    args.push("-L".to_owned());
                    args.push(dir.to_owned());
                }
            }
        }
    }
    for prefix in ["/opt/homebrew/opt/readline", "/usr/local/opt/readline"] {
        let lib = format!("{prefix}/lib");
        if Path::new(&lib).exists() && !args.contains(&lib) {
            args.push("-L".to_owned());
            args.push(lib);
        }
    }
    if cfg!(pyib_readline_editline) {
        args.push("-ledit".to_owned());
    } else {
        args.push("-lreadline".to_owned());
    }
    Some(args)
}
