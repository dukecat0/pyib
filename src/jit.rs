//! Execute the compiler's verified LLVM module using ORC LLJIT.
//!
//! Inkwell exposes llvm-sys but does not wrap LLJIT. The compiled artifact
//! transfers its module and shared context; this module owns the JIT, runtime
//! and generated code until `main` returns. Each invocation runs one program.

use inkwell::llvm_sys::core::*;
use inkwell::llvm_sys::error::*;
use inkwell::llvm_sys::orc2::lljit::*;
use inkwell::llvm_sys::orc2::*;
use inkwell::targets::{InitializationConfig, Target};
use std::ffi::{c_char, c_void, CStr, CString, OsString};
use std::ptr;

struct Jit(LLVMOrcLLJITRef);

#[cfg(pyib_native_sort)]
extern "C" {
    fn pyib_sort_simd_target() -> i32;
    fn pyib_sort_simd_f64(values: *mut f64, length: i32) -> i32;
}

impl Drop for Jit {
    fn drop(&mut self) {
        // SAFETY: this handle was created by LLVMOrcCreateLLJIT and is owned
        // exclusively here. All calls into its code have finished.
        unsafe {
            if let Err(message) = check(LLVMOrcDisposeLLJIT(self.0)) {
                eprintln!("error: JIT shutdown failed: {message}");
            }
        }
    }
}

/// Consume an LLVM Error exactly once, including its separately owned message.
unsafe fn check(error: LLVMErrorRef) -> Result<(), String> {
    if error.is_null() {
        return Ok(());
    }
    let message = LLVMGetErrorMessage(error);
    let text = CStr::from_ptr(message).to_string_lossy().into_owned();
    LLVMDisposeErrorMessage(message);
    Err(text)
}

extern "C" fn process_symbol(_: *mut c_void, symbol: LLVMOrcSymbolStringPoolEntryRef) -> i32 {
    // SAFETY: ORC owns this interned, NUL-terminated name for the callback.
    let name = unsafe { CStr::from_ptr(LLVMOrcSymbolStringPoolEntryStr(symbol)) }.to_bytes();
    // pyib's own runtime is linked against dummy exception/hierarchy tables.
    // Never resolve a program's runtime against those copies. MachO symbols
    // have a leading underscore; ELF symbols do not.
    i32::from(!name.starts_with(b"pyib_") && !name.starts_with(b"_pyib_"))
}

pub(crate) fn execute(
    compiled: crate::backend::Compiled<'_>,
    argv: &[OsString],
) -> Result<i32, String> {
    if cfg!(pyib_sanitize) {
        return Err("JIT is unavailable in a PYIB_SANITIZE=1 build; rebuild without sanitizers or use ahead-of-time compilation".to_owned());
    }
    let argc = i32::try_from(argv.len()).map_err(|_| "too many script arguments".to_owned())?;
    let strings = argv
        .iter()
        .map(|arg| {
            CString::new(arg.as_encoded_bytes())
                .map_err(|_| "script argument contains NUL".to_owned())
        })
        .collect::<Result<Vec<_>, _>>()?;
    let mut pointers = strings.iter().map(|arg| arg.as_ptr()).collect::<Vec<_>>();
    pointers.push(ptr::null());

    // Prepare fallible Rust inputs before allocating JIT resources.
    let runtime_timer = crate::telemetry::Span::new("orc_runtime_link");
    let archive = if compiled.runtime() == crate::runtime::Linkage::Bitcode
        && !compiled.link_requirements().sqlite
    {
        None
    } else {
        let path = crate::runtime::archive_path()
            .map_err(|err| format!("could not materialize the JIT runtime: {err}"))?;
        Some(
            CString::new(path.as_os_str().as_encoded_bytes())
                .map_err(|_| "runtime archive path contains NUL".to_owned())?,
        )
    };
    Target::initialize_native(&InitializationConfig::default())?;

    // SAFETY: LLVM handles below are owned here until explicitly transferred.
    // The sole entry point is the compiler-generated C ABI int main(int,
    // char **). Argument storage and the JIT outlive that call.
    unsafe {
        let mut handle = ptr::null_mut();
        check(LLVMOrcCreateLLJIT(&mut handle, ptr::null_mut()))
            .map_err(|err| format!("could not create JIT: {err}"))?;
        let jit = Jit(handle);
        let dylib = LLVMOrcLLJITGetMainJITDylib(jit.0);

        // Only builds with out-of-line SIMD kernels need host bindings. The
        // other builds define fallbacks in sort.c, owned by the program's
        // archive/bitcode; registering them here would create duplicate symbols.
        #[cfg(pyib_native_sort)]
        {
            // These table-free helpers alone may use pyib's native process
            // copy. Explicit addresses keep runtime tables program-local and
            // native TLS out of unsupported JIT object-file relocations.
            let native_sort = [
                (
                    c"pyib_sort_simd_target",
                    pyib_sort_simd_target as *const () as usize as u64,
                ),
                (
                    c"pyib_sort_simd_f64",
                    pyib_sort_simd_f64 as *const () as usize as u64,
                ),
            ];
            let mut symbols = native_sort.map(|(name, address)| LLVMOrcCSymbolMapPair {
                Name: LLVMOrcLLJITMangleAndIntern(jit.0, name.as_ptr()),
                Sym: LLVMJITEvaluatedSymbol {
                    Address: address,
                    Flags: LLVMJITSymbolFlags {
                        GenericFlags: LLVMJITSymbolGenericFlags::LLVMJITSymbolGenericFlagsExported
                            as u8
                            | LLVMJITSymbolGenericFlags::LLVMJITSymbolGenericFlagsCallable as u8,
                        TargetFlags: 0,
                    },
                },
            });
            // AbsoluteSymbols consumes the retained names, not the stack array.
            let unit = LLVMOrcAbsoluteSymbols(symbols.as_mut_ptr(), symbols.len());
            if let Err(error) = check(LLVMOrcJITDylibDefine(dylib, unit)) {
                LLVMOrcDisposeMaterializationUnit(unit);
                return Err(format!("could not bind native sort kernels: {error}"));
            }
        }

        // The archive generator precedes process lookup, and is not needed
        // when the compiler already linked the runtime into the IR as bitcode.
        if let Some(path) = archive {
            let mut generator = ptr::null_mut();
            check(LLVMOrcCreateStaticLibrarySearchGeneratorForPath(
                &mut generator,
                LLVMOrcLLJITGetObjLinkingLayer(jit.0),
                path.as_ptr(),
                LLVMOrcLLJITGetTripleString(jit.0),
            ))
            .map_err(|err| format!("could not load the JIT runtime: {err}"))?;
            LLVMOrcJITDylibAddGenerator(dylib, generator);
        }
        let mut generator = ptr::null_mut();
        check(LLVMOrcCreateDynamicLibrarySearchGeneratorForProcess(
            &mut generator,
            LLVMOrcLLJITGetGlobalPrefix(jit.0),
            Some(process_symbol),
            ptr::null_mut(),
        ))
        .map_err(|err| format!("could not resolve JIT process symbols: {err}"))?;
        LLVMOrcJITDylibAddGenerator(dylib, generator);

        let module = compiled.module().as_mut_ptr();
        // Do not let process lookup substitute pyib's own main when the
        // generated entry is absent. Only a definition in this module can run.
        let entry = LLVMGetNamedFunction(module, c"main".as_ptr());
        if entry.is_null() || LLVMCountBasicBlocks(entry) == 0 {
            return Err(
                "could not compile JIT entry point: module does not define main".to_owned(),
            );
        }
        // Archive-only IR has no triple/layout. Bitcode can normalize the
        // host triple differently; use the JIT's layout for both paths.
        LLVMSetTarget(module, LLVMOrcLLJITGetTripleString(jit.0));
        LLVMSetDataLayout(module, LLVMOrcLLJITGetDataLayoutStr(jit.0));
        let owned_module = compiled.into_thread_safe_module();
        // AddLLVMIRModule takes ownership on success AND failure.
        check(LLVMOrcLLJITAddLLVMIRModule(
            jit.0,
            dylib,
            owned_module.into_raw(),
        ))
        .map_err(|err| format!("could not add JIT module: {err}"))?;
        drop(runtime_timer);
        let materialization_timer = crate::telemetry::Span::new("orc_materialization");
        let mut address = 0;
        check(LLVMOrcLLJITLookup(jit.0, &mut address, c"main".as_ptr()))
            .map_err(|err| format!("could not compile JIT entry point: {err}"))?;
        drop(materialization_timer);
        crate::telemetry::report();
        let main: unsafe extern "C" fn(i32, *const *const c_char) -> i32 =
            std::mem::transmute(address as usize);
        Ok(main(argc, pointers.as_ptr()))
    }
}

#[cfg(all(test, not(pyib_sanitize)))]
mod tests {
    use super::*;
    use crate::backend::{CompilationContext, Compiled};
    use crate::runtime::Linkage;
    use inkwell::AddressSpace;

    fn run_module(name: &str, defined: bool, argv: &[OsString]) -> Result<i32, String> {
        let context = CompilationContext::new();
        let llvm = context.llvm();
        let module = llvm.create_module("test-jit");
        let signature = llvm.i32_type().fn_type(
            &[
                llvm.i32_type().into(),
                llvm.ptr_type(AddressSpace::default()).into(),
            ],
            false,
        );
        let function = module.add_function(name, signature, None);
        if defined {
            let builder = llvm.create_builder();
            builder.position_at_end(llvm.append_basic_block(function, "entry"));
            builder
                .build_return(Some(&function.get_first_param().unwrap()))
                .unwrap();
        }
        module.verify().unwrap();
        execute(
            Compiled::new(&context, module, Linkage::Archive, None),
            argv,
        )
    }

    #[test]
    fn returns_entry_status_and_passes_argc() {
        assert_eq!(
            run_module("main", true, &["script.py".into(), "arg".into()]),
            Ok(2)
        );
    }

    #[test]
    fn archive_numeric_sort_resolves_runtime_symbols_once() {
        // Materializing sort.o also defines the fallback SIMD entry points on
        // non-SIMD targets. They must not collide with host absolute symbols.
        let context = CompilationContext::new();
        let llvm = context.llvm();
        let module = llvm.create_module("archive-sort-symbol-ownership");
        let sort = module.add_function(
            "pyib_sort_try_numeric",
            llvm.bool_type().fn_type(
                &[
                    llvm.ptr_type(AddressSpace::default()).into(),
                    llvm.i32_type().into(),
                ],
                false,
            ),
            None,
        );
        let main = module.add_function("main", llvm.i32_type().fn_type(&[], false), None);
        let builder = llvm.create_builder();
        builder.position_at_end(llvm.append_basic_block(main, "entry"));
        let result = builder
            .build_call(
                sort,
                &[
                    llvm.ptr_type(AddressSpace::default()).const_null().into(),
                    llvm.i32_type().const_zero().into(),
                ],
                "sort.empty",
            )
            .unwrap()
            .try_as_basic_value()
            .basic()
            .unwrap()
            .into_int_value();
        let status = builder
            .build_int_z_extend(result, llvm.i32_type(), "status")
            .unwrap();
        builder.build_return(Some(&status)).unwrap();
        module.verify().unwrap();
        assert_eq!(
            execute(Compiled::new(&context, module, Linkage::Archive, None), &[]),
            Ok(0)
        );
    }

    #[test]
    #[cfg(not(pyib_native_sort))]
    fn bitcode_fallback_sort_symbols_belong_to_the_module() {
        let context = CompilationContext::new();
        let llvm = context.llvm();
        let module = llvm.create_module("bitcode-sort-symbol-ownership");
        let signature = llvm.i32_type().fn_type(&[], false);
        let target = module.add_function("pyib_sort_simd_target", signature, None);
        let builder = llvm.create_builder();
        builder.position_at_end(llvm.append_basic_block(target, "entry"));
        builder
            .build_return(Some(&llvm.i32_type().const_zero()))
            .unwrap();
        let main = module.add_function("main", signature, None);
        builder.position_at_end(llvm.append_basic_block(main, "entry"));
        let result = builder
            .build_call(target, &[], "sort.target")
            .unwrap()
            .try_as_basic_value()
            .basic()
            .unwrap();
        builder.build_return(Some(&result)).unwrap();
        module.verify().unwrap();
        assert_eq!(
            execute(Compiled::new(&context, module, Linkage::Bitcode, None), &[]),
            Ok(0)
        );
    }

    #[test]
    #[cfg(pyib_native_sort)]
    fn bitcode_can_resolve_the_native_sort_kernel() {
        // SIMD kernels must stay native so the module optimizer cannot erase
        // per-target ISA boundaries. A bitcode program still has to resolve
        // their C ABI from explicit table-free native bindings, never dummy
        // exception/hierarchy tables through general process lookup.
        let context = CompilationContext::new();
        let llvm = context.llvm();
        let module = llvm.create_module("native-sort-from-bitcode");
        let target = module.add_function(
            "pyib_sort_simd_target",
            llvm.i32_type().fn_type(&[], false),
            None,
        );
        let main = module.add_function("main", llvm.i32_type().fn_type(&[], false), None);
        let builder = llvm.create_builder();
        builder.position_at_end(llvm.append_basic_block(main, "entry"));
        let result = builder
            .build_call(target, &[], "sort.target")
            .unwrap()
            .try_as_basic_value()
            .basic()
            .unwrap()
            .into_int_value();
        builder.build_return(Some(&result)).unwrap();
        module.verify().unwrap();
        let result = execute(Compiled::new(&context, module, Linkage::Bitcode, None), &[]);
        assert!(
            matches!(result, Ok(0..=4)),
            "native sort kernel was not resolved: {result:?}"
        );
    }

    #[test]
    fn rejects_nul_argument_before_module_transfer() {
        let error = run_module("main", true, &["bad\0arg".into()]).unwrap_err();
        assert_eq!(error, "script argument contains NUL");
    }

    #[test]
    fn missing_entry_returns_a_lookup_error() {
        for (name, defined) in [("other", true), ("main", false)] {
            let error = run_module(name, defined, &[]).unwrap_err();
            assert!(
                error.starts_with("could not compile JIT entry point:"),
                "{error}"
            );
        }
    }
}
