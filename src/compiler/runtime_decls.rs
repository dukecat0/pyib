use super::*;
use crate::runtime_api::{Sig, Ty, RUNTIME_API};

// Declaring the linked runtime in the generated module.
//
// These are declarations only -- no body -- so they resolve at link time
// against the archive `main.rs` puts on the clang command line. That is the
// whole difference from the helpers the emitter still builds itself: those are
// `Linkage::Internal` with a body constructed out of builder calls, these are
// ordinary C compiled once.
//
// The signatures come from `crate::runtime_api`, which also generates the Rust
// `extern "C"` block the runtime's unit tests call. One list, so the emitter
// and the C cannot disagree about a type.

/// Every runtime function, by name, ready to `build_call`.
pub(crate) struct RuntimeFns<'ctx> {
    functions: HashMap<&'static str, FunctionValue<'ctx>>,
}

impl<'ctx> RuntimeFns<'ctx> {
    /// Look up a declaration. Panics on an unknown name for the same reason
    /// `runtime_api::sig` does: the name is a literal in the compiler, so a
    /// miss is a typo rather than a runtime condition.
    pub(crate) fn get(&self, name: &str) -> FunctionValue<'ctx> {
        *self
            .functions
            .get(name)
            .unwrap_or_else(|| panic!("runtime function {name} was never declared"))
    }
}

/// Declare all of [`RUNTIME_API`] in `module`.
pub(crate) fn declare_runtime<'ctx>(
    context: &'ctx Context,
    module: &Module<'ctx>,
) -> RuntimeFns<'ctx> {
    let functions = RUNTIME_API
        .iter()
        .map(|sig| (sig.name, module.add_function(sig.name, fn_type(context, sig), None)))
        .collect();
    RuntimeFns { functions }
}

fn fn_type<'ctx>(context: &'ctx Context, sig: &Sig) -> inkwell::types::FunctionType<'ctx> {
    let params: Vec<inkwell::types::BasicMetadataTypeEnum<'ctx>> = sig
        .params
        .iter()
        .map(|ty| basic_type(context, *ty).into())
        .collect();
    match sig.ret {
        Ty::Void => context.void_type().fn_type(&params, false),
        ret => {
            use inkwell::types::BasicType;
            basic_type(context, ret).fn_type(&params, false)
        }
    }
}

fn basic_type<'ctx>(context: &'ctx Context, ty: Ty) -> BasicTypeEnum<'ctx> {
    match ty {
        Ty::F64 => context.f64_type().into(),
        Ty::I32 => context.i32_type().into(),
        Ty::Bool => context.bool_type().into(),
        Ty::Ptr => context.ptr_type(AddressSpace::default()).into(),
        Ty::Void => unreachable!("void is not a basic type"),
    }
}

/// Declare a global the runtime defines. No initializer, so the global gets
/// external linkage and the linker binds it to the C definition -- generated
/// code and the runtime then share one table.
pub(crate) fn extern_global<'ctx, T: inkwell::types::BasicType<'ctx>>(
    module: &Module<'ctx>,
    ty: T,
    name: &str,
) -> PointerValue<'ctx> {
    let global = module.add_global(ty, None, name);
    global.set_linkage(Linkage::External);
    global.as_pointer_value()
}
