# Supporting tkinter in pyib

**Yes, and it is a different problem from numpy — an easier one.**

That is worth stating first because the instinct after `NUMPY.md` is wrong here.
numpy had to be *rebuilt* because a C extension is written against CPython's
object model — `PyObject *`, refcounts, a GIL — and pyib has none of it. tkinter
is not that. `_tkinter` is a **bridge**, not an implementation: it embeds a Tcl
interpreter and pushes command *strings* at it. Tcl and Tk are ordinary C
libraries with a plain C ABI, and anything that can call C can drive them.

So pyib does not reimplement Tk. It **links Tk**, exactly as CPython does.

Read [`STDLIB.md`](STDLIB.md) first — its rule still governs. And read
[`NUMPY.md`](NUMPY.md) for the contrast, because the shape of the work is
genuinely different and copying numpy's approach here would be wasted effort.

---

## The proof

Fifty lines of C, no Python anywhere, against `libtcl8.6` and `libtk8.6` as they
already sit on this machine. The program is kept as
`examples/tk_bridge_probe.c`; build and run it with:

```bash
TK=$(brew --prefix tcl-tk)
cc -std=c11 -I$TK/include/tcl-tk examples/tk_bridge_probe.c -L$TK/lib -ltcl8.6 -ltk8.6 -o /tmp/tk_probe
DYLD_LIBRARY_PATH=$TK/lib /tmp/tk_probe
```


```c
Tcl_Interp *interp = Tcl_CreateInterp();
Tcl_Init(interp);
Tk_Init(interp);                                   /* -> ok */
Tcl_CreateObjCommand(interp, "pyib_cb_0", on_click, NULL, NULL);
Tcl_Eval(interp,
    "button .b -text {Hi} -command pyib_cb_0\n"
    "pack .b\n");
Tcl_Eval(interp, "pyib_cb_0");                     /* -> "callback fired from Tcl" */
```

Output:

```
Tk_Init: ok
widget built; last result = 5
callback fired from Tcl
tcl version = 8.6.14
```

That is the entire tkinter architecture. Six symbols carry it:

| symbol | what it is for |
|---|---|
| `Tcl_CreateInterp` | the interpreter, one per program |
| `Tcl_Init` / `Tk_Init` | load Tcl's and Tk's script libraries |
| `Tcl_Eval` | run a command string — this is what every widget call becomes |
| `Tcl_GetStringResult` | read the answer back |
| `Tcl_CreateObjCommand` | **expose a compiled function to Tcl as a command** — the event hinge |
| `Tk_MainLoop` | the event loop |

`Tcl_CreateObjCommand` is the one that makes this viable at all. It is how a
button press reaches compiled native code, and it needs nothing from CPython.

---

## How much Python is actually involved

The stdlib's `tkinter` is 10,257 lines across 14 files, and `__init__.py` alone
is 4,669. That number is misleading: **`self.tk.call(...)` appears 360 times in
`__init__.py`**, and almost everything else is option-name plumbing around those
calls. The layer is a marshaller, not logic.

What that layer uses, counted from its AST, against what pyib does today:

| construct | uses / files | pyib today |
|---|---|---|
| **`**kwargs` on a def** | **205 / 11** | ✗ `'f' has no parameter named 'a'` |
| class with a base | 132 / 9 | ✓ |
| star unpacking | 75 / 7 | ✓ |
| `*args` on a def | 71 / 4 | ✓ |
| `try` / `except` | 65 / 10 | ✓ |
| generator expression | 4 / 2 | ✗ |
| lambda | 3 / 3 | ✓ |
| `__getattr__` | 1 | ✗ |

And the things a *user's* tkinter program needs, all measured as working today:

```
callback   passing a function as a value, then calling it   OK
inherit    class B(A) with an overridden method             OK
vararg     def f(*a)                                        OK
strfmt     building a command string by concatenation       OK
dictopt    iterating a dict of options                      OK
```

**`**kwargs` is the one real language blocker**, and it is what `Widget.__init__(self, master, cnf={}, **kw)` is built on.

---

## Two designs. Take the first.

### Design A — reimplement the marshalling layer (recommended)

A `tkinter` registry module, per `STDLIB.md`: rows for `Tk`, `Label`, `Button`,
`Entry`, `Frame`, `pack`, `grid`, `mainloop`, and emitters that build a Tcl
command string and call `pyib_tcl_eval`. A widget is a new tag whose payload is
an id into a table of Tcl path names (`.b`, `.f.e1`).

Bounded, exact, and it needs no new language features. It is the numpy playbook
applied to the *thin* layer rather than to Tk itself.

### Design B — compile the real `tkinter/__init__.py`

Needs `**kwargs`, `__getattr__`, generator expressions, and 10k lines of dynamic
Python to compile correctly — and buys nothing Design A does not, because the
Python layer has no behaviour of its own worth preserving. **Do not start here.**
If `**kwargs` lands for other reasons, revisit; not before.

---

## Stage 1 — the interpreter, and a window

The smallest thing that proves the whole path: a compiled binary that opens a
window with one label.

```python
import tkinter as tk
root = tk.Tk()
tk.Label(root, text="hello").pack()
root.mainloop()
```

1. `runtime/tcl.c` — a new runtime source wrapping the six symbols above.
   `pyib_tcl_init()`, `pyib_tcl_eval(const char *)`, `pyib_tcl_result()`.
   One interpreter per process, in a static.
2. `build.rs` — link `-ltcl8.6 -ltk8.6`, and **find them rather than hardcoding
   a path**. `pkg-config tcl tk` where it exists; a configure-style probe
   otherwise. This is the first external library pyib has ever linked, so the
   discovery is part of the task, not a detail.
3. `TAG_WIDGET` and a table of Tcl path names, following `runtime/arrays.c`'s
   shape — a row per widget, a generation column, a release.
4. Registry rows for `Tk`, `Label`, `pack`, `mainloop`.

**Verify:**
```bash
cargo build --release
./target/release/pyib examples/tk_hello.py && ./examples/tk_hello
```
A window appears, or `Tk_Init` reports why not. There is no differential test
yet — Stage 4 is what makes one possible, and until then this stage is verified
by looking at it.

---

## Stage 2 — options, which is most of the surface

`Label(root, text="hi", width=10, bg="white")` becomes
`label .l -text {hi} -width 10 -background white`.

Three things to get right, and each is a place to be quietly wrong:

1. **Quoting.** A user string containing `{`, `}`, `[`, `$` or a backslash is a
   Tcl injection, not a label. Tcl's rules are not shell's and not C's — use
   `Tcl_Merge`/`Tcl_NewStringObj` and the object API rather than building
   strings, or transcribe the brace rules exactly. **Building the command by
   concatenation is what this stage must not do**, however tempting the probe
   above makes it look.
2. **Option aliases.** `bg` is `-background`, `fg` is `-foreground`, and there
   are dozens. The table is in Tk's own documentation; transcribe it.
3. **Keyword arguments.** Every widget constructor is keywords, and a registry
   function today declares a fixed list. Either declare the options per widget
   (verbose, exact, and it makes an unknown option a *compile* error, which is
   better than Tk's runtime one), or land `**kwargs` first.

**Verify:**
```bash
cargo test -- --test-threads=1
python3.12 tests/run_compare.py
```
Compare the **generated Tcl command string**, not the window. Have the runtime
echo each command under an environment variable and diff that against what
CPython's tkinter sends for the same program — `root.tk.call` is interceptable
in Python, so the reference side is a dozen lines. That comparison is the whole
testing story for this project, and it is worth building at this stage rather
than later.

---

## Stage 3 — callbacks

`Button(root, text="Go", command=on_go)` — `on_go` is a compiled function.

`Tcl_CreateObjCommand` registers a C function under a Tcl name; the emitter
allocates a name (`pyib_cb_0`), registers a trampoline, and passes the name as
`-command`. The trampoline looks the pyib function up in the same table
`CallValue` already uses for a function held as a value — which **already
works**, and is the single most important thing this project does not have to
build.

Two constraints:

- **A callback that raises** must not unwind through Tcl's C frames. Catch at
  the trampoline, report, return `TCL_ERROR`.
- **Closures.** `command=lambda: f(x)` is the idiomatic spelling and closures are
  half-landed (worklist Task 3). Until they are, `command=` takes a plain
  function and a lambda capturing anything is refused by name.

**Verify:**
```bash
python3.12 tests/run_compare.py
```
Drive it headlessly: `Tcl_Eval` of `event generate .b <Button-1>` fires a real
button press with no user, so a callback that prints is an ordinary stdout diff.
This is the point at which GUI code becomes testable like everything else.

---

## Stage 4 — the event loop, and the two things it breaks

`mainloop()` does not return. Every program pyib has compiled so far runs to
completion, and two subsystems assume it.

1. **The collector never runs.** A safepoint is placed only at the header of a
   loop in a *module body* (`collect.c` explains why). A program that calls
   `Tk_MainLoop` reaches no such header again, so nothing is ever collected and
   a long-lived GUI grows without bound. The fix is a safepoint driven from the
   event loop — Tcl's `Tcl_DoWhenIdle` is the hook, and the root set at that
   point is the module globals, which is exactly the set `pyib_gc_init` already
   registers.
2. **Regions.** A callback's frame enters and leaves a region normally, but the
   *widgets* it creates outlive it. Escape analysis must treat anything reaching
   a Tcl command as escaping — Tcl holds the reference now, and nothing in the
   IR can see that.

**Verify:**
```bash
python3.12 tests/memory_growth.py
```
Add a GUI shape to the ratchet: a callback that creates and destroys a widget,
fired ten thousand times through `event generate`. Flat RSS is the pass
condition. Without this, item 1 is invisible until someone leaves a program open
for an hour.

---

## Stage 5 — breadth

Widgets, in the order real programs use them: `Frame`, `Entry`, `Text`,
`Canvas`, `Checkbutton`, `Radiobutton`, `Listbox`, `Scrollbar`, `Menu`,
`Toplevel`. Then geometry: `grid` (options, weights), `place`. Then
`StringVar`/`IntVar` and `trace`, `after()`, `bind()`, and the `ttk` themed set.

Each is a registry row and an option table. None changes a decision, which makes
this the stage to **stop partway through on purpose**: implement what a target
program imports, not the manual.

**Verify:** one Tcl-command-stream comparison per widget, per Stage 2.

---

## Paying the cost only when the program uses it

**A program that does not import `tkinter` must not link Tcl.** That is not a
nice-to-have: pyib's premise is a self-contained binary, and a GUI dependency on
every `hello.py` would give it away for nothing.

It works, and the seam already exists — `-lm` in `src/main.rs` is conditional
today, just on the target rather than on the program. The import set is known
long before clang runs (`pruning.rs` already decides which modules are compiled
in), so the flags are a lookup, not an analysis.

Three levels, and only the middle one is subtle.

### 1. The link flags — trivial

Add `-ltcl8.6 -ltk8.6` to the clang command only when `tkinter` is in the import
graph. One `if` beside the existing `-lm`.

### 2. The runtime object — measured, and it depends on a flag

`runtime/tcl.c` lives in the runtime like every other source, and it references
symbols only libtcl provides. Whether that leaks into unrelated programs depends
on which of pyib's two link strategies is in play (`src/runtime.rs`):

| strategy | a program that never uses tkinter |
|---|---|
| **archive** (`libpyib_rt.a`) | links clean — the linker never pulls `tcl.o`, because nothing references it |
| **bitcode** (preferred) | links clean **only because `-Wl,-dead_strip` is passed** |

Tested rather than assumed. With the bitcode path and the dead-strip flag
removed:

```
Undefined symbols for architecture arm64:
  "_Tcl_Eval", referenced from: ...
```

So the bitcode path's cleanliness rests entirely on a flag that is currently
there for *size* reasons. **That is a hazard with a name: `src/main.rs` skips
dead-stripping on Windows**, because the MSVC linker rejects both GNU and ld64
spellings. On Windows + bitcode, a `tcl.bc` in the runtime would break the link
of every program that does not use it.

Two ways out, and it is worth picking one deliberately:

* **Keep `tcl.c` out of `RUNTIME_SOURCES` entirely** and compile it into the
  program only when tkinter is imported, the way the emitter already decides
  which tables to allocate. Robust on every platform and every link strategy.
* **Rely on selective linking**, and add a test that a non-tkinter program links
  with no Tcl on the system at all. Cheaper, and the test is the part that makes
  it safe.

The first is the better default precisely because it does not depend on a flag
whose reason for existing is unrelated.

### 3. Build-time availability — the fallback that must exist

Separate question: what if the machine *building pyib* has no Tcl headers?
`build.rs` must probe (`pkg-config tcl tk`, then the usual prefixes) and set a
cfg. Without it, `import tkinter` becomes a compile error naming the reason —
*this pyib was built without Tk support* — which is `STDLIB.md`'s rule applied
to a build option rather than to a member.

That refusal is not a limitation to apologise for. It is the difference between
a compiler that tells you why and one that emits a binary which dies at startup.

## What is left over, and it is not nothing

Even conditionally, a tkinter binary needs `libtcl8.6` and `libtk8.6` at runtime
*and* Tk's script library on disk — `Tk_Init` reads `init.tcl` and a directory of
`.tcl` files, which is why `TCL_LIBRARY`/`TK_LIBRARY` exist. Ship them or depend
on the machine having them. Static linking solves the libraries and **not** the
script directory.

So the honest framing is: conditional linking removes the cost from every program
that does not draw a window, which is the important half. The GUI programs
themselves stop being single-file deliverables, and no amount of build
configuration changes that.

Set against it: this is the *only* way tkinter can work. There is no version
where Tk is reimplemented — it is a windowing toolkit with two decades of
platform-specific code, and the whole point of the design above is that nobody
has to.

---

## What cannot work

- **Anything passing a real Python object to Tcl.** `_tkinter` converts
  `PyObject *` to `Tcl_Obj *` and back; pyib's values are `{double, tag}` pairs.
  Numbers, strings and booleans convert cleanly. A list of widgets, a custom
  class instance, or `dtype=object`-shaped anything does not.
- **`tkinter.tix`, `_tkinter` used directly**, or any program that reaches
  through `widget.tk` to send its own Tcl. Design A models the wrapper, not the
  bridge, so `root.tk.call(...)` in user code has no equivalent — unless it is
  deliberately exposed, which is a small addition and worth considering.
- **Threads.** Tcl is not thread-safe across interpreters and tkinter's rule is
  that only the thread that made the interpreter may call it. pyib is
  single-threaded, so this is currently free — and it is a constraint to record
  before threads are ever added.

---

## The verification that applies to every stage

```bash
cargo build --release
cargo test -- --test-threads=1
python3.12 tests/run_compare.py            # once Stage 2's command-stream diff exists
python3.12 tests/memory_growth.py          # once Stage 4 lands, with a GUI shape
```

Plus one check that belongs to no stage and guards the whole premise:

```bash
# A program with no tkinter in it must link with no Tcl anywhere in sight.
./target/release/pyib tests/hello.py && otool -L tests/hello | grep -i tcl && echo FAIL || echo ok
```

`ldd` rather than `otool -L` off macOS. This is the test that catches the
dead-strip dependency in §2 before a platform without dead-stripping does.

And the rule that decides ties, unchanged from `STDLIB.md`: **an error naming the
member beats a subtly different answer.** It applies with extra force here,
because a wrong Tcl command string does not crash — it builds a slightly wrong
window, and nobody diffs a window.
