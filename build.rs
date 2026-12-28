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

/// C expands this catalog into opcodes, dtype rules and scalar kernels; Rust
/// only needs its names and opcode-specialized call adapters. Keeping these
/// together prevents a new public name from silently calling the wrong kernel.
fn generate_numpy_unary_api() {
    let source = std::fs::read_to_string("runtime/numpy/numpy_unary.def").expect("NumPy ufunc catalog");
    let mut symbols = std::collections::HashMap::new();
    let mut names = std::collections::HashSet::new();
    let mut constants = String::new();
    let mut members = String::new();
    for line in source.lines().map(str::trim) {
        let (name, symbol) = if let Some(body) = line.strip_prefix("NUMPY_UNARY_OP(") {
            let fields: Vec<_> = body.splitn(5, ',').map(str::trim).collect();
            assert_eq!(fields.len(), 5, "invalid NumPy ufunc row: {line}");
            let symbol = fields[0];
            let opcode: u64 = fields[1].parse().expect("NumPy opcode must be an integer");
            assert_eq!(
                opcode,
                symbols.len() as u64,
                "NumPy opcodes must be contiguous and ordered"
            );
            assert!(
                symbols.insert(symbol, opcode).is_none(),
                "duplicate NumPy opcode symbol"
            );
            constants.push_str(&format!("const UNARY_{symbol}: u64 = {opcode};\n"));
            (fields[2], symbol)
        } else if let Some(body) = line.strip_prefix("NUMPY_UNARY_ALIAS(") {
            let fields: Vec<_> = body
                .trim_end_matches(')')
                .split(',')
                .map(str::trim)
                .collect();
            assert_eq!(fields.len(), 2, "invalid NumPy alias row");
            assert!(
                symbols.contains_key(fields[1]),
                "NumPy alias needs an existing opcode"
            );
            (fields[0], fields[1])
        } else {
            continue;
        };
        assert!(
            name.bytes()
                .all(|b| b.is_ascii_lowercase() || b == b'_' || b.is_ascii_digit()),
            "invalid NumPy public name"
        );
        assert!(names.insert(name), "duplicate NumPy public name");
        members.push_str(&format!(
            "UnaryUfunc {{ name: \"{name}\", emit: emit_np_unary::<UNARY_{symbol}> }},\n"
        ));
    }
    assert!(!symbols.is_empty(), "empty NumPy ufunc catalog");
    let path =
        PathBuf::from(std::env::var_os("OUT_DIR").expect("OUT_DIR")).join("numpy_unary_api.rs");
    std::fs::write(
        path,
        format!("{constants}\nconst UNARY_UFUNCS: &[UnaryUfunc] = &[\n{members}];\n"),
    )
    .expect("write NumPy ufunc adapters");
}

/// The LLVM inkwell links against, from the feature that is enabled. Bitcode
/// this build emits has to be readable by *that* LLVM, not by whatever clang
/// happens to be first on PATH.
const INKWELL_LLVM_MAJOR: &str = "22";

/// Where llvm-sys was told to find that LLVM, if it was told.
///
/// llvm-sys reads this before it falls back to `llvm-config` on PATH, and the
/// two disagree on any machine with more than one LLVM installed -- Homebrew
/// keeps `llvm@22` keg-only, so `llvm-config` on PATH is whatever plain `llvm`
/// happens to be. Consulting it here is what keeps the clang this build picks
/// on the same LLVM as the one inkwell is linked against; without it the build
/// silently drops to the archive path on exactly the machines that took the
/// trouble to install a matching LLVM.
const LLVM_SYS_PREFIX_VAR: &str = "LLVM_SYS_221_PREFIX";

/// What `PYIB_SANITIZE=1` adds to every compile of the runtime.
///
/// `-fno-sanitize-recover=all` is what makes this usable from a test harness:
/// UBSan's default is to print to stderr and carry on, and a diagnostic that
/// does not change the exit status is one a green suite can hide. Aborting
/// turns every finding into a failed test. (`run_compare.py` compares stderr as
/// well as stdout, so an ASan report fails the run either way -- but the
/// harnesses that only check an exit code would not.)
const SANITIZE_FLAGS: &[&str] = &[
    "-fsanitize=address,undefined",
    "-fno-omit-frame-pointer",
    "-fno-sanitize-recover=all",
];

/// Whether this build instruments the runtime.
///
/// Off by default and deliberately not a cargo feature: it has to reach the
/// `clang` that links a *compiled program* as well as the one that builds the
/// runtime, and `main.rs` reads it as a `cfg` this sets. It also changes every
/// timing in `tests/`, so it must never be what a benchmark is measured under.
fn sanitizing() -> bool {
    std::env::var("PYIB_SANITIZE").is_ok_and(|value| value == "1")
}

const RUNTIME_SOURCES: &[&str] = &[
    // Core runtime
    "runtime/core/bigint.c",
    "runtime/core/builtins.c",
    "runtime/core/collect.c",
    "runtime/core/containers.c",
    "runtime/core/equal.c",
    "runtime/core/format_number.c",
    "runtime/core/pool.c",
    "runtime/core/print.c",
    "runtime/core/protocol.c",
    "runtime/core/regions.c",
    "runtime/core/sandbox.c",
    "runtime/core/sets.c",
    "runtime/core/shortest_float.c",
    "runtime/core/sort.c",
    "runtime/core/strings.c",
    "runtime/core/sync.c",
    "runtime/core/trap.c",
    "runtime/core/unicode_printable.c",
    // CPython C API compatibility layer
    "runtime/capi/capi.c",
    "runtime/capi/capi_args.c",
    "runtime/capi/capi_bridge.c",
    "runtime/capi/capi_buffer.c",
    "runtime/capi/capi_bytes.c",
    "runtime/capi/capi_calls.c",
    "runtime/capi/capi_context.c",
    "runtime/capi/capi_diagnostics.c",
    "runtime/capi/capi_dict.c",
    "runtime/capi/capi_exceptions.c",
    "runtime/capi/capi_format.c",
    "runtime/capi/capi_hash.c",
    "runtime/capi/capi_memory.c",
    "runtime/capi/capi_ndarray.c",
    "runtime/capi/capi_protocol.c",
    "runtime/capi/capi_repr.c",
    "runtime/capi/capi_slice.c",
    "runtime/capi/capi_thread.c",
    "runtime/capi/capi_time.c",
    "runtime/capi/capi_types.c",
    "runtime/capi/capi_unicode.c",
    "runtime/capi/capi_unicode_writer.c",
    // NumPy runtime
    "runtime/numpy/arrays.c",
    "runtime/numpy/array_ops.c",
    "runtime/numpy/array_linalg.c",
    "runtime/numpy/array_select.c",
    "runtime/numpy/array_format.c",
    "runtime/numpy/array_bridge.c",
    "runtime/numpy/numpy_dtype.c",
    "runtime/numpy/numpy_blas.c",
    // Stdlib runtime
    "runtime/stdlib/collections.c",
    "runtime/stdlib/csv.c",
    "runtime/stdlib/files.c",
    "runtime/stdlib/hashlib.c",
    "runtime/stdlib/json.c",
    "runtime/stdlib/os.c",
    "runtime/stdlib/process.c",
    "runtime/stdlib/random.c",
    "runtime/stdlib/readline.c",
    "runtime/stdlib/regex.c",
    "runtime/stdlib/select_rt.c",
    "runtime/stdlib/socket_rt.c",
    "runtime/stdlib/sqlite3_rt.c",
    "runtime/stdlib/ssl_rt.c",
    "runtime/stdlib/stats.c",
    "runtime/stdlib/struct.c",
    "runtime/stdlib/tcl.c",
    "runtime/stdlib/thread_local.c",
    "runtime/stdlib/thread_rt.c",
    "runtime/stdlib/urllib.c",
    "runtime/stdlib/zlib_rt.c",
];

/// The pinned BigInt backend is embedded in both runtime forms. Enumerate the
/// vendored subset in a stable order; the archive and bitcode cannot drift.
fn runtime_sources() -> Vec<String> {
    let mut sources: Vec<_> = RUNTIME_SOURCES.iter().map(|s| (*s).to_owned()).collect();
    let mut integers = Vec::new();
    for entry in std::fs::read_dir("third_party/libtommath").expect("vendored BigInt backend") {
        let path = entry.expect("read BigInt backend entry").path();
        if path.extension().and_then(|s| s.to_str()) == Some("c") {
            integers.push(path.to_str().expect("UTF-8 backend path").to_owned());
        }
    }
    integers.sort();
    assert!(!integers.is_empty(), "missing vendored BigInt sources");
    sources.extend(integers);
    sources
}

/// Where readline's headers live on this machine, if it has them.
///
/// GNU readline is probed first, libedit second -- macOS ships the latter as
/// `editline/readline.h` with a `readline`-compatible API, which is what makes
/// one C source serve both. Homebrew's readline needs an explicit include and
/// lib dir; the system paths need neither.
fn readline_available() -> Option<(&'static str, Option<String>, Option<String>)> {
    // (header flavour, include dir, lib dir)
    const INCLUDES: &[&str] = &[
        "/opt/homebrew/opt/readline/include",
        "/usr/local/opt/readline/include",
        "/usr/local/include",
        "/usr/include",
    ];
    for inc in INCLUDES {
        if Path::new(&format!("{inc}/readline/readline.h")).exists() {
            let homebrew = inc.starts_with("/opt/homebrew") || inc.starts_with("/usr/local/opt");
            let libdir = if homebrew {
                Some(inc.replace("/include", "/lib"))
            } else {
                None
            };
            return Some(("readline", Some(inc.to_string()), libdir));
        }
    }
    for inc in INCLUDES {
        if Path::new(&format!("{inc}/editline/readline.h")).exists() {
            return Some(("editline", Some(inc.to_string()), None));
        }
    }
    if let Ok(out) = Command::new("pkg-config")
        .args(["--cflags-only-I", "readline"])
        .output()
    {
        if out.status.success() {
            let s = String::from_utf8_lossy(&out.stdout);
            for tok in s.split_whitespace() {
                if let Some(dir) = tok.strip_prefix("-I") {
                    if Path::new(&format!("{dir}/readline/readline.h")).exists() {
                        return Some(("readline", Some(dir.to_owned()), None));
                    }
                }
            }
        }
    }
    None
}

fn openssl_available() -> Option<(Option<String>, Option<String>)> {
    if let Ok(out) = Command::new("pkg-config")
        .args(["--cflags-only-I", "openssl"])
        .output()
    {
        if out.status.success() {
            let mut inc = None;
            for tok in String::from_utf8_lossy(&out.stdout).split_whitespace() {
                if let Some(dir) = tok.strip_prefix("-I") {
                    if Path::new(&format!("{dir}/openssl/ssl.h")).exists() {
                        inc = Some(dir.to_owned());
                        break;
                    }
                }
            }
            let libdir = Command::new("pkg-config")
                .args(["--libs-only-L", "openssl"])
                .output()
                .ok()
                .filter(|o| o.status.success())
                .and_then(|o| {
                    String::from_utf8_lossy(&o.stdout)
                        .split_whitespace()
                        .find_map(|tok| tok.strip_prefix("-L").map(str::to_owned))
                });
            if inc.is_some() || Path::new("/usr/include/openssl/ssl.h").exists() {
                return Some((inc, libdir));
            }
        }
    }
    for prefix in ["/opt/homebrew/opt/openssl@3", "/usr/local/opt/openssl@3", "/usr"] {
        let inc = format!("{prefix}/include");
        if Path::new(&format!("{inc}/openssl/ssl.h")).exists() {
            let lib = format!("{prefix}/lib");
            let libdir = if prefix != "/usr" && Path::new(&lib).exists() {
                Some(lib)
            } else {
                None
            };
            return Some((if prefix == "/usr" { None } else { Some(inc) }, libdir));
        }
    }
    None
}

fn tcl_available() -> Option<(String, String)> {
    // `pkg-config --cflags tcl` gives `-I/.../include/tcl-tk` on this machine;
    // that is the header path the `cc` build needs. Try brew first so the
    // include is a concrete directory we can pass to `cc::Build::include`.
    if let Ok(out) = Command::new("brew").args(["--prefix", "tcl-tk"]).output() {
        if out.status.success() {
            let prefix = String::from_utf8_lossy(&out.stdout).trim().to_owned();
            // `tcl.h` lives at `$prefix/include/tcl-tk/tcl.h` on brew.
            let inc_bare = format!("{prefix}/include");
            let inc_tk = format!("{inc_bare}/tcl-tk");
            if Path::new(&format!("{inc_tk}/tcl.h")).exists() {
                return Some((inc_tk, format!("{prefix}/lib")));
            }
            if Path::new(&format!("{inc_bare}/tcl.h")).exists() {
                return Some((inc_bare, format!("{prefix}/lib")));
            }
        }
    }
    if let Ok(out) = Command::new("pkg-config")
        .args(["--cflags-only-I", "tcl"])
        .output()
    {
        if out.status.success() {
            let s = String::from_utf8_lossy(&out.stdout);
            for tok in s.split_whitespace() {
                if let Some(dir) = tok.strip_prefix("-I") {
                    if Path::new(&format!("{dir}/tcl.h")).exists() {
                        return Some((dir.to_owned(), String::new()));
                    }
                }
            }
        }
    }
    // Fallback: common system paths
    for inc in [
        "/opt/homebrew/include/tcl-tk",
        "/opt/homebrew/include",
        "/usr/local/include/tcl-tk",
        "/usr/local/include",
        "/usr/include/tcl-tk",
        "/usr/include",
    ] {
        if Path::new(&format!("{inc}/tcl.h")).exists() {
            return Some((inc.to_owned(), String::new()));
        }
    }
    None
}

fn main() {
    if std::env::var("CARGO_CFG_TARGET_FAMILY").is_ok_and(|family| family == "unix") {
        println!("cargo:rustc-link-lib=pthread");
    }
    println!("cargo:rerun-if-changed=runtime");
    println!("cargo:rerun-if-changed=third_party/highway");
    println!("cargo:rerun-if-changed=third_party/libtommath");
    println!("cargo:rerun-if-changed=third_party/zlib");
    println!("cargo:rerun-if-changed=third_party/sqlite3");
    generate_numpy_unary_api();
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() == Ok("linux") {
        println!("cargo:rustc-link-lib=dl");
    }
    println!("cargo:rerun-if-env-changed=PYIB_RT_CLANG");
    println!("cargo:rerun-if-env-changed={LLVM_SYS_PREFIX_VAR}");
    println!("cargo:rerun-if-env-changed=PYIB_SANITIZE");
    println!("cargo::rustc-check-cfg=cfg(pyib_sanitize)");
    println!("cargo::rustc-check-cfg=cfg(pyib_tk)");
    println!("cargo::rustc-check-cfg=cfg(pyib_readline)");
    println!("cargo::rustc-check-cfg=cfg(pyib_readline_editline)");
    println!("cargo::rustc-check-cfg=cfg(pyib_openssl)");
    println!("cargo::rustc-check-cfg=cfg(pyib_native_sort)");

    if native_sort_enabled() {
        println!("cargo:rustc-cfg=pyib_native_sort");
    }

    if sanitizing() {
        println!("cargo:rustc-cfg=pyib_sanitize");
    }
    let tcl = tcl_available();
    let readline = readline_available();
    let openssl = openssl_available();
    if openssl.is_some() {
        println!("cargo:rustc-cfg=pyib_openssl");
        if let Ok(out) = Command::new("pkg-config")
            .args(["--libs-only-L", "openssl"])
            .output()
        {
            let s = String::from_utf8_lossy(&out.stdout);
            for tok in s.split_whitespace() {
                if let Some(dir) = tok.strip_prefix("-L") {
                    println!("cargo:rustc-link-search=native={dir}");
                }
            }
        }
        if let Some((_, Some(libdir))) = &openssl {
            println!("cargo:rustc-link-search=native={libdir}");
        }
        println!("cargo:rustc-link-lib=ssl");
        println!("cargo:rustc-link-lib=crypto");
    }
    if readline.is_some() {
        println!("cargo:rustc-cfg=pyib_readline");
        if matches!(readline, Some(("editline", _, _))) {
            println!("cargo:rustc-cfg=pyib_readline_editline");
        }
        // The search path a *compiled program* needs to link the library too;
        // `main.rs` adds the `-l` itself, gated on the program actually calling
        // into the module. pyib links the stubs unconditionally either way.
        if let Ok(out) = Command::new("pkg-config")
            .args(["--libs-only-L", "readline"])
            .output()
        {
            let s = String::from_utf8_lossy(&out.stdout);
            for tok in s.split_whitespace() {
                if let Some(dir) = tok.strip_prefix("-L") {
                    println!("cargo:rustc-link-search=native={dir}");
                }
            }
        }
        if let Some((_, _, libdir)) = &readline {
            if let Some(dir) = libdir {
                println!("cargo:rustc-link-search=native={dir}");
            }
        }
        match readline {
            Some(("editline", _, _)) => println!("cargo:rustc-link-lib=edit"),
            Some(_) => println!("cargo:rustc-link-lib=readline"),
            None => {}
        }
    }
    if tcl.is_some() {
        println!("cargo:rustc-cfg=pyib_tk");
        // Link pyib itself against Tcl/Tk so the `LINK_GUARD` references in
        // `runtime_api.rs` resolve. This is the one place the *pyib binary*
        // acquires a Tcl dependency; a program that never imports tkinter still
        // carries the link, which `DESIGN.md#tkinter` notes is the
        // trade of keeping `tcl.c` in `RUNTIME_SOURCES`. The alternative
        // (compiling `tcl.c` only when needed) removes even this, but needs a
        // second archive. Stage 1 keeps the single archive.
        if let Some((_, libdir)) = &tcl {
            if !libdir.is_empty() {
                println!("cargo:rustc-link-search=native={libdir}");
            }
        }
        if let Ok(libs) = std::process::Command::new("pkg-config")
            .args(["--libs-only-L", "tcl", "tk"])
            .output()
        {
            let s = String::from_utf8_lossy(&libs.stdout);
            for tok in s.split_whitespace() {
                if let Some(dir) = tok.strip_prefix("-L") {
                    println!("cargo:rustc-link-search=native={dir}");
                }
            }
        }
        println!("cargo:rustc-link-lib=tcl8.6");
        println!("cargo:rustc-link-lib=tk8.6");
    }

    archive("pyib_rt", false);
    // A second archive, instrumented, and *not* linked into pyib: it is the one
    // `runtime.rs` embeds for compiled programs to link against.
    //
    // Why two rather than one instrumented copy. pyib links the archive itself
    // -- that is how `runtime_api.rs`'s `extern "C"` block is checked at build
    // time -- and rustc invokes the linker driver with `-nodefaultlibs`, which
    // suppresses exactly the libraries `-fsanitize` tells the driver to add. So
    // an instrumented archive linked into pyib fails with a screen of
    // `undefined symbol: __asan_report_store4`. Building the copy pyib links
    // uninstrumented sidesteps that, and costs nothing real: pyib is Rust, and
    // the C it links is there to be *resolved*, not run. The clang in `main.rs`
    // that links a compiled program is an ordinary driver with no such
    // suppression, so that half needs no special handling.
    if sanitizing() {
        archive("pyib_rt_san", true);
    }

    emit_bitcode();
}

/// Compile the runtime into `lib<name>.a` in OUT_DIR.
///
/// `instrumented` both adds the sanitizer flags and takes the archive *off*
/// pyib's own link line, since the two always go together -- see the call site.
fn archive(name: &str, instrumented: bool) {
    let mut build = cc::Build::new();
    build
        .include("runtime")
        .include("runtime/core")
        .include("runtime/numpy")
        .include("runtime/capi")
        .include("third_party/libtommath")
        .include("third_party/zlib")
        .include("third_party/sqlite3")
        .flag("-include")
        .flag("third_party/libtommath/pyib_ltm_config.h")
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
    build.flag_if_supported("-pthread");
    if native_sort_enabled() {
        build.define("PYIB_HAVE_SIMD_SORT", Some("1"));
        build.objects(native_sort_objects(instrumented));
    }
    build.objects(vendored_zlib_objects(instrumented));
    build.objects(vendored_sqlite3_objects(instrumented));
    if let Some((inc, _)) = tcl_available() {
        build.include(inc);
        build.define("HAVE_TCL", Some("1"));
    }
    // readline: the same probe main() ran, so a build without the library
    // compiles `runtime/readline.c` as inert stubs and every `pyib_rl_*`
    // declaration in `runtime_api.rs` still resolves.
    //
    // Watching the header keeps a rebuild honest on machines where readline
    // comes and goes; cargo has no other input that tracks it, which is why CI
    // bumps its rust-cache key rather than relying on this alone.
    match readline_available() {
        Some(("editline", inc, _)) => {
            if let Some(inc) = inc {
                build.include(&inc);
                println!("cargo:rerun-if-changed={inc}/editline/readline.h");
            }
            build.define("HAVE_READLINE", Some("1"));
            build.define("HAVE_EDITLINE", Some("1"));
        }
        Some((_, inc, _)) => {
            if let Some(inc) = inc {
                build.include(&inc);
                println!("cargo:rerun-if-changed={inc}/readline/readline.h");
            }
            build.define("HAVE_READLINE", Some("1"));
        }
        None => {}
    }
    if let Some((inc, _)) = openssl_available() {
        if let Some(inc) = inc {
            build.include(&inc);
            println!("cargo:rerun-if-changed={inc}/openssl/ssl.h");
        }
        build.define("HAVE_OPENSSL", Some("1"));
    }
    if instrumented {
        build.cargo_metadata(false);
        for flag in SANITIZE_FLAGS {
            build.flag(flag);
        }
    }
    for source in runtime_sources() {
        build.file(source);
    }
    build.compile(name);
}

/// SIMD ISA boundaries live in native objects, never runtime bitcode. The
/// kernels require C++17 headers at build time but import only C/OS symbols;
/// no libstdc++/libc++ dependency is added to pyib or generated executables.
fn native_sort_enabled() -> bool {
    std::env::var("CARGO_CFG_TARGET_ARCH").as_deref() == Ok("x86_64")
        && std::env::var("CARGO_CFG_TARGET_FAMILY").is_ok_and(|family| family == "unix")
}

fn native_sort_objects(instrumented: bool) -> Vec<PathBuf> {
    let out = PathBuf::from(std::env::var_os("OUT_DIR").expect("OUT_DIR")).join(if instrumented {
        "sort-native-san"
    } else {
        "sort-native"
    });
    std::fs::create_dir_all(&out).expect("create native sort output directory");
    let mut build = cc::Build::new();
    build
        .cpp(true)
        .cpp_link_stdlib(None)
        .cargo_metadata(false)
        .out_dir(out)
        .include("runtime")
        .include("runtime/core")
        .include("third_party/highway")
        .opt_level(2)
        .pic(true)
        .warnings(true)
        .flag("-std=c++17")
        .flag("-fno-exceptions")
        .flag("-fno-rtti")
        .flag("-fvisibility=hidden")
        .flag("-ffunction-sections")
        .flag("-fdata-sections")
        .flag("-march=x86-64")
        .define("NDEBUG", None)
        .file("runtime/core/sort_simd.cpp")
        .file("third_party/highway/hwy/os_rng.cc");
    if let Some(clang) = matching_clang() {
        build.compiler(clang);
    }
    if instrumented {
        // ASan enables Highway assertions even with NDEBUG. Supply upstream
        // inline diagnostics without pulling in a C++ runtime library.
        build.define("HWY_HEADER_ONLY", Some("1"));
        for flag in SANITIZE_FLAGS {
            build.flag(flag);
        }
    }
    build.compile_intermediates()
}

fn vendored_zlib_objects(instrumented: bool) -> Vec<PathBuf> {
    let out = PathBuf::from(std::env::var_os("OUT_DIR").expect("OUT_DIR")).join(if instrumented {
        "zlib-native-san"
    } else {
        "zlib-native"
    });
    std::fs::create_dir_all(&out).expect("create zlib output directory");
    let mut build = cc::Build::new();
    build
        .cargo_metadata(false)
        .out_dir(out)
        .include("third_party/zlib")
        .opt_level(2)
        .pic(true)
        .warnings(false)
        .flag_if_supported("-w")
        .flag_if_supported("-ffunction-sections")
        .flag_if_supported("-fdata-sections");
    if instrumented {
        for flag in SANITIZE_FLAGS {
            build.flag(flag);
        }
    }
    for src in [
        "third_party/zlib/adler32.c",
        "third_party/zlib/compress.c",
        "third_party/zlib/crc32.c",
        "third_party/zlib/deflate.c",
        "third_party/zlib/inffast.c",
        "third_party/zlib/inflate.c",
        "third_party/zlib/inftrees.c",
        "third_party/zlib/trees.c",
        "third_party/zlib/uncompr.c",
        "third_party/zlib/zutil.c",
    ] {
        build.file(src);
    }
    build.compile_intermediates()
}

fn vendored_sqlite3_objects(instrumented: bool) -> Vec<PathBuf> {
    let out = PathBuf::from(std::env::var_os("OUT_DIR").expect("OUT_DIR")).join(if instrumented {
        "sqlite3-native-san"
    } else {
        "sqlite3-native"
    });
    std::fs::create_dir_all(&out).expect("create sqlite3 output directory");
    let mut build = cc::Build::new();
    build
        .cargo_metadata(false)
        .out_dir(out)
        .include("third_party/sqlite3")
        .opt_level(2)
        .pic(true)
        .warnings(false)
        .flag_if_supported("-w")
        .flag_if_supported("-ffunction-sections")
        .flag_if_supported("-fdata-sections")
        .flag_if_supported("-pthread")
        .define("SQLITE_THREADSAFE", Some("1"))
        .define("SQLITE_OMIT_LOAD_EXTENSION", Some("1"))
        .define("SQLITE_ENABLE_FTS5", Some("1"))
        .define("SQLITE_ENABLE_JSON1", Some("1"))
        .define("SQLITE_DEFAULT_MEMSTATUS", Some("0"))
        .file("third_party/sqlite3/sqlite3.c");
    if instrumented {
        for flag in SANITIZE_FLAGS {
            build.flag(flag);
        }
    }
    build.compile_intermediates()
}

/// Compile each runtime source to `<name>.bc` in OUT_DIR, and write the list of
/// them `src/runtime.rs` includes.
///
/// The list is generated rather than written out there because it was written
/// out there, and the two copies drifted the first time a source file was added:
/// `pool.c` joined `RUNTIME_SOURCES` and got a `pool.bc`, but nothing embedded
/// it, so every module that called into the pool linked against a definition
/// that was not there. It only failed where bitcode is *available* -- the
/// archive path carries every object in `libpyib_rt.a` and could not notice --
/// which is to say it passed on the machine it was written on and broke in CI.
fn emit_bitcode() {
    let out_dir = PathBuf::from(std::env::var_os("OUT_DIR").expect("OUT_DIR is set by cargo"));
    let manifest = out_dir.join("bitcode_modules.rs");
    println!("cargo::rustc-check-cfg=cfg(pyib_bitcode)");

    // An empty list means "no bitcode", and it has to exist either way: the
    // `include!` in runtime.rs is not conditional, because a missing file is a
    // build error rather than a fallback.
    let give_up = |reason: String| {
        println!("cargo:warning={reason}");
        std::fs::write(&manifest, "&[]").expect("writing the bitcode manifest");
    };

    // Instrumented bitcode must not be linked *into* the generated module.
    // Tried, and it does not work: ASan pairs its instrumentation with an
    // `asan.module_ctor` in `llvm.global_ctors` that registers the module's
    // globals and brings up the shadow mapping, and thirteen such modules
    // linked together and then run through pyib's own pipeline lose it --
    // `tests/cases/fib.py` dies with a SEGV inside `pyib_str_table_init`, reading a
    // pointer built out of string-table bytes, before it prints anything. The
    // archive path has no such coupling: each object keeps its own constructor
    // and the system linker runs them all.
    //
    // So a sanitized build links the runtime as an archive. That costs
    // cross-module inlining, which is a *performance* property, and a
    // sanitized build is not one anything is timed under.
    let Some(clang) = matching_clang() else {
        give_up(format!(
            "no clang matching LLVM {INKWELL_LLVM_MAJOR} found; \
             building without runtime bitcode (set PYIB_RT_CLANG to override). \
             Compiled programs will link the runtime as an archive instead, which \
             costs cross-module inlining."
        ));
        return;
    };
    // The same clang is handed to `main.rs`, which links every *compiled
    // program*. It has to be this one and not whatever `clang` resolves to at
    // run time, for the reason the bitcode has to be this one: the emitter
    // writes textual IR at inkwell's LLVM version, and an older clang rejects
    // syntax it has never seen -- `icmp samesign` is the one that bit here.
    // `PYIB_CLANG` overrides it, the same way `PYIB_RT_CLANG` overrides this
    // search.
    println!("cargo:rustc-env=PYIB_BUILD_CLANG={}", clang.display());

    // Archive-only sanitizer builds still consume the emitter's LLVM 22 IR.
    // Select their AOT compiler before returning without runtime bitcode.
    if sanitizing() {
        give_up(
            "PYIB_SANITIZE=1: building without runtime bitcode, since instrumented \
             bitcode linked into the generated module loses ASan's module constructor. \
             Compiled programs link the instrumented archive instead."
                .to_owned(),
        );
        return;
    }

    let tcl_inc = tcl_available().map(|(inc, _)| inc);
    // The same readline defines `archive()` applies. Without them the guard
    // keeps the headers out of readline.c, so this compile *succeeds* -- as
    // inert stubs -- and a program linking the bitcode answers every history
    // query from the stub while pyib itself, linked against the archive, saw
    // the real module. The two builds of one runtime have to agree.
    let readline = readline_available();
    let openssl = openssl_available();
    // A Homebrew clang is keg-only and knows no SDK: DEVELOPER_DIR pointed at
    // Command Line Tools that have been deleted makes every system header
    // unfindable (`'stdlib.h' file not found`), which this loop surfaced as
    // "pool.c failed" and a silent fall back to the archive -- the bitcode on
    // disk was weeks stale while the archive was rebuilt from the same source.
    // `xcrun --show-sdk-path` answers with the SDK xcodebuild would use, and
    // the flag is inert on a clang that already finds its headers, so it is
    // passed whenever xcrun answers rather than only on failure.
    let sdk_path = Command::new("xcrun")
        .args(["--show-sdk-path"])
        .output()
        .ok()
        .filter(|output| output.status.success())
        .map(|output| String::from_utf8_lossy(&output.stdout).trim().to_owned())
        .filter(|path| !path.is_empty() && Path::new(path).is_dir());
    let mut entries = Vec::new();
    for source in runtime_sources() {
        let stem = Path::new(&source)
            .file_stem()
            .expect("runtime source has a file name")
            .to_string_lossy()
            .into_owned();
        let output = out_dir.join(&stem).with_extension("bc");
        let mut cmd = Command::new(&clang);
        cmd.args([
            "-O2",
            "-pthread",
            "-emit-llvm",
            "-c",
            "-Iruntime",
            "-Iruntime/core",
            "-Iruntime/numpy",
            "-Iruntime/capi",
            "-Ithird_party/libtommath",
            "-Ithird_party/zlib",
            "-Ithird_party/sqlite3",
            "-include",
            "third_party/libtommath/pyib_ltm_config.h",
            &source,
            "-o",
        ]);
        cmd.arg(&output);
        if native_sort_enabled() {
            cmd.arg("-DPYIB_HAVE_SIMD_SORT=1");
        }
        if let Some(ref sdk) = sdk_path {
            cmd.arg("-isysroot");
            cmd.arg(sdk);
        }
        if let Some(ref inc) = tcl_inc {
            cmd.arg(format!("-I{inc}"));
            cmd.arg("-DHAVE_TCL=1");
        }
        match &readline {
            Some((flavor, inc, _)) => {
                if let Some(inc) = inc {
                    cmd.arg(format!("-I{inc}"));
                }
                cmd.arg("-DHAVE_READLINE=1");
                if *flavor == "editline" {
                    cmd.arg("-DHAVE_EDITLINE=1");
                }
            }
            None => {}
        }
        if let Some((inc, _)) = &openssl {
            if let Some(inc) = inc {
                cmd.arg(format!("-I{inc}"));
            }
            cmd.arg("-DHAVE_OPENSSL=1");
        }
        let status = cmd.status();
        match status {
            Ok(status) if status.success() => entries.push(format!(
                "include_bytes!(concat!(env!(\"OUT_DIR\"), \"/{stem}.bc\"))"
            )),
            other => {
                give_up(format!(
                    "bitcode build of {source} failed ({other:?}); falling back to the archive"
                ));
                return;
            }
        }
    }

    std::fs::write(&manifest, format!("&[\n    {}\n]", entries.join(",\n    ")))
        .expect("writing the bitcode manifest");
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
    // The prefix llvm-sys itself was given, before anything on PATH: on a
    // machine with two LLVMs these name different toolchains, and this is the
    // one inkwell is actually linked against.
    if let Some(prefix) = std::env::var_os(LLVM_SYS_PREFIX_VAR) {
        candidates.push(Path::new(&prefix).join("bin").join("clang"));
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
