//! Opt-in snapshot export and compact instruction analysis. Never executes IR.
use crate::ir_snapshot::{self as snapshot, INST_KINDS, INST_NAMES};
use std::error::Error;
use std::ffi::{c_char, c_int, c_void, CStr, CString, OsStr, OsString};
use std::fs::{self, File};
use std::io::{self, Read};
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};
use std::sync::Mutex;
use std::thread::ThreadId;

// Standalone analysis files have no executable cache context. Schema/version
// are checked separately; these files cannot resume compilation or execution.
const ANALYSIS_CONTEXT: [u8; 32] = [0; 32];
const USAGE: &str = "Usage: pyib --ir-snapshot script.py output.pysnap\n       pyib --ir-analyze[=rust|goose] input.pysnap [--passes N]";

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
    if !matches!(backend, "rust" | "goose") {
        return Err(invalid("IR analysis backend must be rust or goose").into());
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
    let hist = if backend == "goose" {
        // Release the validation index before Goose creates its compact owner.
        // A nested typed walk needs no per-instruction native pointer array.
        let image = view.image;
        drop(view.index);
        analyze_goose(image, passes as i32)?
    } else {
        snapshot::histogram_borrowed(view.image, &view.index, passes)
    };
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

#[repr(C, packed)]
#[derive(Clone, Copy)]
struct Slice {
    data: *mut c_void,
    len: i64,
}
type Process = unsafe extern "C" fn(Slice, Slice, Slice, i32, i32) -> i32;
struct Api {
    _handle: usize,
    owner: ThreadId,
    process: Process,
}
static API: Mutex<Option<Api>> = Mutex::new(None);
#[link(name = "dl")]
extern "C" {
    fn dlopen(path: *const c_char, flags: c_int) -> *mut c_void;
    fn dlsym(handle: *mut c_void, name: *const c_char) -> *mut c_void;
    fn dlclose(handle: *mut c_void) -> c_int;
    fn dlerror() -> *const c_char;
}
struct Loading(*mut c_void);
impl Drop for Loading {
    fn drop(&mut self) {
        unsafe {
            dlclose(self.0);
        }
    }
}
unsafe fn loader_error() -> String {
    let error = dlerror();
    if error.is_null() {
        "unknown loader error".into()
    } else {
        CStr::from_ptr(error).to_string_lossy().into_owned()
    }
}
impl Loading {
    unsafe fn symbol(&self, name: &CStr) -> Result<*mut c_void, io::Error> {
        dlerror();
        let address = dlsym(self.0, name.as_ptr());
        if address.is_null() {
            Err(invalid(format!(
                "Goose snapshot library symbol {}: {}; rebuild with tools/setup_goose_snapshot.sh",
                name.to_string_lossy(),
                loader_error()
            )))
        } else {
            Ok(address)
        }
    }
}
unsafe fn load() -> Result<Api, io::Error> {
    let path =
        std::env::var_os("PYIB_GOOSE_SNAPSHOT").unwrap_or_else(|| "libpyib_snapshot.so".into());
    let name = CString::new(path.as_bytes())
        .map_err(|_| invalid("Goose snapshot library path contains NUL"))?;
    let handle = dlopen(name.as_ptr(), 2); // RTLD_NOW | RTLD_LOCAL
    if handle.is_null() {
        return Err(invalid(format!("cannot load Goose snapshot library: {}; run tools/setup_goose_snapshot.sh and source its activation file", loader_error())));
    }
    let library = Loading(handle);
    let abi: unsafe extern "C" fn() -> i32 =
        std::mem::transmute(library.symbol(c"pyib_snapshot_abi")?);
    let fingerprint: unsafe extern "C" fn() -> *const c_char =
        std::mem::transmute(library.symbol(c"pyib_snapshot_schema_fingerprint")?);
    let fingerprint = fingerprint();
    if abi() != 1
        || fingerprint.is_null()
        || CStr::from_ptr(fingerprint).to_bytes() != snapshot::schema_fingerprint().as_bytes()
    {
        return Err(invalid(
            "Goose snapshot ABI/schema mismatch; rebuild with tools/setup_goose_snapshot.sh",
        ));
    }
    let init: unsafe extern "C" fn(i32, *const *const c_char) =
        std::mem::transmute(library.symbol(c"goose_init")?);
    let process =
        std::mem::transmute::<*mut c_void, Process>(library.symbol(c"pyib_snapshot_process")?);
    init(0, std::ptr::null());
    std::mem::forget(library); // Goose runtime/exports live on this thread for the process lifetime.
    Ok(Api {
        _handle: handle as usize,
        owner: std::thread::current().id(),
        process,
    })
}
fn analyze_goose(image: &[u8], passes: i32) -> Result<[u64; INST_KINDS], io::Error> {
    let mut state = API
        .lock()
        .map_err(|_| invalid("Goose snapshot lock is poisoned"))?;
    if state.is_none() {
        *state = Some(unsafe { load()? });
    }
    let api = state.as_ref().unwrap();
    if api.owner != std::thread::current().id() {
        return Err(invalid(
            "Goose snapshot exports require their initialization thread",
        ));
    }
    let mut histogram = [0u64; INST_KINDS];
    let slice = |data, len| Slice {
        data,
        len: len as i64,
    };
    // Rust validated framing, exact indexes and constant ownership before FFI.
    // Goose validates/copies the typed image, traverses it and releases its owner
    // within this call. Input and fixed-size output buffers remain live.
    let status = unsafe {
        (api.process)(
            slice(image.as_ptr() as *mut c_void, image.len()),
            slice(std::ptr::null_mut(), 0),
            slice(histogram.as_mut_ptr().cast(), histogram.len()),
            1,
            passes,
        )
    };
    if status != 0 {
        return Err(invalid("Goose rejected the IR snapshot image"));
    }
    Ok(histogram)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    #[ignore = "requires the optional Goose snapshot library"]
    fn owner_thread_and_repeated_calls() {
        let image = [0]; // Canonical empty framed image.
        assert_eq!(analyze_goose(&image, 1).unwrap(), [0; INST_KINDS]);
        assert_eq!(analyze_goose(&image, 2).unwrap(), [0; INST_KINDS]);
        assert!(std::thread::spawn(move || analyze_goose(&image, 1))
            .join()
            .unwrap()
            .unwrap_err()
            .to_string()
            .contains("initialization thread"));
    }
}
