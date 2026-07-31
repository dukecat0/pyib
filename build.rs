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
        .include("runtime")
        .opt_level(2)
        .warnings(true)
        .compile("pyib_rt");
}
