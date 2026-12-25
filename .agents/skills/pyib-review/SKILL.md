---
name: pyib-review
description: >-
  Review and verify a task packet implemented by a smaller model (Qwen, DeepSeek,
  etc.) in pyib. Checks diff scope, cross-layer invariants, warnings, tests, and
  either approves the slice or writes a targeted fix packet.
---

# pyib-review (Reviewer Role — Gemini Neon)

Use this skill after an implementer model finishes a packet in `.agents/tasks/<slug>.md`.

## Procedure
1. Read `.agents/tasks/<slug>.md` (including the **Implementer Handoff Report**).
2. Inspect `git status -s` and `git diff --stat`, then read the full `git diff` for changed files.
3. Check for common smaller-model failure modes in `pyib`:
   - Edits outside **Allowed Files** or unrelated formatting churn.
   - New runtime `TAG_*` switches in `src/compiler/` outside `protocol.rs`.
   - String-table calls (`pyib_str_buffer`, `pyib_str_length`, `pyib_str_new`) added to `runtime/core/bigint.c`.
   - Missing `bytecode` ↔ `source-only` parity.
   - Mismatched C runtime declarations between `pyib_rt.h` and `src/runtime_api.rs`.
   - GC root / handle generation / `NaN` vs string compare code mistakes (`pyib_string_cmp` must be clamped to `-1`/`0`/`1`).
   - Tests weakened or moved from refusal → success without justification.
4. Run the verification commands in WSL if not already verified on the exact current diff:
   - `python3 tools/verify_slice.py --quick`
   - `python3 tools/verify_slice.py --case tests/cases/<slug>.py` (when applicable)
   - `python3 tools/verify_slice.py --full` (before merging a multi-slice wave)
5. **Verdict**:
   - **Approve**: update packet `Status:` to `done` and summarize what passed. Do **not** commit or push unless the user asks.
   - **Request fixes**: list exact file, line, bug, and fix in a short follow-up section of the packet (set `Status:` back to `ready`) so the implementer can fix it in one pass. If the bug is subtle/cross-layer, fix it directly only if the user asks.
