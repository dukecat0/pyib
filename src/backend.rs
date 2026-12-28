//! The compiler/backend boundary is a verified LLVM module, not serialized IR.
//!
//! A compilation context owns LLVM's shared context. Inkwell borrows it during
//! codegen; ORC retains it when a module is transferred. AOT only serializes at
//! the file boundary. Runtime linkage travels with the module in both paths.

use crate::runtime::Linkage;
use inkwell::context::Context;
use inkwell::llvm_sys::orc2::*;
use inkwell::module::Module;
use std::mem::ManuallyDrop;

pub(crate) struct CompilationContext {
    llvm: ManuallyDrop<Context>,
    shared: LLVMOrcThreadSafeContextRef,
}

impl CompilationContext {
    pub(crate) fn new() -> Self {
        // SAFETY: ORC owns the new context. The Inkwell wrapper must never
        // dispose it; shared owners (including submitted modules) do that.
        unsafe {
            let llvm = ManuallyDrop::new(Context::create());
            let shared = LLVMOrcCreateNewThreadSafeContextFromLLVMContext(llvm.raw());
            Self { llvm, shared }
        }
    }

    pub(crate) fn llvm(&self) -> &Context {
        &self.llvm
    }
}

impl Drop for CompilationContext {
    fn drop(&mut self) {
        // SAFETY: unsubmitted modules borrow self and have already dropped.
        // Submitted modules hold their own reference to the shared context.
        unsafe { LLVMOrcDisposeThreadSafeContext(self.shared) }
    }
}

pub(crate) struct Compiled<'ctx> {
    context: &'ctx CompilationContext,
    module: Module<'ctx>,
    runtime: Linkage,
    /// Describes the pruned units and the same Program codegen consumed.
    pub(crate) ir_report: Option<String>,
}

/// Optional native libraries required by the final, optimized LLVM module.
/// Keep this metadata with the artifact instead of rediscovering it in text IR.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub(crate) struct LinkRequirements {
    pub(crate) tk: bool,
    pub(crate) readline: bool,
    pub(crate) native_sort: bool,
    pub(crate) sqlite: bool,
    pub(crate) ssl: bool,
}

impl LinkRequirements {
    fn include(&mut self, name: &std::ffi::CStr) {
        let bytes = name.to_bytes();
        self.native_sort |= bytes == b"pyib_sort_simd_target" || bytes == b"pyib_sort_simd_f64";
        self.sqlite |= bytes.starts_with(b"pyib_sqlite_")
            || bytes.starts_with(b"sqlite3_")
            || bytes.starts_with(b"pyib_zlib_")
            || bytes == b"deflateInit2_"
            || bytes == b"inflateInit2_"
            || bytes == b"adler32"
            || bytes == b"crc32"
            || bytes == b"zlibVersion";
        self.ssl |= bytes.starts_with(b"pyib_ssl_")
            || bytes.starts_with(b"SSL_")
            || bytes.starts_with(b"TLS_")
            || bytes.starts_with(b"X509_")
            || bytes.starts_with(b"ASN1_")
            || bytes.starts_with(b"BIO_")
            || bytes.starts_with(b"BN_")
            || bytes.starts_with(b"ERR_")
            || bytes.starts_with(b"OBJ_")
            || bytes.starts_with(b"OPENSSL_")
            || bytes.starts_with(b"OpenSSL_")
            || bytes == b"i2d_X509";
        self.tk |= bytes.starts_with(b"Tcl_")
            || bytes.starts_with(b"Tk_")
            || name
                .to_str()
                .is_ok_and(|name| tcl_runtime_symbols().contains(name));
        self.readline |= bytes == b"pyib_input"
            || bytes.starts_with(b"pyib_rl_")
            || name
                .to_str()
                .is_ok_and(|name| readline_native_symbols().contains(name));
    }
}

impl<'ctx> Compiled<'ctx> {
    pub(crate) fn new(
        context: &'ctx CompilationContext,
        module: Module<'ctx>,
        runtime: Linkage,
        ir_report: Option<String>,
    ) -> Self {
        assert_eq!(module.get_context().raw(), context.llvm().raw());
        Self {
            context,
            module,
            runtime,
            ir_report,
        }
    }

    pub(crate) fn module(&self) -> &Module<'ctx> {
        &self.module
    }

    pub(crate) fn runtime(&self) -> Linkage {
        self.runtime
    }

    pub(crate) fn link_requirements(&self) -> LinkRequirements {
        let mut needs = LinkRequirements::default();
        for function in self.module.get_functions() {
            needs.include(function.get_name());
        }
        // Inlining can erase every wrapper while retaining native globals
        // such as history_length and rl_completion_entry_function.
        for global in self.module.get_globals() {
            needs.include(global.get_name());
        }
        needs
    }

    pub(crate) fn into_thread_safe_module(self) -> ThreadSafeModule {
        let module = self.module.as_mut_ptr();
        // SAFETY: the module was created in self.context, checked by new().
        // ORC takes sole ownership of the module and shares context ownership.
        // Forget Inkwell's wrapper so it cannot dispose the transferred module.
        let shared = unsafe { LLVMOrcCreateNewThreadSafeModule(module, self.context.shared) };
        std::mem::forget(self.module);
        ThreadSafeModule(shared)
    }
}

/// Derive archive entry points from their implementation so adding a Tk
/// runtime function cannot silently omit its native-library dependency.
fn tcl_runtime_symbols() -> &'static std::collections::HashSet<&'static str> {
    static SYMBOLS: std::sync::OnceLock<std::collections::HashSet<&'static str>> =
        std::sync::OnceLock::new();
    SYMBOLS.get_or_init(|| {
        let mut names = std::collections::HashSet::new();
        for line in include_str!("../runtime/stdlib/tcl.c").lines() {
            if line.starts_with(|c: char| c.is_whitespace()) {
                continue;
            }
            let Some(open) = line.find('(') else { continue };
            let name = line[..open]
                .rsplit(|c: char| !(c.is_alphanumeric() || c == '_'))
                .next()
                .unwrap_or("");
            if name.starts_with("pyib_") {
                names.insert(name);
            }
        }
        names
    })
}

/// Readline's native API has rl_ names and history names without a common
/// prefix. Derive exact identifiers from its adapter rather than depending on
/// wrapper functions or LLVM's incidental inlined block names surviving.
fn readline_native_symbols() -> &'static std::collections::HashSet<&'static str> {
    static SYMBOLS: std::sync::OnceLock<std::collections::HashSet<&'static str>> =
        std::sync::OnceLock::new();
    SYMBOLS.get_or_init(|| {
        include_str!("../runtime/stdlib/readline.c")
            .split(|c: char| !(c.is_ascii_alphanumeric() || c == '_'))
            .filter(|name| {
                *name == "readline" || name.starts_with("rl_") || name.contains("history")
            })
            .collect()
    })
}

/// Owns a module until it is submitted to ORC, including on early error paths.
pub(crate) struct ThreadSafeModule(LLVMOrcThreadSafeModuleRef);

impl ThreadSafeModule {
    /// The receiving LLVM API must consume this handle even on failure.
    pub(crate) fn into_raw(self) -> LLVMOrcThreadSafeModuleRef {
        let raw = self.0;
        std::mem::forget(self);
        raw
    }
}

impl Drop for ThreadSafeModule {
    fn drop(&mut self) {
        // SAFETY: into_raw prevents this drop for modules already transferred.
        unsafe { LLVMOrcDisposeThreadSafeModule(self.0) }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn transferred_module_keeps_context_alive() {
        let shared = {
            let context = CompilationContext::new();
            let module = context.llvm().create_module("retained-context");
            Compiled::new(&context, module, Linkage::Archive, None).into_thread_safe_module()
        };
        // Disposing this after the original context handle has dropped must
        // still be safe: the module owns the remaining shared reference.
        drop(shared);
    }

    #[test]
    fn artifact_keeps_runtime_and_report_with_module() {
        let context = CompilationContext::new();
        let module = context.llvm().create_module("artifact");
        let compiled = Compiled::new(&context, module, Linkage::Bitcode, Some("ir report".into()));
        assert_eq!(compiled.runtime(), Linkage::Bitcode);
        assert_eq!(compiled.ir_report.as_deref(), Some("ir report"));
        assert_eq!(compiled.module().get_name().to_bytes(), b"artifact");
    }

    #[test]
    fn link_requirements_follow_runtime_and_inlined_library_symbols() {
        for name in ["pyib_tk_new", "pyib_var_set", "Tcl_CreateInterp", "Tk_Init"] {
            let context = CompilationContext::new();
            let module = context.llvm().create_module("tk-link");
            module.add_function(name, context.llvm().void_type().fn_type(&[], false), None);
            let compiled = Compiled::new(&context, module, Linkage::Archive, None);
            let needs = compiled.link_requirements();
            assert!(needs.tk, "missing Tk dependency for {name}");
            assert!(!needs.readline);
        }
    }

    #[test]
    fn readline_requirements_follow_archive_and_bitcode_symbols() {
        for name in ["pyib_input", "pyib_rl_parse_and_bind", "readline"] {
            let context = CompilationContext::new();
            let module = context.llvm().create_module("readline-link");
            module.add_function(name, context.llvm().void_type().fn_type(&[], false), None);
            let compiled = Compiled::new(&context, module, Linkage::Bitcode, None);
            assert_eq!(
                compiled.link_requirements(),
                LinkRequirements {
                    tk: false,
                    readline: true,
                    native_sort: false,
                    sqlite: false,
                    ssl: false,
                },
                "missing readline dependency for {name}",
            );
        }
    }

    #[test]
    fn printed_library_names_do_not_add_link_dependencies() {
        let context = CompilationContext::new();
        let module = context.llvm().create_module("no-optional-libraries");
        let message = context.llvm().const_string(
            b"@Tcl_CreateInterp @Tk_Init pyib_tk_new pyib_input pyib_rl_ @readline( pyib_sort_simd_f64",
            true,
        );
        module
            .add_global(message.get_type(), None, "message")
            .set_initializer(&message);
        for name in [
            "pyib_input_example",
            "py_fn___main___add_history",
            "py_fn___main___history_get",
        ] {
            module.add_function(name, context.llvm().void_type().fn_type(&[], false), None);
        }
        let compiled = Compiled::new(&context, module, Linkage::Bitcode, None);
        assert_eq!(compiled.link_requirements(), LinkRequirements::default());
    }

    #[test]
    fn native_sort_helpers_keep_the_native_archive_dependency() {
        for name in ["pyib_sort_simd_target", "pyib_sort_simd_f64"] {
            let context = CompilationContext::new();
            let module = context.llvm().create_module("native-sort");
            module.add_function(name, context.llvm().void_type().fn_type(&[], false), None);
            let compiled = Compiled::new(&context, module, Linkage::Bitcode, None);
            assert_eq!(
                compiled.link_requirements(),
                LinkRequirements {
                    native_sort: true,
                    ..LinkRequirements::default()
                }
            );
        }
    }

    #[test]
    fn a_module_can_require_both_optional_libraries() {
        let context = CompilationContext::new();
        let module = context.llvm().create_module("both-libraries");
        for name in ["Tcl_CreateInterp", "readline"] {
            module.add_function(name, context.llvm().void_type().fn_type(&[], false), None);
        }
        let compiled = Compiled::new(&context, module, Linkage::Bitcode, None);
        assert_eq!(
            compiled.link_requirements(),
            LinkRequirements {
                tk: true,
                readline: true,
                native_sort: false,
                sqlite: false,
                ssl: false,
            }
        );
    }

    #[test]
    fn ssl_requirements_follow_archive_and_bitcode_symbols() {
        for name in ["pyib_ssl_ctx_new", "SSL_connect", "X509_free"] {
            let context = CompilationContext::new();
            let module = context.llvm().create_module("ssl-link");
            module.add_function(name, context.llvm().void_type().fn_type(&[], false), None);
            let compiled = Compiled::new(&context, module, Linkage::Bitcode, None);
            assert!(
                compiled.link_requirements().ssl,
                "missing ssl dependency for {name}"
            );
        }
    }

    #[test]
    fn inlined_readline_history_calls_and_globals_keep_the_library() {
        for name in [
            "add_history",
            "stifle_history",
            "unstifle_history",
            "history_get",
            "replace_history_entry",
            "rl_parse_and_bind",
        ] {
            let context = CompilationContext::new();
            let module = context.llvm().create_module("inlined-history");
            module.add_function(name, context.llvm().void_type().fn_type(&[], false), None);
            let compiled = Compiled::new(&context, module, Linkage::Bitcode, None);
            assert!(
                compiled.link_requirements().readline,
                "missing history API {name}"
            );
        }
        for name in ["rl_line_buffer", "history_length", "pyib_rl_callback_table"] {
            let context = CompilationContext::new();
            let module = context.llvm().create_module("inlined-readline-global");
            module.add_global(context.llvm().i32_type(), None, name);
            let compiled = Compiled::new(&context, module, Linkage::Bitcode, None);
            assert!(
                compiled.link_requirements().readline,
                "missing readline global {name}"
            );
        }
    }
}
