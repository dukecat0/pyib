# Task Packet: <Short Imperative Title>

- **ID / Slug:** `<slug>`
- **Planned by:** Gemini Neon
- **Implementer:** `<Qwen / DeepSeek / local model>`
- **Status:** `ready` <!-- ready | in_progress | needs_review | blocked | done -->
- **Branch / Base commit:** `main` (`<hash>`)

## 1. Goal
One paragraph stating the exact behavior change and how we will know it is done.

## 2. Scope Boundary
### In Scope
- <Specific behavior 1>
- <Specific behavior 2>

### Out of Scope (do NOT do these)
- No unrelated refactors or formatting churn.
- <Explicit non-goal>

## 3. Allowed Files
Only modify or create these files (stop and report `blocked` if another file is required):
- `path/to/file.rs` (`function_name`, approx lines X–Y)
- `runtime/core/file.c` (`c_helper_name`)
- `tests/cases/<slug>.py` (new differential test)

## 4. Context & Exact Reference
- Reference pattern to mirror: `<file>:<function>`
- Key invariants to preserve:
  - [ ] `bytecode` and `source-only` parity (or explain why N/A)
  - [ ] No new runtime `TAG_*` switches in `src/compiler/` (route dynamic dispatch to C runtime)
  - [ ] No string-table calls inside `runtime/core/bigint.c`
  - [ ] `pyib_rt.h` and `src/runtime_api.rs` signatures match
  - [ ] `snapshot_schema.rs` updated if adding IR enum variants

## 5. Step-by-Step Implementation Plan
1. **<File 1>**: <Exact change to make, including types/signatures/edge cases.>
2. **<File 2>**: <Exact change to make.>
3. **<Test file>**: <Exact cases to assert, matching CPython stdout.>

## 6. Verification Commands (run in WSL)
```bash
python3 tools/verify_slice.py --quick
python3 tools/verify_slice.py --case tests/cases/<slug>.py
# Add any extra targeted checks here, e.g.:
# python3 tests/fuzz/fuzz_bigint.py
```

## 7. Implementer Handoff Report
Fill in when finished (leave blank until done):
- **Files changed:**
- **Verification results:** (paste summary lines)
- **Known gaps / blockers:**
- **Status:** `needs_review` | `blocked`
