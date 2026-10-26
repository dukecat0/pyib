use crate::backend::{CompilationContext, Compiled};
use crate::runtime::Linkage;
use inkwell::AddressSpace;

fn run(name: &str, defined: bool, missing_symbol: bool) -> Result<i32, String> {
    let context = CompilationContext::new();
    let llvm = context.llvm();
    let module = llvm.create_module("goose-ownership-test");
    let i32_type = llvm.i32_type();
    let signature = i32_type.fn_type(
        &[
            i32_type.into(),
            llvm.ptr_type(AddressSpace::default()).into(),
        ],
        false,
    );
    let entry = module.add_function(name, signature, None);
    if defined {
        let builder = llvm.create_builder();
        builder.position_at_end(llvm.append_basic_block(entry, "entry"));
        let result = if missing_symbol {
            let missing = module.add_function(
                "pyib_intentionally_missing",
                i32_type.fn_type(&[], false),
                None,
            );
            builder
                .build_call(missing, &[], "missing")
                .unwrap()
                .try_as_basic_value()
                .basic()
                .unwrap()
        } else {
            entry.get_first_param().unwrap()
        };
        builder.build_return(Some(&result)).unwrap();
    }
    module.verify().unwrap();
    crate::goose::execute(
        Compiled::new(&context, module, Linkage::Bitcode, None),
        &["script.py".into(), "a b".into()],
    )
}

#[test]
#[ignore = "requires the optional Goose executor library; source tools/setup_goose_jit.sh activation"]
fn ownership_and_failures() {
    assert!(std::env::var_os("PYIB_GOOSE_EXECUTOR").is_some());
    // Each error transfers and disposes its module; a later successful call
    // verifies cleanup and clearing the per-thread bridge error state.
    assert!(run("not_main", true, false)
        .unwrap_err()
        .contains("does not define main"));
    assert!(run("main", false, false)
        .unwrap_err()
        .contains("does not define main"));
    assert!(run("main", true, true)
        .unwrap_err()
        .contains("could not compile JIT entry point"));
    assert_eq!(run("main", true, false).unwrap(), 2);
    let wrong_thread = std::thread::spawn(|| run("main", true, false))
        .join()
        .unwrap();
    assert!(wrong_thread.unwrap_err().contains("initialization thread"));
    assert_eq!(run("main", true, false).unwrap(), 2);
}
