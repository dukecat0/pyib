//! Load the Goose-written ORC executor and transfer the existing LLVM artifact.
//! Python source, IR, LLVM code generation and runtime are shared with jit.rs.

#[cfg(all(test, target_os = "linux", target_pointer_width = "64"))]
#[path = "goose_tests.rs"]
mod tests;

#[cfg(all(test, target_os = "linux", target_pointer_width = "64"))]
#[path = "goose_experiments.rs"]
mod experiments;

#[cfg(all(target_os = "linux", target_pointer_width = "64"))]
mod host {
    use crate::{backend::Compiled, runtime::Linkage, telemetry};
    use inkwell::llvm_sys::core::LLVMContextCreate;
    use std::ffi::{c_char, c_int, c_void, CStr, CString, OsString};
    use std::os::unix::ffi::OsStrExt;
    use std::path::PathBuf;
    use std::ptr;
    use std::sync::Mutex;
    use std::thread::ThreadId;
    use std::time::Instant;

    #[link(name = "dl")]
    extern "C" {
        fn dlopen(path: *const c_char, flags: c_int) -> *mut c_void;
        fn dlsym(handle: *mut c_void, name: *const c_char) -> *mut c_void;
        fn dlclose(handle: *mut c_void) -> c_int;
        fn dlerror() -> *const c_char;
    }
    type Run = unsafe extern "C" fn(u64, u64, u64, i32, u64, u64, u64, u64) -> i32;
    type CacheControl = unsafe extern "C" fn(i32) -> u64;
    #[repr(C, packed)]
    #[derive(Clone, Copy)]
    struct Slice {
        data: *mut c_void,
        len: i64,
    }
    type Reachable = unsafe extern "C" fn(Slice, Slice, Slice) -> i32;
    type Error = unsafe extern "C" fn() -> u64;
    struct Api {
        _handle: usize,
        owner: ThreadId,
        run: Run,
        error: Error,
        cache: CacheControl,
        #[allow(dead_code)]
        reachable: Reachable,
    }
    // Goose's exported ABI requires the thread that called goose_init.
    // Keep its library/runtime alive for the process and reject another owner.
    static API: Mutex<Option<Api>> = Mutex::new(None);

    struct Loading(*mut c_void);
    impl Drop for Loading {
        fn drop(&mut self) {
            unsafe {
                dlclose(self.0);
            }
        }
    }
    unsafe fn load_error() -> String {
        let error = dlerror();
        if error.is_null() {
            "unknown dynamic-loader error".into()
        } else {
            CStr::from_ptr(error).to_string_lossy().into_owned()
        }
    }
    impl Loading {
        unsafe fn symbol(&self, name: &CStr) -> Result<*mut c_void, String> {
            dlerror();
            let address = dlsym(self.0, name.as_ptr());
            if address.is_null() {
                Err(format!(
                    "Goose executor symbol {}: {}",
                    name.to_string_lossy(),
                    load_error()
                ))
            } else {
                Ok(address)
            }
        }
    }
    unsafe fn load() -> Result<Api, String> {
        let path = std::env::var_os("PYIB_GOOSE_EXECUTOR")
            .unwrap_or_else(|| "libpyib_goose_executor.so".into());
        let path = PathBuf::from(path);
        let name = CString::new(path.as_os_str().as_bytes())
            .map_err(|_| "Goose executor path contains NUL")?;
        let handle = dlopen(name.as_ptr(), 2); // RTLD_NOW | RTLD_LOCAL
        if handle.is_null() {
            return Err(format!("cannot load Goose executor {}: {}; run tools/setup_goose_jit.sh and source its activate.sh", path.display(), load_error()));
        }
        let library = Loading(handle);
        let abi: unsafe extern "C" fn() -> i32 =
            std::mem::transmute(library.symbol(c"pyib_goose_bridge_abi")?);
        let identity: unsafe extern "C" fn() -> u64 =
            std::mem::transmute(library.symbol(c"pyib_goose_bridge_llvm_identity")?);
        if abi() != 2 || identity() != LLVMContextCreate as *const () as usize as u64 {
            return Err(
                "Goose executor ABI/LLVM identity mismatch; rebuild against Pyib's LLVM 22".into(),
            );
        }
        let initialize: unsafe extern "C" fn(i32, *const *const c_char) =
            std::mem::transmute(library.symbol(c"goose_init")?);
        let run = std::mem::transmute::<*mut c_void, Run>(library.symbol(c"pyib_goose_execute")?);
        let error = std::mem::transmute::<*mut c_void, Error>(library.symbol(c"pyib_goose_error")?);
        let cache = std::mem::transmute::<*mut c_void, CacheControl>(
            library.symbol(c"pyib_goose_cache_control")?,
        );
        let reachable =
            std::mem::transmute::<*mut c_void, Reachable>(library.symbol(c"pyib_goose_reachable")?);
        initialize(0, ptr::null());
        let api = Api {
            _handle: handle as usize,
            owner: std::thread::current().id(),
            run,
            error,
            cache,
            reachable,
        };
        std::mem::forget(library); // Goose host runtime has process lifetime.
        Ok(api)
    }

    #[cfg(test)]
    pub(crate) fn reachable(
        offsets: &[u32],
        edges: &[u32],
        seen: &mut [u8],
    ) -> Result<i32, String> {
        let mut slot = API.lock().map_err(|_| "Goose executor lock is poisoned")?;
        if slot.is_none() {
            *slot = Some(unsafe { load()? });
        }
        let api = slot.as_ref().unwrap();
        if api.owner != std::thread::current().id() {
            return Err("Goose initialization thread".into());
        }
        let slice = |p: *mut c_void, n: usize| Slice {
            data: p,
            len: n as i64,
        };
        Ok(unsafe {
            (api.reachable)(
                slice(offsets.as_ptr() as *mut c_void, offsets.len()),
                slice(edges.as_ptr() as *mut c_void, edges.len()),
                slice(seen.as_mut_ptr().cast(), seen.len()),
            )
        })
    }

    #[cfg(test)]
    pub(crate) fn cache_control(command: i32) -> u64 {
        let slot = API.lock().unwrap();
        let api = slot.as_ref().expect("initialize executor first");
        assert_eq!(api.owner, std::thread::current().id());
        unsafe { (api.cache)(command) }
    }

    pub(crate) fn execute(compiled: Compiled<'_>, argv: &[OsString]) -> Result<i32, String> {
        if cfg!(pyib_sanitize) {
            return Err(
                "JIT is unavailable in a PYIB_SANITIZE=1 build; use executable mode".into(),
            );
        }
        let total = std::env::var_os("PYIB_EXECUTOR_TIMINGS").map(|_| Instant::now());
        let argc = i32::try_from(argv.len()).map_err(|_| "too many script arguments")?;
        let strings = argv
            .iter()
            .map(|a| CString::new(a.as_encoded_bytes()).map_err(|_| "script argument contains NUL"))
            .collect::<Result<Vec<_>, _>>()?;
        let mut pointers = strings.iter().map(|s| s.as_ptr()).collect::<Vec<_>>();
        pointers.push(ptr::null());
        let archive = if compiled.runtime() == Linkage::Archive {
            Some(
                CString::new(
                    crate::runtime::archive_path()
                        .map_err(|e| e.to_string())?
                        .as_os_str()
                        .as_bytes(),
                )
                .map_err(|_| "runtime path contains NUL")?,
            )
        } else {
            None
        };
        let mut slot = API.lock().map_err(|_| "Goose executor lock is poisoned")?;
        if slot.is_none() {
            *slot = Some(unsafe { load()? });
        }
        let api = slot.as_ref().unwrap();
        if api.owner != std::thread::current().id() {
            return Err("Goose executor exports must run on their initialization thread".into());
        }
        unsafe {
            (api.cache)(i32::from(
                std::env::var_os("PYIB_JIT_OBJECT_CACHE").is_some(),
            ));
        }
        let module = compiled.module().as_mut_ptr() as usize as u64;
        let tsm = compiled.into_thread_safe_module().into_raw() as usize as u64;
        let (sort_target, sort_f64) = crate::jit::native_sort_addresses();
        let mut times = [0u64; 4];
        let timed = total.is_some()
            || telemetry::enabled()
            || std::env::var_os("PYIB_JIT_EXEC_TIMINGS").is_some();
        // SAFETY: identical LLVM identity was checked before handle transfer.
        // Goose owns tsm on all paths; strings, argv and timings live until it
        // disposes the LLJIT. Its exported runtime remains on its owner thread.
        let status = unsafe {
            (api.run)(
                module,
                tsm,
                archive.as_ref().map_or(0, |p| p.as_ptr() as usize as u64),
                argc,
                pointers.as_ptr() as usize as u64,
                sort_target,
                sort_f64,
                if timed {
                    times.as_mut_ptr() as usize as u64
                } else {
                    0
                },
            )
        };
        let error = unsafe { CStr::from_ptr((api.error)() as usize as *const c_char) }
            .to_string_lossy()
            .into_owned();
        if !error.is_empty() {
            return Err(error);
        }
        if std::env::var_os("PYIB_JIT_EXEC_TIMINGS").is_some() {
            eprintln!("_PYIB_JIT_EXEC_NS_ {}", times[2]);
        }
        if let Some(start) = total {
            eprintln!("_PYIB_EXECUTOR_NS_ {}", start.elapsed().as_nanos());
        }
        if telemetry::enabled() {
            for (phase, nanoseconds) in [
                "goose_setup",
                "goose_materialization",
                "goose_execution",
                "goose_cleanup",
            ]
            .into_iter()
            .zip(times)
            {
                telemetry::metadata(
                    serde_json::json!({"phase":phase,"milliseconds":nanoseconds as f64 / 1e6,"calls":1}),
                );
            }
        }
        telemetry::report();
        Ok(status)
    }
}

#[cfg(all(target_os = "linux", target_pointer_width = "64"))]
pub(crate) use host::execute;

#[cfg(not(all(target_os = "linux", target_pointer_width = "64")))]
pub(crate) fn execute(
    _compiled: crate::backend::Compiled<'_>,
    _argv: &[std::ffi::OsString],
) -> Result<i32, String> {
    Err("The Goose executor prototype currently requires 64-bit Linux".into())
}

#[cfg(all(test, target_os = "linux", target_pointer_width = "64"))]
pub(crate) use host::{cache_control, reachable};
