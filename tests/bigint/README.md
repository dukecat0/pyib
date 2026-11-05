# Native BigInt integration contract

The backend preserves the existing payload/tag ABI and is integrated into the
production compiler. Direct-driver coverage below is separate from the
production matrix described in [the test guide](../README.md#staged-bigint-support).

- Upstream LibTomMath v1.3.0 commit `95d80fd8229d05dd6cb4ec88bc8d4f5377ff00ef` fetched directly from `https://github.com/libtom/libtommath.git`.
- Compile `runtime/bigint.c` plus every **sorted** `third_party/libtommath/*.c` into BOTH the archive and bitcode. Current subset has 45 C sources.
- Required flags on BOTH paths: `-Ithird_party/libtommath -include third_party/libtommath/pyib_ltm_config.h`. Config selects the exact dependency closure and fixed upstream multiplication cutoffs; no per-file source modifications. Do not compile the subset with default `LTM_ALL`.
- `void pyib_gc_note_allocation(size_t bytes)` reports table growth and retained limb bytes, including recycled rows, as saturating allocation debt. It never invokes collection; generated safepoints spill roots before collecting.
- Include standalone `bigint.h` after tag definitions in `pyib_rt.h` (or directly where needed). BIGINT=35, INT=18; legacy float=0, bool=1.
- Leaf GC: begin clears marks; mark validates/marks one handle; sweep releases unmarked rows and returns remaining **live row count**. `pyib_bigint_release(double)` tolerates already-released/stale valid packed handles (must never free a new occupant), like other runtime release paths. Ordinary accesses reject malformed, stale, and dead handles.
- `pyib_bigint_init()` resets/free all table state; `pyib_bigint_shutdown()` does likewise. Call init at actual module initialization before running user code (beside `pyib_gc_init`/`pyib_str_table_init`). This matters for archive JIT: runtime C static state survives successive modules. The backend cannot see generated module initialization on its own. Shutdown is optional at process exit; required for leak-free in-process teardown. Module boundaries invalidate old handles.
- API signatures in `runtime/bigint.h` are authoritative. Stage 1 must pass before stage 2 implementation starts.
- Inline operands may include legacy exact i64/f64 values outside the contiguous small range. Materialize them as integers before arithmetic. Results demote only within `±(2**53-1)`; a BigInt handle is never an f64 numeric operand.
- `pyib_int_binary` operations 3/4 implement floor division/modulo. `pyib_int_divmod` computes the pair once, returning quotient payload plus quotient-tag/remainder-payload/remainder-tag out parameters. Heap outputs are new owned rows, not aliases of operand handles; neither output may be used as a raw double. Zero divisors are checked in the compiler before the terminating backend-domain guard.
- Stage 3 (`--stage 3`) runs division differential cases as well as the earlier storage/arithmetic corpora. The production matrix additionally checks caught zero/type errors, independently escaping pair elements and region reclamation of discarded pairs.

Direct tests: `CC=clang-22 python3.12 tests/fuzz_bigint.py --stage 1`, then same with `PYIB_SANITIZE=1`. Stage 2 uses `--stage 2`. `--linkage archive` separately compiles the backend/dependency archive; `--linkage bitcode` separately compiles and llvm-links the backend/dependency bitcode. Both run the actual C driver and CPython differential corpus. See `TDD.md` for ordered RED/GREEN evidence and passing commands. No compiler/AOT/JIT coverage is claimed by this standalone driver.
