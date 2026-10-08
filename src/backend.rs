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
}
