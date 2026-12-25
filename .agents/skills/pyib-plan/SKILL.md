---
name: pyib-plan
description: >-
  Break down a pyib feature, bug fix, or GitHub issue into small, self-contained
  task packets under .agents/tasks/ designed for smaller implementer models
  (such as Qwen or DeepSeek). Use when Gemini Neon is acting as planner/architect.
---

# pyib-plan (Planner Role — Gemini Neon)

Your job is to **design and slice the work**, not to write the full implementation.
Produce small, crystal-clear task packets that a ~27B–32B coding model (Qwen, DeepSeek,
etc.) can execute accurately without guessing cross-layer invariants.

## Rules for Good Slices
1. **Keep slices small**: ideally 1–3 files and one cohesive behavior per packet.
   If a feature touches frontend + IR + codegen + C runtime, split it into ordered
   packets (`01-c-runtime.md`, `02-ir-and-codegen.md`, `03-frontend-parity.md`, etc.)
   where each packet compiles and passes verification on its own.
2. **Pinpoint locations**: `pyib` has 3,000–5,500 line files. Always include exact
   file paths, function names, and approximate line ranges so the implementer does
   not waste context searching.
3. **Make invariants explicit**:
   - Dynamic tag dispatch belongs in C runtime helpers (`runtime/core/`), not new
     `TAG_*` switches in `src/compiler/` (`architecture_checks.py` enforces this).
   - `runtime/core/bigint.c` must remain linkable standalone (for `tests/fuzz/fuzz_bigint.py`).
   - Any C runtime API addition needs both `runtime/core/pyib_rt.h` and `src/runtime_api.rs`.
   - Keep `bytecode` (`src/python_bridge/mod.rs`) and `source-only` (`src/frontend/stack.rs`) in parity.
   - Do not ask the implementer to modify `overview.html` or unrelated files.
4. **Provide exact verification**: list the exact `tools/verify_slice.py` commands and
   any relevant checks (`fuzz_bigint.py`, `ir_entry_allocas.py`, `cpython_compat.py gate`).

## Procedure
1. Read only the minimal code needed to verify exact signatures, helpers, and line numbers.
2. Copy `.agents/tasks/TEMPLATE.md` to `.agents/tasks/<slug>.md` (or numbered series).
3. Fill every section completely — especially **Allowed Files**, **Step-by-Step Implementation Plan**, and **Verification Commands**.
4. Leave **Implementer Handoff Report** blank and set **Status** to `ready`.
5. Tell the user the exact packet path(s) and give them a one-line prompt they can hand to Qwen / DeepSeek:
   > `Read AGENTS.md and implement .agents/tasks/<slug>.md. Stay strictly inside Allowed Files and run the Verification Commands in WSL.`
