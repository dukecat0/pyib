//! The pyib runtime ABI, declared once.
//!
//! `runtime_api!` expands to two things from one list:
//!
//!   * [`RUNTIME_API`], which the emitter walks to declare the functions in
//!     every module it generates, and
//!   * an `extern "C"` block, which makes the same functions callable from Rust
//!     so `runtime/*.c` can be unit-tested directly.
//!
//! The second is also the drift guard. `build.rs` links the runtime archive
//! into pyib itself, so a function listed here and missing from `runtime/` is a
//! link error during `cargo build` -- not a miscompile found later by whichever
//! test program first calls it.

/// A parameter or return type in the runtime ABI, in the terms the emitter
/// needs to build an LLVM function type.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum Ty {
    F64,
    I32,
    /// `_Bool`, which clang lowers to `i1 zeroext` on the targets pyib builds
    /// for -- so it lines up with the `bool_type()` the emitter already uses.
    Bool,
    Ptr,
    Void,
}

/// One runtime function's signature.
pub(crate) struct Sig {
    pub(crate) name: &'static str,
    pub(crate) params: &'static [Ty],
    pub(crate) ret: Ty,
}

/// The Rust spelling of an ABI kind.
///
/// Declarations below name the *ABI kind*, not the Rust type, and this derives
/// the Rust type from it. The other direction does not work: a `$t:ty` capture
/// becomes an opaque AST node, so a later arm cannot tell `bool` from
/// `*const u8` and everything silently falls through to the catch-all. That
/// mistake produced a module calling `pyib_string_eq` as if it returned a
/// pointer, which LLVM accepted and the type checker could not see.
///
/// Every pointer is `*const u8`, since Rust's pointee type is not part of the
/// C ABI; callers that want a sharper type cast at the call site.
macro_rules! rust_ty {
    (F64) => { f64 };
    (I32) => { i32 };
    (Bool) => { bool };
    (Ptr) => { *const u8 };
    (Void) => { () };
}

macro_rules! runtime_api {
    ($( fn $name:ident ( $($param:ident : $pty:ident),* $(,)? ) -> $ret:ident; )*) => {
        pub(crate) const RUNTIME_API: &[Sig] = &[
            $(
                Sig {
                    name: stringify!($name),
                    params: &[$(Ty::$pty),*],
                    ret: Ty::$ret,
                },
            )*
        ];

        extern "C" {
            $( pub(crate) fn $name ( $($param : rust_ty!($pty)),* ) -> rust_ty!($ret); )*
        }

        /// Takes the address of every declaration above so the linker has to
        /// resolve all of them when pyib itself is linked.
        ///
        /// Without this the guard would be much weaker than it looks: `cc`
        /// links `libpyib_rt.a` as an archive, and an archive member nothing
        /// references is simply never pulled in. A function named here and
        /// missing from `runtime/` would then build fine and fail only when
        /// some generated program called it.
        #[used]
        static LINK_GUARD: LinkGuard<{ [$( stringify!($name) ),*].len() }> =
            LinkGuard([$( $name as *const () ),*]);
    };
}

/// Raw pointers are not `Sync`, and a `static` must be. Nothing ever reads
/// this -- it exists to create link-time references.
struct LinkGuard<const N: usize>([*const (); N]);
unsafe impl<const N: usize> Sync for LinkGuard<N> {}

runtime_api! {
    // String table.
    fn pyib_str_table_init(data: Ptr, lengths: Ptr, count: I32) -> Void;
    fn pyib_str_new(data: Ptr, length: I32) -> F64;

    // Comparison.
    fn pyib_string_eq(lhs: F64, rhs: F64) -> Bool;
    fn pyib_string_cmp(lhs: F64, rhs: F64) -> I32;

    // Methods.
    fn pyib_str_startswith(subject: F64, affix: F64) -> Bool;
    fn pyib_str_endswith(subject: F64, affix: F64) -> Bool;
    fn pyib_str_lower(subject: F64) -> F64;
    fn pyib_str_upper(subject: F64) -> F64;
    fn pyib_str_strip_ws(subject: F64, left: Bool, right: Bool) -> F64;
    fn pyib_str_strip_chars(subject: F64, chars: F64, left: Bool, right: Bool) -> F64;
    fn pyib_str_replace(subject: F64, from: F64, to: F64) -> F64;
    fn pyib_str_count(subject: F64, needle: F64) -> F64;
    fn pyib_str_find(subject: F64, needle: F64) -> F64;
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::ffi::CString;

    /// Install a small constant table so the string helpers have something to
    /// read, and return the ids. The leaks are deliberate: the table borrows
    /// constant pointers for the life of the process, exactly as it does in a
    /// compiled program.
    fn init_table(values: &[&str]) -> Vec<f64> {
        let owned: Vec<CString> = values.iter().map(|v| CString::new(*v).unwrap()).collect();
        let ptrs: Vec<*const u8> = owned.iter().map(|v| v.as_ptr() as *const u8).collect();
        let lengths: Vec<i32> = values.iter().map(|v| v.len() as i32).collect();
        unsafe {
            pyib_str_table_init(
                ptrs.as_ptr() as *const u8,
                lengths.as_ptr() as *const u8,
                values.len() as i32,
            );
        }
        std::mem::forget(owned);
        std::mem::forget(ptrs);
        std::mem::forget(lengths);
        (0..values.len()).map(|i| i as f64).collect()
    }

    fn text(id: f64) -> String {
        unsafe {
            let index = id as usize;
            let ptr = *pyib_string_ptrs_addr().add(index);
            let len = *pyib_string_lengths_addr().add(index) as usize;
            String::from_utf8_lossy(std::slice::from_raw_parts(ptr as *const u8, len)).into_owned()
        }
    }

    // The table globals live in C; reach them the same way generated code does.
    extern "C" {
        static pyib_string_ptrs: *mut *mut u8;
        static pyib_string_lengths: *mut i32;
    }
    unsafe fn pyib_string_ptrs_addr() -> *mut *mut u8 {
        pyib_string_ptrs
    }
    unsafe fn pyib_string_lengths_addr() -> *mut i32 {
        pyib_string_lengths
    }

    /// The whole suite shares one process-global string table, so it runs as a
    /// single test rather than fighting over initialisation order.
    #[test]
    fn string_runtime() {
        let ids = init_table(&[
            "hello",   // 0
            "he",      // 1
            "lo",      // 2
            "HELLO",   // 3
            "",        // 4
            "  pad  ", // 5
            "xyx",     // 6
            "x",       // 7
            "l",       // 8
            "L",       // 9
            "abcabc",  // 10
        ]);
        let (hello, he, lo, upper_hello, empty) = (ids[0], ids[1], ids[2], ids[3], ids[4]);
        let (pad, xyx, x, l, big_l, abcabc) = (ids[5], ids[6], ids[7], ids[8], ids[9], ids[10]);

        // Equality is by content, and ids are not canonical: a runtime copy of
        // "hello" must still compare equal to the constant.
        let rebuilt = unsafe { pyib_str_new(b"hello".as_ptr(), 5) };
        assert_ne!(rebuilt, hello, "a fresh string gets a fresh id");
        assert!(unsafe { pyib_string_eq(hello, rebuilt) });
        assert!(unsafe { pyib_string_eq(hello, hello) });
        assert!(!unsafe { pyib_string_eq(hello, he) });

        // Ordering: shared prefix falls back to length.
        assert!(unsafe { pyib_string_cmp(he, hello) } < 0);
        assert!(unsafe { pyib_string_cmp(hello, he) } > 0);
        assert_eq!(unsafe { pyib_string_cmp(hello, rebuilt) }, 0);

        assert!(unsafe { pyib_str_startswith(hello, he) });
        assert!(!unsafe { pyib_str_startswith(he, hello) }, "affix longer than subject");
        assert!(unsafe { pyib_str_endswith(hello, lo) });
        assert!(!unsafe { pyib_str_endswith(hello, he) });
        assert!(unsafe { pyib_str_startswith(hello, empty) }, "empty affix always matches");

        assert_eq!(text(unsafe { pyib_str_upper(hello) }), "HELLO");
        assert_eq!(text(unsafe { pyib_str_lower(upper_hello) }), "hello");
        assert_eq!(text(unsafe { pyib_str_lower(empty) }), "");

        assert_eq!(text(unsafe { pyib_str_strip_ws(pad, true, true) }), "pad");
        assert_eq!(text(unsafe { pyib_str_strip_ws(pad, true, false) }), "pad  ");
        assert_eq!(text(unsafe { pyib_str_strip_ws(pad, false, true) }), "  pad");
        assert_eq!(text(unsafe { pyib_str_strip_chars(xyx, x, true, true) }), "y");
        assert_eq!(text(unsafe { pyib_str_strip_chars(xyx, x, true, false) }), "yx");

        assert_eq!(text(unsafe { pyib_str_replace(hello, l, big_l) }), "heLLo");
        assert_eq!(text(unsafe { pyib_str_replace(hello, l, empty) }), "heo");
        // Documented divergence: an empty `old` is a no-op, not CPython's
        // insert-between-every-character.
        assert_eq!(text(unsafe { pyib_str_replace(hello, empty, x) }), "hello");

        // Non-overlapping, and an empty needle matches len + 1 times.
        assert_eq!(unsafe { pyib_str_count(hello, l) }, 2.0);
        assert_eq!(unsafe { pyib_str_count(abcabc, abcabc) }, 1.0);
        assert_eq!(unsafe { pyib_str_count(hello, empty) }, 6.0);
        assert_eq!(unsafe { pyib_str_count(hello, xyx) }, 0.0);

        assert_eq!(unsafe { pyib_str_find(hello, l) }, 2.0);
        assert_eq!(unsafe { pyib_str_find(hello, lo) }, 3.0);
        assert_eq!(unsafe { pyib_str_find(hello, empty) }, 0.0);
        assert_eq!(unsafe { pyib_str_find(hello, xyx) }, -1.0);
    }

    /// The emitter looks functions up by name, so a duplicate row would make
    /// one of them unreachable and the shadowed signature silently wrong.
    #[test]
    fn signature_names_are_unique() {
        let mut names: Vec<&str> = RUNTIME_API.iter().map(|entry| entry.name).collect();
        names.sort_unstable();
        let count = names.len();
        names.dedup();
        assert_eq!(names.len(), count, "duplicate name in RUNTIME_API");
    }
}
