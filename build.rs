// Compile the C runtime, twice, into two forms.
//
// `cc` both writes `libpyib_rt.a` into OUT_DIR -- where `src/runtime.rs` embeds
// it with `include_bytes!` so a compiled program can link it -- and links it
// into pyib itself. That second part is what lets the `extern "C"` block in
// `src/runtime_api.rs` resolve, so a function named in the API table but
// missing from `runtime/` fails `cargo build` instead of surviving until some
// program happens to call it.
//
// The second form is LLVM bitcode, which the emitter links *into* the generated
// module rather than alongside it. That is what buys inlining across the
// boundary and per-function dead stripping, neither of which an archive can
// give: see `link_runtime_bitcode` in `src/compiler/entry.rs`. It is optional,
// because producing it needs a clang whose LLVM version matches the one inkwell
// is built against -- bitcode is not readable by an older LLVM. When no such
// clang is found the build still succeeds and the compiler falls back to the
// archive.

use std::path::{Path, PathBuf};
use std::process::Command;

/// The LLVM inkwell links against, from the feature that is enabled. Bitcode
/// this build emits has to be readable by *that* LLVM, not by whatever clang
/// happens to be first on PATH.
const INKWELL_LLVM_MAJOR: &str = "18";

const RUNTIME_SOURCES: &[&str] = &[
    "runtime/pool.c",
    "runtime/strings.c",
    "runtime/print.c",
    "runtime/equal.c",
    "runtime/trap.c",
    "runtime/containers.c",
    "runtime/regions.c",
];

fn main() {
    println!("cargo:rerun-if-changed=runtime");
    println!("cargo:rerun-if-env-changed=PYIB_RT_CLANG");

    let mut build = cc::Build::new();
    build
        .include("runtime")
        .opt_level(2)
        .warnings(true)
        // Give the linker per-function granularity to drop what a program does
        // not call. Without this the archive's unit of inclusion is the whole
        // object file, so any program touching one string carries all of
        // strings.c -- and the runtime is only going to grow. `main.rs` passes
        // the matching --gc-sections; each half is inert without the other.
        // The bitcode path does not need either: it dead-strips in the
        // optimizer, before any of this reaches a linker.
        .flag_if_supported("-ffunction-sections")
        .flag_if_supported("-fdata-sections");
    for source in RUNTIME_SOURCES {
        build.file(source);
    }
    build.compile("pyib_rt");

    emit_bitcode();
}

/// Compile each runtime source to `<name>.bc` in OUT_DIR. Sets
/// `cargo:rustc-cfg=pyib_bitcode` when it succeeds, which is what
/// `src/runtime.rs` keys the embedding on.
fn emit_bitcode() {
    let out_dir = PathBuf::from(std::env::var_os("OUT_DIR").expect("OUT_DIR is set by cargo"));
    println!("cargo::rustc-check-cfg=cfg(pyib_bitcode)");

    let Some(clang) = matching_clang() else {
        println!(
            "cargo:warning=no clang matching LLVM {INKWELL_LLVM_MAJOR} found; \
             building without runtime bitcode (set PYIB_RT_CLANG to override). \
             Compiled programs will link the runtime as an archive instead, which \
             costs cross-module inlining."
        );
        return;
    };

    for source in RUNTIME_SOURCES {
        let stem = Path::new(source)
            .file_stem()
            .expect("runtime source has a file name");
        let output = out_dir.join(stem).with_extension("bc");
        let status = Command::new(&clang)
            .args(["-O2", "-emit-llvm", "-c", "-Iruntime", source, "-o"])
            .arg(&output)
            .status();
        match status {
            Ok(status) if status.success() => {}
            other => {
                println!("cargo:warning=bitcode build of {source} failed ({other:?}); falling back to the archive");
                return;
            }
        }
    }

    println!("cargo:rustc-cfg=pyib_bitcode");
}

/// A clang whose LLVM major version matches inkwell's, or `None`.
///
/// Tried in order: `$PYIB_RT_CLANG`, the `clang` beside `llvm-config` (which is
/// how llvm-sys found the LLVM inkwell is linked against), then `clang-<major>`.
/// Each candidate is version-checked rather than trusted by name, because a
/// wrong answer here is not a build failure -- it is bitcode the compiler cannot
/// parse, discovered much later.
fn matching_clang() -> Option<PathBuf> {
    let mut candidates: Vec<PathBuf> = Vec::new();
    if let Some(explicit) = std::env::var_os("PYIB_RT_CLANG") {
        candidates.push(PathBuf::from(explicit));
    }
    if let Ok(output) = Command::new("llvm-config").arg("--bindir").output() {
        if output.status.success() {
            let bindir = String::from_utf8_lossy(&output.stdout).trim().to_owned();
            candidates.push(Path::new(&bindir).join("clang"));
        }
    }
    candidates.push(PathBuf::from(format!("clang-{INKWELL_LLVM_MAJOR}")));

    candidates.into_iter().find(|candidate| {
        Command::new(candidate)
            .arg("--version")
            .output()
            .is_ok_and(|output| {
                output.status.success()
                    && String::from_utf8_lossy(&output.stdout)
                        .lines()
                        .next()
                        .and_then(|line| line.split("version ").nth(1))
                        .and_then(|version| version.split('.').next())
                        .is_some_and(|major| major == INKWELL_LLVM_MAJOR)
            })
    })
}
