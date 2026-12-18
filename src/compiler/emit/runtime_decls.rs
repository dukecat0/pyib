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
    let functions: HashMap<&'static str, FunctionValue<'ctx>> = RUNTIME_API
        .iter()
        .map(|sig| {
            let function = module.add_function(sig.name, fn_type(context, sig), None);
            if PURE.contains(&sig.name) {
                mark_pure(context, function);
            }
            (sig.name, function)
        })
        .collect();
    RuntimeFns { functions }
}

/// Runtime functions whose result depends on their arguments and nothing else.
///
/// Declaring it is what lets LLVM *delete* a call whose result goes unused. A
/// declaration with no body is otherwise assumed to do anything at all, so a
/// dead call survives every pass -- which is exactly what happened when the
/// `abs(z) <= c` rewrite replaced the comparison and left the `hypot` behind,
/// still running once an iteration for a value nothing read.
///
/// The bar for this list is the C meaning of `__attribute__((const))`: reads no
/// memory, writes none, cannot trap, and returns. A function that touches any
/// of pyib's tables reads memory and does not belong here however pure it
/// looks.
const PURE: &[&str] = &["pyib_complex_abs_parts"];

fn mark_pure<'ctx>(context: &'ctx Context, function: FunctionValue<'ctx>) {
    use inkwell::attributes::AttributeLoc;
    // `memory(none)`, not `readnone`: LLVM 16 folded the old spelling into one
    // `memory` attribute whose value encodes the effects, and by LLVM 22 the
    // old name is rejected outright -- "Attribute 'readnone' does not apply to
    // functions". Zero is the encoding for "no effects on any location".
    for (name, value) in [
        ("memory", 0),
        ("nounwind", 0),
        ("willreturn", 0),
        ("speculatable", 0),
    ] {
        let kind = inkwell::attributes::Attribute::get_named_enum_kind_id(name);
        // A name this LLVM does not know comes back as 0, and adding it would
        // be an invalid attribute rather than a missed optimisation.
        if kind != 0 {
            function.add_attribute(
                AttributeLoc::Function,
                context.create_enum_attribute(kind, value),
            );
        }
    }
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
