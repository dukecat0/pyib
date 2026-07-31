// Compile the C runtime into `libpyib_rt.a`.
//
// `cc` both writes the archive into OUT_DIR -- where `src/runtime.rs` embeds it
// with `include_bytes!` so a compiled program can link it -- and links it into
// pyib itself. That second part is what lets the `extern "C"` block in
// `src/runtime_api.rs` resolve, so a function named in the API table but
// missing from `runtime/` fails `cargo build` instead of surviving until some
// program happens to call it.
fn main() {
    println!("cargo:rerun-if-changed=runtime");

    cc::Build::new()
        .file("runtime/strings.c")
        .file("runtime/print.c")
        .file("runtime/equal.c")
        .include("runtime")
        .opt_level(2)
        .warnings(true)
        // Give the linker per-function granularity to drop what a program does
        // not call. Without this the archive's unit of inclusion is the whole
        // object file, so any program touching one string carries all of
        // strings.c -- and the runtime is only going to grow. `main.rs` passes
        // the matching --gc-sections; each half is inert without the other.
        .flag_if_supported("-ffunction-sections")
        .flag_if_supported("-fdata-sections")
        .compile("pyib_rt");
}
