//! AOT linking consumes emitted IR plus typed metadata from the LLVM artifact.
//! Resolve toolchain and optional-library flags once, then reuse the same plan
//! for ordinary links, PGO instrumentation, and the final profile-guided link.

use crate::{backend::LinkRequirements, runtime, telemetry};
use std::env;
use std::error::Error;
use std::ffi::OsString;
use std::fs;
use std::io;
use std::path::{Path, PathBuf};
use std::process::{Child, Command, ExitStatus, Stdio};
use std::thread;
use std::time::{Duration, Instant};

struct LinkPlan {
    clang: OsString,
    args: Vec<OsString>,
}

impl LinkPlan {
    fn new(
        ir_path: &Path,
        runtime: runtime::Linkage,
        needs: LinkRequirements,
        codegen_only: bool,
    ) -> Result<Self, Box<dyn Error>> {
        // Use the clang matching the LLVM that emitted this IR, not Apple's
        // potentially older clang. Preserve the explicit cross-toolchain override.
        let clang = env::var_os("PYIB_CLANG")
            .unwrap_or_else(|| option_env!("PYIB_BUILD_CLANG").unwrap_or("clang").into());
        let mut command = Command::new(&clang);
        let opt = env::var("PYIB_CLANG_OPT").unwrap_or_else(|_| "-O2".to_owned());
        command.args(opt.split_whitespace());
        // The module arrives optimized: pyib's own pipeline ran at O2 with the
        // host target machine (compiler/entry.rs). `-O2` still sets the code
        // generation level; this stops clang running the whole optimization
        // pipeline over it a second time, which was a third of an executable
        // build. See `codegen_only` in `build_executable`.
        if codegen_only {
            command.args(["-Xclang", "-disable-llvm-optzns"]);
        }
        command.arg(if cfg!(any(target_arch = "x86", target_arch = "x86_64")) {
            "-march=native"
        } else {
            "-mcpu=native"
        });
        #[cfg(target_os = "macos")]
        if let Some(sdk) = macos_sdk_path() {
            command.arg("-isysroot").arg(sdk);
        }
        #[cfg(pyib_sanitize)]
        command.args([
            "-fsanitize=address,undefined",
            "-fno-omit-frame-pointer",
            "-fno-sanitize-recover=all",
        ]);
        command
            .args([
                "-ffunction-sections",
                "-fdata-sections",
                "-Wno-override-module",
                "-x",
                "ir",
            ])
            .arg(ir_path);
        if let Some(spec) = env::var_os("PYIB_CAPI_MODULES") {
            if runtime != runtime::Linkage::Archive {
                return Err("C extension objects require archive runtime linkage".into());
            }
            let modules: std::collections::BTreeMap<String, PathBuf> =
                serde_json::from_str(spec.to_str().ok_or("PYIB_CAPI_MODULES must be UTF-8 JSON")?)
                    .map_err(|err| format!("PYIB_CAPI_MODULES must be a JSON object mapping module names to C source/object paths: {err}"))?;
            let mut registration = String::from("#include <Python.h>\n#include <stdlib.h>\n");
            for (name, path) in &modules {
                if !valid_c_module_name(name) {
                    return Err(format!(
                        "invalid C extension module name: {name:?}; use an ASCII identifier"
                    )
                    .into());
                }
                if !path.is_file() {
                    return Err(format!(
                        "C extension source/object does not exist: {}",
                        path.display()
                    )
                    .into());
                }
                registration.push_str(&format!("extern PyObject *PyInit_{name}(void);\n"));
            }
            registration.push_str(
                "__attribute__((constructor)) static void pyib_register_c_extensions(void) {\n",
            );
            for name in modules.keys() {
                registration.push_str(&format!("if (PyImport_AppendInittab(\"{name}\", PyInit_{name}) < 0) {{ PyErr_Print(); exit(1); }}\n"));
            }
            registration.push_str("}\n");
            command
                .args(["-x", "none", "-I"])
                .arg(runtime::capi_include_path()?);
            command.arg("-I").arg(runtime::capi_include_path()?.join("numpy-source"));
            command.arg(runtime::materialize(
                registration.as_bytes(),
                "capi-register",
                "c",
            )?);
            for path in modules.values() {
                command.arg(fs::canonicalize(path)?);
            }
        }
        if runtime == runtime::Linkage::Archive || needs.native_sort || needs.sqlite {
            // -x is sticky. Bitcode programs only extract the table-free
            // native SIMD / sqlite3 members; their ordinary C runtime stays in the IR.
            command.args(["-x", "none"]).arg(runtime::archive_path()?);
        }
        if needs.tk {
            if let Some(args) = tcl_link_args() {
                command.args(args);
            }
        }
        if needs.readline {
            if let Some(args) = readline_link_args() {
                command.args(args);
            }
        }
        if needs.ssl {
            if let Some(args) = ssl_link_args() {
                command.args(args);
            }
        }
        if !cfg!(any(target_os = "macos", target_os = "windows")) {
            command.arg("-lm");
        }
        if cfg!(target_os = "linux") {
            command.arg("-ldl");
        }
        if cfg!(unix) {
            command.arg("-pthread");
        }
        if cfg!(target_os = "macos") {
            command.arg("-Wl,-dead_strip");
        } else if !cfg!(target_os = "windows") {
            command.arg("-Wl,--gc-sections");
        }
        Ok(Self {
            clang,
            args: command.get_args().map(OsString::from).collect(),
        })
    }

    fn command(&self, output: &Path) -> Command {
        let mut command = Command::new(&self.clang);
        command.args(&self.args).arg("-o").arg(output);
        command
    }
}

fn valid_c_module_name(name: &str) -> bool {
    let mut chars = name.bytes();
    chars
        .next()
        .is_some_and(|c| c.is_ascii_alphabetic() || c == b'_')
        && chars.all(|c| c.is_ascii_alphanumeric() || c == b'_')
}

pub(crate) fn build_executable(
    ir_path: &Path,
    output_path: &Path,
    runtime: runtime::Linkage,
    needs: LinkRequirements,
) -> Result<(), Box<dyn Error>> {
    let _timer = telemetry::Span::new("aot_link");
    // Training can execute arbitrary program code. Keep PGO opt-in and never
    // train a Tk program, whose GUI could block waiting for user interaction.
    let pgo = env::var("PYIB_PGO").is_ok_and(|v| v == "1") && !needs.tk;
    // clang skips its optimization pipeline unless something needs it: PGO
    // and the sanitizers instrument in that pipeline, `PYIB_NO_OPT` keeps
    // its old meaning (pyib's pipeline off, clang's on), and an explicit
    // `PYIB_CLANG_OPT` asks for clang's.
    let codegen_only = !pgo
        && !cfg!(pyib_sanitize)
        && env::var_os("PYIB_NO_OPT").is_none()
        && env::var_os("PYIB_CLANG_OPT").is_none();
    let plan = LinkPlan::new(ir_path, runtime, needs, codegen_only)?;
    let pgo_profile = if pgo {
        match train_profile(&plan, output_path) {
            Ok(profile) => Some(profile),
            Err(err) => {
                eprintln!("pyib: PGO skipped ({err}); linking without a profile");
                None
            }
        }
    } else {
        None
    };
    let mut command = plan.command(output_path);
    if let Some(profile) = &pgo_profile {
        command.arg(format!("-fprofile-use={}", profile.display()));
    }
    let output = command.stderr(Stdio::piped()).output().map_err(|err| {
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
        let tail: Vec<_> = stderr.lines().rev().take(6).collect();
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
    // Retain a profile on final-link failure so a manual retry can inspect it.
    if let Some(profile) = &pgo_profile {
        let _ = fs::remove_file(profile);
    }
    Ok(())
}

#[cfg(target_os = "macos")]
fn macos_sdk_path() -> Option<String> {
    let output = Command::new("xcrun")
        .args(["--show-sdk-path"])
        .output()
        .ok()?;
    if !output.status.success() {
        return None;
    }
    let sdk = String::from_utf8_lossy(&output.stdout).trim().to_owned();
    (!sdk.is_empty()).then_some(sdk)
}

const TRAIN_TIMEOUT: u64 = 120;

fn train_profile(plan: &LinkPlan, output_path: &Path) -> Result<PathBuf, String> {
    let train_binary = sibling_path(output_path, "pgo_train");
    let profraw = sibling_path(output_path, "pgo.profraw");
    let profdata = sibling_path(output_path, "profdata");
    let result = (|| {
        // IR-level instrumentation is essential: -fprofile-instr-generate is
        // frontend instrumentation and silently records no functions for -x ir.
        let built = plan
            .command(&train_binary)
            .arg("-fprofile-generate")
            .stderr(Stdio::piped())
            .output()
            .map_err(|err| err.to_string())?;
        if !built.status.success() {
            let stderr = String::from_utf8_lossy(&built.stderr);
            let tail: Vec<_> = stderr.lines().rev().take(4).collect();
            return Err(format!(
                "instrumented link failed: {}",
                tail.into_iter().rev().collect::<Vec<_>>().join(" | ")
            ));
        }
        let mut child = Command::new(&train_binary)
            .env("LLVM_PROFILE_FILE", &profraw)
            .stdin(Stdio::null())
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .current_dir(train_binary.parent().unwrap_or(Path::new(".")))
            .spawn()
            .map_err(|err| format!("training run: {err}"))?;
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

fn sibling_path(path: &Path, tag: &str) -> PathBuf {
    let mut name = path.file_name().unwrap_or_default().to_os_string();
    name.push(format!(".{tag}"));
    path.with_file_name(name)
}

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

fn tcl_link_args() -> Option<Vec<String>> {
    let mut args = Vec::new();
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
    // Finding a Homebrew library is only useful if the linker also receives
    // its directory. Package tools may be absent from a compiled program's
    // launch environment even when the dylibs used at build time still exist.
    for prefix in ["/opt/homebrew/opt/tcl-tk", "/usr/local/opt/tcl-tk"] {
        let lib = format!("{prefix}/lib");
        if Path::new(&format!("{lib}/libtcl8.6.dylib")).is_file()
            && Path::new(&format!("{lib}/libtk8.6.dylib")).is_file()
            && !args.contains(&lib)
        {
            args.push("-L".to_owned());
            args.push(lib);
        }
    }
    let has_tcl = args.iter().any(|a| a.contains("tcl-tk"))
        || Command::new("pkg-config")
            .args(["--exists", "tcl"])
            .output()
            .is_ok_and(|o| o.status.success());
    if !has_tcl {
        return None;
    }
    args.push("-ltcl8.6".to_owned());
    args.push("-ltk8.6".to_owned());
    Some(args)
}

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
    args.push(
        if cfg!(pyib_readline_editline) {
            "-ledit"
        } else {
            "-lreadline"
        }
        .to_owned(),
    );
    Some(args)
}

fn ssl_link_args() -> Option<Vec<String>> {
    if !cfg!(pyib_openssl) {
        return None;
    }
    let mut args = Vec::new();
    if let Ok(out) = Command::new("pkg-config")
        .args(["--libs-only-L", "openssl"])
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
    for prefix in ["/opt/homebrew/opt/openssl@3", "/usr/local/opt/openssl@3"] {
        let lib = format!("{prefix}/lib");
        if Path::new(&lib).exists() && !args.contains(&lib) {
            args.push("-L".to_owned());
            args.push(lib);
        }
    }
    args.push("-lssl".to_owned());
    args.push("-lcrypto".to_owned());
    Some(args)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn repeated_links_reuse_flags_without_sharing_output_paths() {
        let plan = LinkPlan {
            clang: "clang with spaces".into(),
            args: vec![
                "-O2".into(),
                "-x".into(),
                "ir".into(),
                "input with spaces.ll".into(),
            ],
        };
        for path in ["program.pgo_train", "program"] {
            let mut command = plan.command(Path::new(path));
            command.arg("-fprofile-generate");
            assert_eq!(command.get_program(), "clang with spaces");
            let args: Vec<_> = command.get_args().map(OsString::from).collect();
            assert_eq!(&args[..plan.args.len()], &plan.args);
            assert_eq!(
                &args[plan.args.len()..],
                &[
                    OsString::from("-o"),
                    path.into(),
                    "-fprofile-generate".into()
                ]
            );
        }
        assert_eq!(plan.args.len(), 4);
    }

    #[test]
    fn bitcode_only_adds_the_archive_for_native_sort_helpers() {
        let archive = runtime::archive_path().unwrap().into_os_string();
        for native_sort in [false, true] {
            let plan = LinkPlan::new(
                Path::new("program.ll"),
                runtime::Linkage::Bitcode,
                LinkRequirements {
                    native_sort,
                    ..LinkRequirements::default()
                },
                true,
            )
            .unwrap();
            assert_eq!(plan.args.contains(&archive), native_sort);
        }
    }

    #[test]
    fn profile_siblings_preserve_the_output_filename() {
        assert_eq!(
            sibling_path(Path::new("dir/a.out"), "profdata"),
            Path::new("dir/a.out.profdata")
        );
    }
}
