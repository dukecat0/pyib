//! Shipping the runtime archive to the linker.
//!
//! `libpyib_rt.a` is embedded in the pyib binary rather than looked up on disk,
//! so a compiled program does not depend on pyib's build tree still existing at
//! the path it was built from. Materialising it costs one write of a few tens
//! of kilobytes on the first compile after a rebuild, then nothing.

use std::fs;
use std::io;
use std::path::PathBuf;

/// The C runtime, compiled by `build.rs`.
const ARCHIVE: &[u8] = include_bytes!(concat!(env!("OUT_DIR"), "/libpyib_rt.a"));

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

/// Write the archive somewhere the linker can reach it, and return that path.
pub(crate) fn archive_path() -> io::Result<PathBuf> {
    let path = std::env::temp_dir().join(format!("pyib-rt-{:016x}.a", fingerprint(ARCHIVE)));

    // Contents are keyed by the name, so anything already there is the same
    // archive. Length is checked so a truncated write is not reused.
    if let Ok(metadata) = fs::metadata(&path) {
        if metadata.len() == ARCHIVE.len() as u64 {
            return Ok(path);
        }
    }

    // Write then rename, so a concurrent pyib never sees a partial archive.
    let staging = path.with_extension(format!("a.{}.tmp", std::process::id()));
    fs::write(&staging, ARCHIVE)?;
    fs::rename(&staging, &path)?;
    Ok(path)
}
