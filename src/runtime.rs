//! Shipping the runtime to the compiled program, in one of two forms.
//!
//! **Bitcode**, when `build.rs` could produce it: the emitter links the modules
//! together and the runtime is optimized as part of the program, so calls
//! inline and unused runtime code is dead-stripped in the optimizer rather than
//! surviving to the linker. This is the preferred path.
//!
//! **Archive**, otherwise: `libpyib_rt.a` goes on the clang command line. Always
//! available, since it needs no version agreement with anything.
//!
//! Both are embedded in the pyib binary rather than looked up on disk, so a
//! compiled program does not depend on pyib's build tree still existing at the
//! path it was built from. Materialising the archive costs one write of a few
//! tens of kilobytes on the first compile after a rebuild, then nothing.

use std::fs;
use std::io;
use std::path::PathBuf;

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

/// Whether this build links the runtime into the module rather than beside it.
/// The emitter and `main.rs` both ask, and they must agree: linking the bitcode
/// in *and* passing the archive would offer the linker a second copy of every
/// definition.
pub(crate) fn uses_bitcode() -> bool {
    !BITCODE.is_empty() && std::env::var_os("PYIB_NO_BITCODE").is_none()
}

/// Materialise the runtime bitcode and return the paths, in link order.
///
/// Written out rather than parsed from memory because inkwell's
/// `MemoryBuffer::create_from_memory_range{,_copy}` does not survive the round
/// trip -- LLVM reports "Invalid bitcode signature" for bytes that are
/// byte-identical to a file it parses happily. Since the archive path already
/// materialises, this costs nothing new.
pub(crate) fn bitcode_paths() -> io::Result<Vec<PathBuf>> {
    BITCODE
        .iter()
        .enumerate()
        .map(|(index, module)| materialize(module, &format!("bc{index}"), "bc"))
        .collect()
}

/// Write the archive somewhere the linker can reach it, and return that path.
pub(crate) fn archive_path() -> io::Result<PathBuf> {
    materialize(ARCHIVE, "rt", "a")
}

/// Write `bytes` to a temp path keyed by their own hash, and return it.
fn materialize(bytes: &[u8], label: &str, extension: &str) -> io::Result<PathBuf> {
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

    // Write then rename, so a concurrent pyib never sees a partial file.
    let staging = path.with_extension(format!("{extension}.{}.tmp", std::process::id()));
    fs::write(&staging, bytes)?;
    fs::rename(&staging, &path)?;
    Ok(path)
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

