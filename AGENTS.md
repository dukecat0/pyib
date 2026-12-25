# AGENTS.md — Guardrails for pyib Implementers

You are working on **pyib**, a Python-to-native compiler (Rust + LLVM 22 + C runtime).
When implementing a task packet from `.agents/tasks/<slug>.md`, stay strictly inside the
packet's **Allowed Files** and **In Scope** sections. Do not refactor unrelated code.

## Environment
- Build and test inside **WSL** (Linux/LLVM 22):
  `wsl -e bash -lc "cd /mnt/c/Users/user/Desktop/Code/pyib && <cmd>"`
- Always build with warnings as errors:
  `RUSTFLAGS='-D warnings' CFLAGS='-Werror' cargo build --release`

## Hard Invariants
1. **Both frontends stay in parity**: Changes to language/builtin lowering usually affect
   both `src/python_bridge/mod.rs` (bytecode) and `src/frontend/stack.rs` (`source-only`).
2. **Runtime tag-switch ratchet**: Do not add new runtime `TAG_*` switches in
   `src/compiler/` outside `protocol.rs`. Route dynamic tag dispatch through C runtime
   helpers in `runtime/core/` instead. Check with `tests/checks/architecture_checks.py`.
3. **Standalone C linkage**: `runtime/core/bigint.c` is compiled standalone by
   `tests/fuzz/fuzz_bigint.py` without string-table globals. Pass raw `(const char *, int32_t)`
   spans instead of calling `pyib_str_buffer`/`pyib_str_length` inside `bigint.c`.
4. **C runtime ↔ Rust ABI**: Any new C runtime helper in `runtime/core/pyib_rt.h` must also
   be declared in `src/runtime_api.rs` with matching types.
5. **IR & snapshot exhaustiveness**: New `Builtin`, `BuiltinType`, or `Inst` variants must
   update `src/ir/tags.rs`, `src/ir/escape.rs`, and `src/snapshot/snapshot_schema.rs`.
6. **Do not commit, push, or touch unrelated/untracked files** unless explicitly asked.

## Key Files (large — search before reading)
- `src/compiler/codegen/inst.rs` (~5,500 lines)
- `src/frontend/stack.rs` (~3,650 lines)
- `src/compiler/emit/ops.rs` (~3,400 lines)
- `src/compiler/entry.rs` (~2,600 lines)
- `src/runtime_api.rs` (~2,300 lines)
- `src/ir/program.rs` (~2,000 lines)
- `runtime/core/builtins.c`, `runtime/core/bigint.c`, `runtime/core/equal.c`

## Verification
After editing, run the verifier specified in your task packet:
```bash
python3 tools/verify_slice.py --quick
python3 tools/verify_slice.py --case tests/cases/<name>.py
```
Report exact command output and stop if a failure falls outside your task packet's scope.
