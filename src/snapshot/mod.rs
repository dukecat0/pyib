#[cfg(all(
    feature = "compact-ir",
    target_os = "linux",
    target_pointer_width = "64"
))]
pub(crate) mod compact_ir;

#[cfg(all(
    any(test, feature = "compact-ir"),
    target_os = "linux",
    target_pointer_width = "64"
))]
pub(crate) mod ir_snapshot;
