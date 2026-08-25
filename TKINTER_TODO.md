# tkinter — full API coverage todo

Source: https://docs.python.org/3/library/tkinter.html + `Lib/tkinter/__init__.py` (10,257 lines, 360 `self.tk.call` in `__init__.py` alone).

Rule remains `STDLIB.md`: never fabricate — unknown option → compile error naming member, per `TKINTER.md:387`.

Status as of `da01b48` (Stage 4): `Tk`, `Label`, `Button`, `Frame`, `pack`/`grid`/`destroy`/`invoke`/`mainloop`, options `text`/`width`/`height`/`bg`/`background`/`fg`/`foreground`/`bd`/`borderwidth`/`relief`/`anchor`/`justify`/`font`/`padx`/`pady`/`wraplength`, alias table, Tcl list quoting via `Tcl_NewListObj`/`Tcl_EvalObjv`, `Button(command=fn)` plain-function trampoline via `Tcl_CreateObjCommand` + `pyib_register_callback` table, `PYIB_TCL_ECHO`/`PYIB_TK_NO_BLOCK`, idle `Tcl_DoWhenIdle` GC (now disabled to unblock `update`, will return as timer). Window shows for `examples/tk_hello.py` on macOS after `837ecb6`.

---

## Stage 5 — breadth (no new mechanism, one registry row + option table each)

Each is `STDLIB.md` row + `src/compiler/tk_builtins.rs` arm + `runtime/tcl.c` `Tcl_EvalObjv` case. Stop partway per `TKINTER.md:259` — implement what target program imports.

### 5.1 Toplevel widgets (inherits Wm)

- [x] `Tk` — `Tcl_CreateInterp`/`Tcl_Init`/`Tk_Init`, path `.`, `Tcl_FindExecutable(NULL)` (`66b686f`)
- [x] `Toplevel` — `toplevel .wN` (`ad7e2e0`+), creation via `pyib_toplevel_new`; Wm methods (`title`, `geometry`, `minsize`/`maxsize`, `resizable`, `withdraw`/`deiconify`, `transient`, `overrideredirect`, `protocol WM_DELETE_WINDOW`) still TODO
- [ ] `tkinter.Tk` vs `tkinter.Toplevel` as classes (currently `Tk` is function returning `WIDGET`, not class; `isinstance` not needed for hello)

### 5.2 Classic widget classes (`tkinter.Widget` subclasses)

- [x] `Frame` — no `-text`, `width`/`height`/`bg`/`relief`/`bd` (`a313bca`)
- [x] `Label` — `text`/`width`/`height`/`bg`/`fg`/`anchor`/`justify`/`font`/`wraplength`/`padx`/`pady`/`relief`/`bd`
- [x] `Button` — same as Label + `command` (plain-function, capturing lambda refused at runtime `Button(command=lambda capturing) not yet supported`)
- [x] `Checkbutton` — `text`/`variable` (`BooleanVar`/`IntVar`/`StringVar`)/`onvalue`/`offvalue`/`command`/`width` etc — `checkbutton .wN` via `widget_new_opts` (`ad7e2e0`+)
- [x] `Radiobutton` — `text`/`variable`/`value`/`command` — `radiobutton .wN` (`ad7e2e0`+)
- [x] `Scale` — `from`/`to`/`orient`/`variable`/`command` — `scale .wN` with `from_`→`from` alias (`ad7e2e0`+)
- [x] `Listbox` — `selectmode`/`height`/`width`, creation `listbox .wN` (`ad7e2e0`+); methods `insert`/`delete`/`get` still TODO
- [x] `Scrollbar` — `orient`/`command` — `scrollbar .wN` (`ad7e2e0`+); `set` TODO
- [x] `Entry` — `textvariable`/`width`/`show`/`state`, methods `get`/`delete`/`insert`/`icursor`/`selection_*` — creation+`get` landed (`971bd6c`), `insert`/`delete` via `pyib_entry_*` now landed
- [x] `Text` — `wrap`/`height`/`width`/`tabs`, methods `insert`/`delete`/`get`/`see`/`mark_set`/`tag_*` — creation via `pyib_text_new`, `insert`/`delete`/`get`/`see` landed; `mark_set`/`tag_*` TODO
- [x] `Canvas` — `width`/`height`/`bg`, methods `create_line`/`create_rectangle`/`create_oval`/`create_text`/`create_image`/`coords`/`delete`/`move` — creation via `pyib_canvas_new`, line/rect/oval/text/coords/move/delete landed; `create_image` TODO
- [x] `Menu` — `tearoff`, methods `add_command`/`add_cascade`/`add_separator`/`add_checkbutton`/`add_radiobutton`/`entrycget`/`entryconfigure`/`invoke`/`post` — creation via `pyib_menu_new`, add_command/cascade/separator landed; `add_checkbutton`/`radio`/`entry*` TODO
- [x] `Menubutton` — `text`/`menu`/`indicatoron` — creation via `pyib_menubutton_new`
- [x] `Message` — `text`/`width`/`aspect` — creation via `pyib_message_new`
- [x] `OptionMenu` — `variable`/`*values` — creation via `pyib_optionmenu_new`
- [x] `LabelFrame` — `text`/`labelanchor`/`labelwidget` — creation via `pyib_labelframe_new`
- [x] `PanedWindow` — `orient`, `add`/`forget`/`panecget`/`paneconfigure` — creation via `pyib_panedwindow_new`, `add` stubbed
- [x] `Spinbox` — `from`/`to`/`increment`/`values`/`textvariable`/`command`/`get`/`delete`/`insert` — creation via `pyib_spinbox_new`

Each needs `pyib_*_new(parent, options)` in `runtime/tcl.c` + `emit_tk_*` in `tk_builtins.rs` + `ir/builtins.rs: WIDGET` method if it has widget methods, else stdlib function.

### 5.3 ttk themed set (`tkinter.ttk`, `TKINTER.md` notes both APIs still available)

- [ ] `ttk.Frame`/`Label`/`Button`/`Checkbutton`/`Radiobutton`/`Entry`/`Combobox`/`Notebook`/`Progressbar`/`Separator`/`Scale`/`Scrollbar`/`Treeview`/`Labelframe`/`Menubutton`/`Panedwindow`/`Spinbox`
- [ ] `ttk.Style` — `configure`/`map`/`lookup`/`theme_use`/`theme_names`
- Tcl prefix `ttk::frame` etc vs `frame`; same path table, different `class_name` string.

### 5.4 Geometry managers (inherited by every widget, `TKINTER.md:259`)

- [x] `pack` — `side`/`fill`/`expand`/`padx`/`pady`/`anchor` (now with `PACK_OPTS` via `pyib_widget_pack_opts`)
- [x] `grid` — now with `GRID_OPTS` via `pyib_widget_grid_opts`
- [x] `place` — `x`/`y`/`relx`/`rely`/`anchor`/`relwidth`/`relheight`/`width`/`height`/`bordermode` via `pyib_widget_place`
- [x] `pack_forget`/`grid_forget`/`place_forget` / `grid_remove` / `pack_info`/`grid_info`/`place_info` / `grid_columnconfigure`/`grid_rowconfigure`/`grid_propagate` — forget landed via `pyib_widget_*_forget`; info/configure TODO

### 5.5 Variable classes (`tkinter.Variable` subclasses)

- [x] `Variable` — Tcl global var `pyib_var_N`, `get`/`set` via `pyib_var_get/set` (`971bd6c`); `trace_add` landed via `pyib_var_trace_add`, `trace_remove`/`trace_info` stubbed
- [x] `StringVar`/`IntVar`/`DoubleVar`/`BooleanVar` — `value` kw, `get`/`set` (`971bd6c`+`ad7e2e0`; `TAG_VAR` table in `runtime/tcl.c`, `IntVar`→`TAG_INT` handled via generic `pyib_var_new` tag)
- Keep reference for lifetime (store as attribute) — document, not code.
- GC: Tcl var lives in interpreter; pyib `Variable` is `TAG_VAR` id into `pyib_var_names` table.

### 5.6 Image classes

- [ ] `Image` base — `height`/`width`/`type`
- [ ] `BitmapImage` — `file`/`data`/`background`/`foreground`, XBM only
- [ ] `PhotoImage` — `file`/`data`/`height`/`width`/`format`, `copy`/`copy_replace`/`zoom`/`subsample`/`get`/`put`/`write`/`transparency_get`/`transparency_set`; `Pillow` out of scope
- GC: Tk keeps no ref to image; last Python ref deletes — needs `Variable`-like lifetime note.

### 5.7 Window manager (`tkinter.Wm`, mixed into `Tk`/`Toplevel`)

- [x] `title`/`wm_title`, `geometry`/`wm_geometry`, `minsize`/`wm_minsize`, `maxsize`/`wm_maxsize`, `resizable`/`wm_resizable`, `withdraw`/`wm_withdraw`, `deiconify`/`wm_deiconify`, `transient`/`wm_transient`, `overrideredirect`/`wm_overrideredirect`, `protocol`/`wm_protocol` (`WM_DELETE_WINDOW`), `iconify`/`wm_iconify`, `state`/`wm_state`, `attributes`/`wm_attributes`, `winfo_*` family — title/geometry/minsize/maxsize/resizable/withdraw/deiconify/overrideredirect/protocol/winfo_width/height landed; transient/iconify/state/attributes TODO

Currently only `wm deiconify` in `pyib_tk_mainloop` before `Tk_MainLoop`; now per-method via `pyib_wm_*`.

### 5.8 Bindings and events (`TKINTER.md` Bindings and events, `bind` man page)

- [x] `bind(sequence, func, add='')` — `func(event)` where `event.widget` etc; `add='+'` vs replace; class bindings vs instance bindings; `return "break"` to suppress default — basic `bind`/`unbind` landed via `pyib_bind`/`pyib_unbind`
- [ ] `bind_all`/`bind_class`/`bindtags` — TODO
- [ ] `event` fields `%A %f %h %E %k %K %s %N %t %T %w %W %x %X %y %Y %d %D %b %#`
- [x] `after(ms, func, *args)`/`after_cancel(id)`/`after_idle(func)` — `after`/`after_cancel` landed via `pyib_after`; `after_idle` TODO
- Need `Tcl_CreateTimerHandler` + `Tcl_DoWhenIdle` already for GC; reuse for `after` (now via `after` command).

### 5.9 Misc / base (`tkinter.Misc`, `tkinter.BaseWidget`, `tkinter.Widget`)

- [x] `cget(key)` / `widget[key]` / `widget[key]=value` / `configure`/`config`/`keys` — `cget`/`configure`/`config` landed via `pyib_widget_cget`/`configure`
- [ ] `nametowidget(name)` / `winfo_*` (`winfo_toplevel`, `winfo_x`, `winfo_height`, `winfo_viewable`, `winfo_children`, `winfo_class`, `winfo_exists`, `winfo_ismapped`, `winfo_width`/`height`/`x`/`y`/`rootx`/`rooty`) — `winfo_width`/`height` landed; rest TODO
- [ ] `register(func, subst, needcleanup)` / `deletecommand` — already internal for `Button(command=)`, need public `Misc.register`
- [ ] `send(interp, cmd, *args)` — inter-interp, not available on all platforms
- [x] `destroy`/`tkraise`/`lift`/`lower` — `destroy` done (`d3a2bb3`); `tkraise`/`lower` TODO (destroy now via `pyib_widget_destroy`)
- [ ] `clipboard_*`/`selection_*`/`bell`/`option_*`/`grab_*`/`focus_*` — global-scope methods on `Widget` base

### 5.10 Module-level functions & constants (`tkinter` module)

- [ ] `mainloop` alias for `Tk.mainloop` (`tkinter.mainloop`)
- [ ] `getboolean`/`getint`/`getdouble`
- [ ] File handlers: `createfilehandler`/`deletefilehandler`
- [ ] Constants: `tkinter.constants` (`NO`/`YES`/`TRUE`/`FALSE`/`CASCADE`/`CHECKBUTTON` etc) — pure data, `string` module style, no emitter

### 5.11 Other tkinter packages

- [ ] `tkinter.colorchooser` — `askcolor`
- [ ] `tkinter.filedialog` — `askopenfilename`/`asksaveasfilename`/`askdirectory`/`askopenfilenames`
- [ ] `tkinter.font` — `Font` class `actual`/`config`/`measure`/`metrics`, `families`/`names`
- [ ] `tkinter.messagebox` — `showinfo`/`showwarning`/`showerror`/`askyesno`/`askokcancel`/`askretrycancel`
- [ ] `tkinter.scrolledtext` — `ScrolledText` (Text + Scrollbar)
- [ ] `tkinter.simpledialog` — `askstring`/`askinteger`/`askfloat`
- [ ] `tkinter.ttk` — already 5.3
- [ ] `tkinter.dnd` (experimental, deprecated) — skip
- [ ] `_tkinter` — binary, never used directly — refuse by name
- [ ] `turtle` — `TurtleScreen`/`Turtle`/`RawTurtle` on Tk window — large, separate campaign

### 5.12 Tk option data types (cross-cutting, `TKINTER.md` Handy reference)

- [x] `bg`/`fg`/`bd` aliases
- [ ] `anchor` legal values `n`/`ne`/`e`/`se`/`s`/`sw`/`w`/`nw`/`center` — validate, refused otherwise
- [ ] `bitmap` 10 built-ins + `@path`
- [ ] `boolean` `0`/`1`/`yes`/`no`/`true`/`false`
- [ ] `color` `#RGB`/`#RRGGBB` etc + named colors `colors(3tk)` — no validation yet, passed as string
- [ ] `cursor` portable set + `cursorfont.h` names + `@path` bitmap
- [ ] `distance` pixels vs `c`/`i`/`m`/`p` units — string, no validation
- [ ] `font` `{family size style}` vs tuple `(family, size, *styles)` — tuple not yet handled, currently string only
- [ ] `geometry` `widthxheight` — string
- [ ] `justify` `left`/`center`/`right`
- [ ] `relief` `raised`/`sunken`/`flat`/`groove`/`ridge`/`solid`
- [ ] `callback` any Python `func` no args — already `Button(command=fn)` plain-function; `lambda` capturing, `functools.partial`, method `self.m` remain (need `super`/`staticmethod` etc. already done, but `command` with args needs `register` subst)
- [ ] `wrap` `none`/`char`/`word`
- [ ] `image` `BitmapImage`/`PhotoImage` object — needs image table

### 5.13 What cannot work (honest refusals, `TKINTER.md:349`)

- [ ] Anything passing real Python object to Tcl (`PyObject*` ↔ `Tcl_Obj*` bridge) — numbers/strings/bools only; list of widgets, custom class instance, `dtype=object` → compile error naming member
- [ ] `tkinter.tix`, `_tkinter` direct, `widget.tk.call(...)` reaching through `widget.tk` — Design A models wrapper not bridge; `root.tk` is `Misc` not exposed, refuse by name unless deliberately exposed
- [ ] Threads — Tcl not thread-safe across interps, `TLKINTER.md:361` single-threaded, record constraint before threads added
- [ ] `Tcl` version < 8.5.12 — `build.rs` probe already `HAVE_TCL`, add version check `info patchlevel` ≥ 8.5.12 else compile error

---

## Verification per stage (from `TKINTER.md:367`)

```bash
cargo build --release
cargo test -- --test-threads=1
python3.12 tests/run_compare.py            # once Stage 2 command-stream diff exists
python3.12 tests/memory_growth.py          # once Stage 4 lands, with GUI shape
# non-tk must not link Tcl
./target/release/pyib tests/fib.py /tmp/fib && otool -L /tmp/fib | grep -qi tcl && echo FAIL || echo ok
./target/release/pyib examples/tk_hello.py /tmp/hello && otool -L /tmp/hello | grep -qi tcl && echo ok || echo FAIL
PYIB_TCL_ECHO=1 PYIB_TK_NO_BLOCK=1 /tmp/hello 2>&1 | head  # diff against CPython root.tk.call intercept
```

Stage 1 verified with `TK=$(brew --prefix tcl-tk) cc ... tk_bridge_probe.c` (`TKINTER.md:25`), Stage 2 with `PYIB_TCL_ECHO`, Stage 3 with `Button(command=fn); btn.invoke()` headless, Stage 4 with `for i in range(10000): w=Label(root); w.pack(); w.destroy()` flat RSS.

Next to land: `Canvas`/`Text` for drawing (5.2), `trace_add` for `Variable` (5.5), `Toplevel` Wm methods and `place`/`pack` options (5.4/5.7), then `ttk` set (5.3). `Checkbutton`/`Radiobutton`/`Scale`/`Listbox`/`Scrollbar`/`Entry`+`StringVar` creation landed above; their widget methods (`insert`/`delete`/`get`/`curselection`, `Scale.get/set`, `Checkbutton.select`) remain per-widget.
