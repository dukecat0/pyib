//! Opt-in snapshot export and compact instruction analysis. Never executes IR.
use super::ir_snapshot::{self as snapshot, INST_NAMES};
use std::error::Error;
use std::ffi::{OsStr, OsString};
use std::fs::{self, File};
use std::io::{self, Read};
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};

// Standalone analysis files have no executable cache context. Schema/version
// are checked separately; these files cannot resume compilation or execution.
const ANALYSIS_CONTEXT: [u8; 32] = [0; 32];
const USAGE: &str = "Usage: pyib --ir-snapshot script.py output.pysnap\n       pyib --ir-analyze[=rust] input.pysnap [--passes N]";

fn invalid(message: impl Into<String>) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidInput, message.into())
}
fn snapshot_error(error: snapshot::Error) -> io::Error {
    io::Error::new(
        io::ErrorKind::InvalidData,
        format!("invalid IR snapshot: {error:?}"),
    )
}

pub(crate) fn run(
    command: &OsStr,
    args: impl Iterator<Item = OsString>,
) -> Result<i32, Box<dyn Error>> {
    let mut args = args;
    let input = PathBuf::from(args.next().ok_or_else(|| invalid(USAGE))?);
    if command == "--ir-snapshot" {
        let output = PathBuf::from(args.next().ok_or_else(|| invalid(USAGE))?);
        if args.next().is_some() {
            return Err(invalid(USAGE).into());
        }
        export(&input, &output)?;
        return Ok(0);
    }
    let backend = command
        .to_str()
        .unwrap()
        .strip_prefix("--ir-analyze=")
        .unwrap_or("rust");
    if backend != "rust" {
        return Err(invalid("IR analysis backend must be rust").into());
    }
    let passes = match args.next() {
        None => 1,
        Some(flag) if flag == "--passes" => args
            .next()
            .and_then(|n| n.to_str()?.parse::<usize>().ok())
            .filter(|n| (1..=10_000).contains(n))
            .ok_or_else(|| invalid("--passes must be between 1 and 10000"))?,
        Some(_) => return Err(invalid(USAGE).into()),
    };
    if args.next().is_some() {
        return Err(invalid(USAGE).into());
    }
    let file = File::open(input)?;
    let size = file.metadata()?.len();
    if size > snapshot::MAX_FILE as u64 {
        return Err(snapshot_error(snapshot::Error::Limit).into());
    }
    let mut bytes = Vec::with_capacity(size as usize);
    file.take(snapshot::MAX_FILE as u64 + 1)
        .read_to_end(&mut bytes)?;
    if bytes.len() > snapshot::MAX_FILE {
        return Err(snapshot_error(snapshot::Error::Limit).into());
    }
    let view = snapshot::open_borrowed(&bytes, ANALYSIS_CONTEXT).map_err(snapshot_error)?;
    let image_bytes = view.image.len();
    let instructions: u64 = view.hist.iter().sum();
    let hist = snapshot::histogram_borrowed(view.image, &view.index, passes);
    let histogram: std::collections::BTreeMap<_, _> = INST_NAMES
        .iter()
        .zip(hist)
        .map(|(name, n)| (*name, n))
        .collect();
    println!(
        "{}",
        serde_json::json!({"backend":backend,"passes":passes,"instructions":instructions,
        "snapshot_bytes":bytes.len(),"image_bytes":image_bytes,"histogram":histogram})
    );
    Ok(0)
}

fn export(input: &Path, output: &Path) -> Result<(), Box<dyn Error>> {
    if let Ok(destination) = fs::metadata(output) {
        let source = fs::metadata(input)?;
        if source.dev() == destination.dev() && source.ino() == destination.ino() {
            return Err(invalid("snapshot output must differ from its Python input").into());
        }
    }
    let capture = {
        let loaded = crate::frontend::load(input, crate::frontend::Choice::from_env(true)?)?;
        snapshot::start_capture();
        let context = crate::backend::CompilationContext::new();
        let result = crate::compiler::compile(
            &context,
            &loaded.units,
            loaded.source.as_ref(),
            crate::runtime::Linkage::Archive,
            false,
            &crate::compiler::SandboxConfig::default(),
        );
        let capture = snapshot::take_capture();
        if !capture.captured || !matches!(result, Err(ref message) if message == snapshot::CAPTURED)
        {
            return Err(invalid(
                result
                    .err()
                    .unwrap_or_else(|| "snapshot capture hook not reached".into()),
            )
            .into());
        }
        capture
    };
    if !capture.refused.is_empty() {
        return Err(invalid(format!(
            "cannot export all lowered bodies: {:?}",
            capture.refused
        ))
        .into());
    }
    let packed = snapshot::pack(&capture.funcs, ANALYSIS_CONTEXT).map_err(snapshot_error)?;
    fs::write(output, packed.bytes)?;
    Ok(())
}
