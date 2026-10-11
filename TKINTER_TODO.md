# Remaining tkinter work

Follow [STDLIB.md](STDLIB.md): unsupported members must be refused by name.
[TKINTER.md](TKINTER.md) records the Tcl/Tk bridge design. A registry entry or
generic Tcl call alone does not establish Python-compatible behavior.

## Callbacks and lifetime

- Retain captured closures, bound methods and partials with their environments;
  release them on replacement, cancellation, command deletion and widget teardown.
  Current callbacks use function indices; several paths discard captures, while
  widget creation explicitly refuses captured lambdas.
- Preserve callback arguments and results: event substitutions, `after(..., *args)`,
  `register` substitution and `return "break"` need Python-compatible
  behavior rather than a no-argument trampoline.
- Schedule collection safely during the Tcl event loop. The former idle handler
  was disabled because it interfered with window updates; use a measured timer
  approach with live callback roots and event-loop regression coverage.
- Measure real-display widget churn against matching CPython/Tcl/Tk versions.
  Keep it separate from the headless memory ratchet.
- Verify Variable and Image lifetime behavior, including references stored as
  attributes, Tcl-side deletion and collector interaction.

## Partial API coverage

- Finish Variable `trace_remove` and `trace_info`.
- Finish PhotoImage operations beyond construction and dimension/type queries:
  `copy`, `copy_replace`, `zoom`, `subsample`, `get`, `put`, `write` and
  transparency methods. Preserve copy and image lifetime semantics.
- Audit `ttk.Style` method dispatch and result types; construction and runtime
  helpers do not establish working method coverage.
- Implement and test Python wrapper semantics for geometry info, `nametowidget`,
  `register`/`deletecommand`, class/global bindings, selection, grab and focus.
  Generic widget-subcommand forwarding cannot substitute for Tcl commands whose
  command structure or result type differs.
- Complete Event fields beyond the current basic widget/x/y substitutions.
- Implement file-handler registration and deletion with retained callback values.
- Validate bitmap, cursor and color options where Python/Tk requires it.
- Check the Tcl minimum version during probing instead of treating the presence
  of headers as a version check.
- Treat `turtle` as a separate campaign when a target program needs it.

## Scope and verification

The bridge is single-threaded and does not expose CPython's object bridge,
`widget.tk.call`, direct `_tkinter`, or `tkinter.tix`. Pillow integration is
outside the current image scope. Keep named refusal tests for these boundaries.

```bash
cargo build --release
cargo test -- --test-threads=1
python3.12 tests/run_compare.py
python3.12 tests/memory_growth.py
```

Check headless Tcl command streams with `PYIB_TCL_ECHO=1` and
`PYIB_TK_NO_BLOCK=1`, then verify real-display behavior separately. Compare
callback invocation, return values and errors against CPython. Verify that
programs without Tk usage do not acquire a Tcl/Tk link dependency.
