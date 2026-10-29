//! Shipping the runtime to the compiled program, in one of two forms.
//!
//! **Bitcode**, when `build.rs` could produce it: the emitter links the modules
//! together and the runtime is optimized as part of the program, so calls
//! inline and unused runtime code is dead-stripped in the optimizer rather than
//! surviving to the linker. This is the preferred executable-mode path.
//!
//! **Archive**, otherwise: `libpyib_rt.a` goes on the clang command line. Always
//! available, since it needs no version agreement with anything. JIT uses
//! this compiled code by default to avoid optimizing the runtime on each launch.
//!
//! Both are embedded in the pyib binary rather than looked up on disk, so a
//! compiled program does not depend on pyib's build tree still existing at the
//! path it was built from. Materialising the archive costs one write of a few
//! tens of kilobytes on the first compile after a rebuild, then nothing.

use std::fs;
use std::io;
use std::path::PathBuf;
use std::sync::atomic::{AtomicU64, Ordering};

static NEXT_STAGING: AtomicU64 = AtomicU64::new(0);

/// The C runtime, compiled by `build.rs`.
#[cfg(not(pyib_sanitize))]
const ARCHIVE: &[u8] = include_bytes!(concat!(env!("OUT_DIR"), "/libpyib_rt.a"));

/// The same runtime, instrumented, under `PYIB_SANITIZE=1`.
///
/// A separate archive because pyib links `libpyib_rt.a` into itself and cannot
/// link an instrumented one -- `build.rs` has the account. A compiled program
/// gets this one, and `main.rs` passes the matching `-fsanitize` to clang so
/// the sanitizer runtime is there to resolve it.
#[cfg(pyib_sanitize)]
const ARCHIVE: &[u8] = include_bytes!(concat!(env!("OUT_DIR"), "/libpyib_rt_san.a"));

/// The same runtime as LLVM bitcode, one module per source file, in the order
/// `build.rs` compiled them.
///
/// Empty when `build.rs` found no clang matching inkwell's LLVM -- see the
/// comment there. `PYIB_NO_BITCODE=1` suppresses it at run time, which is what
/// makes the two link strategies comparable from one binary.
///
/// Generated, not written here. This was a hand-maintained list of
/// `include_bytes!`, which is a second copy of `RUNTIME_SOURCES` and drifted
/// from it the first time a file was added -- see `emit_bitcode` in build.rs.
const BITCODE: &[&[u8]] = include!(concat!(env!("OUT_DIR"), "/bitcode_modules.rs"));

/// Selected once and carried by the compiled artifact, so codegen and either
/// linker cannot disagree or re-read a changed environment.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Linkage {
    Bitcode,
    Archive,
}

impl Linkage {
    pub(crate) fn for_output(jit: bool) -> Self {
        // External extension objects reference public C API symbols that LLVM
        // cannot see. Archive linkage preserves them until the native link.
        let available = !BITCODE.is_empty()
            && std::env::var_os("PYIB_NO_BITCODE").is_none()
            && std::env::var_os("PYIB_CAPI_MODULES").is_none();
        // JIT favors launch time. Long programs can opt into runtime inlining.
        let requested = !jit || std::env::var("PYIB_JIT_BITCODE").is_ok_and(|value| value == "1");
        if available && requested {
            Self::Bitcode
        } else {
            Self::Archive
        }
    }
}

/// Embedded modules in link order. The backend parses these directly; only
/// the native archive needs a filesystem path for the external linkers.
pub(crate) fn bitcode_modules() -> &'static [&'static [u8]] {
    BITCODE
}

/// Write the archive somewhere the linker can reach it, and return that path.
pub(crate) fn archive_path() -> io::Result<PathBuf> {
    materialize(ARCHIVE, "rt", "a")
}

/// Write `bytes` to a temp path keyed by their own hash, and return it.
pub(crate) fn materialize(bytes: &[u8], label: &str, extension: &str) -> io::Result<PathBuf> {
    let path = std::env::temp_dir().join(format!(
        "pyib-{label}-{:016x}.{extension}",
        fingerprint(bytes)
    ));

    // Contents are keyed by the name, so anything already there is the same
    // bytes. Length is checked so a truncated write is not reused.
    if let Ok(metadata) = fs::metadata(&path) {
        if metadata.len() == bytes.len() as u64 {
            return Ok(path);
        }
    }

    // Write then rename, so no reader sees a partial file. The sequence also
    // distinguishes threads in one process: a PID alone lets concurrent JIT
    // sessions rename each other's staging file.
    let sequence = NEXT_STAGING.fetch_add(1, Ordering::Relaxed);
    let staging = path.with_extension(format!("{extension}.{}.{sequence}.tmp", std::process::id()));
    fs::write(&staging, bytes)?;
    fs::rename(&staging, &path)?;
    Ok(path)
}

/// Ship source-compatibility headers beside the embedded archive; consumers
/// need neither CPython development headers nor pyib's original build tree.
pub(crate) fn capi_include_path() -> io::Result<PathBuf> {
    const PYTHON: &[u8] = include_bytes!("../runtime/capi/Python.h");
    const BRIDGE: &[u8] = include_bytes!("../runtime/capi/pyib_capi.h");
    const MEMBERS: &[u8] = include_bytes!("../runtime/capi/structmember.h");
    const MEMORY: &[u8] = include_bytes!("../runtime/capi/pymem.h");
    const CAPSULE: &[u8] = include_bytes!("../runtime/capi/pycapsule.h");
    const CONTEXT: &[u8] = include_bytes!("../runtime/capi/context.h");
    const TRACE: &[u8] = include_bytes!("../runtime/capi/tracemalloc.h");
    const THREAD: &[u8] = include_bytes!("../runtime/capi/pythread.h");
    const ARRAY: &[u8] = include_bytes!("../runtime/capi/pyib_ndarray.h");
    const NUMPY: &[u8] = include_bytes!("../runtime/capi_numpy/numpy/arrayobject.h");
    let bytes = [PYTHON, BRIDGE, MEMBERS, MEMORY, CAPSULE, CONTEXT, TRACE, THREAD, ARRAY, NUMPY].concat();
    let directory = std::env::temp_dir().join(format!("pyib-capi-{:016x}", fingerprint(&bytes)));
    fs::create_dir_all(&directory)?;
    fs::create_dir_all(directory.join("numpy-source/numpy"))?;
    for (name, data) in [
        ("Python.h", PYTHON),
        ("pyib_capi.h", BRIDGE),
        ("structmember.h", MEMBERS),
        ("pymem.h", MEMORY),
        ("pycapsule.h", CAPSULE),
        ("context.h", CONTEXT),
        ("tracemalloc.h", TRACE),
        ("pythread.h", THREAD),
        ("pyib_ndarray.h", ARRAY),
        ("numpy-source/numpy/arrayobject.h", NUMPY),
    ] {
        let label = name.replace('/', "-");
        let source = materialize(data, &label, "h")?;
        // Each source is complete before publication. Concurrent writers have
        // identical contents and never publish a partially written header.
        let sequence = NEXT_STAGING.fetch_add(1, Ordering::Relaxed);
        let staging = directory.join(format!("{name}.{}.{sequence}.tmp", std::process::id()));
        fs::copy(source, &staging)?;
        fs::rename(staging, directory.join(name))?;
    }
    Ok(directory)
}

/// FNV-1a. Keyed on contents so a rebuilt runtime lands at a new path and stale
/// copies are never picked up -- the failure that would cause is a program
/// silently linked against the previous runtime, which is hard to see.
fn fingerprint(bytes: &[u8]) -> u64 {
    let mut hash: u64 = 0xcbf2_9ce4_8422_2325;
    for byte in bytes {
        hash ^= *byte as u64;
        hash = hash.wrapping_mul(0x0000_0100_0000_01b3);
    }
    hash
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::Barrier;
    use std::time::{SystemTime, UNIX_EPOCH};

    #[test]
    fn concurrent_materialization_uses_distinct_staging_files() {
        let bytes = vec![42; 64 * 1024];
        let label = format!(
            "thread-test-{}",
            SystemTime::now()
                .duration_since(UNIX_EPOCH)
                .unwrap()
                .as_nanos()
        );
        let barrier = Barrier::new(8);
        let paths = std::thread::scope(|scope| {
            let handles = (0..8)
                .map(|_| {
                    scope.spawn(|| {
                        barrier.wait();
                        materialize(&bytes, &label, "bin").unwrap()
                    })
                })
                .collect::<Vec<_>>();
            handles
                .into_iter()
                .map(|handle| handle.join().unwrap())
                .collect::<Vec<_>>()
        });
        assert!(paths.iter().all(|path| path == &paths[0]));
        assert_eq!(fs::read(&paths[0]).unwrap(), bytes);
        fs::remove_file(&paths[0]).unwrap();
    }
}
