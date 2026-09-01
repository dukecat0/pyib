# Adding standard-library support to pyib

pyib compiles Python bytecode to LLVM IR. A module like `os` has no Python
source pyib can lower, so its members are *declared* in a registry and *emitted*
as native code. This file is the procedure for adding one, written to be
followed end to end without reading the rest of the compiler first.

Everything the compiler needs to know about a stdlib member lives in one row of
`build_registry` in [`src/compiler/stdlib.rs`](src/compiler/stdlib.rs): whether
the module exists, whether the member exists, what it evaluates to, how many
arguments it takes, what tag it returns, which runtime tables it needs, and
which targets it works on. Nothing else in the compiler has to learn about a new
function.

## The rule that decides what belongs here

**Never fabricate a value.** A compiled pyib binary is not a Python
installation, so `sys.path` and `sys.prefix` have no honest answer and are
absent — naming one is a compile error, which is information, where a plausible
wrong string is not. The same goes for anything whose implementation would have
to guess: `os.path.isdir` needs `struct stat`, whose layout pyib would have to
assume, so it does not exist while `os.path.exists` (which is `access(2)`,
a path and an int) does.

If you cannot match CPython, leave it out. An error naming the member is a
better outcome than a subtly different one.

## The three kinds of member

| Kind | Example | What you write |
| --- | --- | --- |
| String or bool constant | `os.sep`, `typing.TYPE_CHECKING` | one registry row, no code |
| Value built where it is read | `os.environ` | a row plus a `StdlibValueEmitter` |
| Function | `os.path.join` | a row plus a `StdlibCallEmitter` |

## Adding a constant

One line in the module's `vec![...]` in `build_registry`:

```rust
text("extsep", "."),
boolean("TYPE_CHECKING", false),
```

That is the whole change. Constants are interned before compilation (the string
table is frozen once unit compilation starts), the `import` machinery starts
accepting `from os import extsep`, and dead-branch pruning can fold a comparison
against it. A `cargo test` invariant checks that every registered constant is
interned.

## Adding a whole module

```rust
module("string", vec![
    text("digits", "0123456789"),
    ...
]),
```

`is_builtin_module`, the import checks, and attribute resolution all read the
registry, so registering the module is all that makes `import string` work. A
submodule (`os.path`) needs its parent registered too — that is a `cargo test`
invariant as well, because the submodule is only ever reached by an attribute
load on its parent.

## Adding a function

### 1. Write the emitter

Every emitter has one signature, `StdlibCallEmitter`:

```rust
pub(crate) fn emit_path_isabs<'ctx>(
    state: &mut CompilerState<'ctx>,
    unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction,
    args: &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String>
```

Arguments arrive already evaluated and already checked against the arity you
declare, so indexing `args[0]` up to that arity needs no re-checking. Return a
`RuntimeValue`: a `(f64 payload, i32 tag)` pair, where the tag says how to read
the payload (`TAG_STRING` and `TAG_PATH` carry a string id, `TAG_LIST` and
`TAG_TUPLE` a list id, `TAG_NUMBER` and `TAG_BOOL` the number itself).

Where the emitter goes:

| Module | File |
| --- | --- |
| `os.path` | `src/compiler/path_builtins.rs` |
| `os` (process state: `getcwd`, `getuid`) | `src/compiler/os_builtins.rs` |
| `os.environ`, `os.getenv`, `expanduser` | `src/compiler/env_builtins.rs` |
| `pathlib`, and open files | `src/compiler/pathlib_builtins.rs` |
| `csv` | `src/compiler/csv_builtins.rs` |
| `statistics` (exact rational arithmetic) | `src/compiler/stats_builtins.rs`, over `runtime/stats.c` |
| `re` (Thompson NFA) | `src/compiler/re_builtins.rs`, over `runtime/regex.c` |
| a new module | a new `src/compiler/<name>_builtins.rs`, declared in `src/compiler.rs` |

An emitter that is mostly a *byte scan* belongs in `runtime/` instead, with the
emitter reduced to the call: `runtime/csv.c` is the CSV parser and `strings.c`
is `split`/`join`, for the same reason. Writing a quote-state machine as builder
calls would be a great deal of code testable only by running a compiled program.

The submodules form one flat namespace (`use super::*` in each, everything
re-exported from `src/compiler.rs`), so an emitter may call any helper in any of
them.

### 2. Register it

```rust
function("isabs", Arity::Exactly(1), TAG_BOOL, emit_path_isabs).posix(),
function("splitext", Arity::Exactly(1), TAG_TUPLE, emit_path_splitext)
    .posix()
    .with_lists(),
untagged_function("getenv", Arity::Between(1, 2), call_os_getenv)
    .posix()
    .with_dicts(),
```

- `Arity::Exactly(n)` / `Between(low, high)` / `AtLeast(n)` — checked before your
  emitter runs, with a message naming the function.
- The tag argument is what *every* call returns. If it depends on the arguments
  — `os.getenv` gives back the default it was handed — use `untagged_function`,
  which declares "not known at compile time". That is always safe: it costs a
  specialisation, never a correct answer. Declaring a tag the function does not
  always return is *not* safe, because callers dispatch on it.
- `.posix()` — the honest state of every function implemented so far. The path
  code assumes `/`; `ntpath` differs enough (drive letters, both separators,
  `\\?\` prefixes) that one implementation would give quietly wrong paths on one
  platform, so a Windows build rejects these by name. `.windows()` exists for
  the mirror case (`os.altsep`).
- `.with_lists()` / `.with_dicts()` — declare these if your emitter builds a
  list or tuple, or reads `os.environ`. The tables they need are allocated only
  for programs that use them, and `scan_list_dict_usage` decides that by reading
  these same flags, so a missing flag means writing through a global that was
  never allocated. A `cargo test` invariant catches the specific case of
  returning `TAG_TUPLE` or `TAG_LIST` without `.with_lists()`.

If your emitter's shape does not match `StdlibCallEmitter` (some predate the
registry), add a one-line adapter in the "Emitter adapters" section of
`stdlib.rs` rather than rewriting the emitter.

### 3. Test it against CPython

Add a `tests/<name>.py` that prints results, and nothing else — `make test`
compiles it, runs both it and CPython, and diffs stdout, stderr, and exit code.
Two rules for what to print:

- **Nothing that differs between the two runs.** CPython runs with the test's
  own directory as the working directory and the compiled binary runs from the
  repository root, so print `os.path.abspath(".") == os.getcwd()`, never
  `os.getcwd()` itself. Nothing time-, pid-, or environment-dependent either.
- **Nothing whose formatting pyib does not match.** A float's digits are safe --
  they are CPython's shortest round-trip repr -- but pyib has no int/float
  distinction, so a CPython `4.0` prints as `4`. Keep results integral, or
  compare them (`print(x == 4.0)`) instead of printing them.

For a path function, also add its name to `SINGLE_ARG_FUNCTIONS` in
[`tests/fuzz_os_path.py`](tests/fuzz_os_path.py). That harness runs every
function over a corpus of awkward inputs (empty strings, `//`, `..` against the
root, trailing separators) and diffs each result against CPython. It is worth
more than hand-written cases: a wrong path function returns a plausible string
rather than crashing, and the corner cases are exactly where CPython's own
implementation stops being obvious. Read `posixpath.py` and port its logic
rather than reasoning from the docstring — `splitext` skipping the leading dots
of a filename is the kind of rule that is only in the source.

Run everything:

```bash
cargo test && make test
```

`cargo test` covers the registry invariants and the analysis passes; `make test`
is the differential suite plus the fuzz harnesses.

## Helpers you will want

Strings are ids into module-global tables, and are ASCII byte buffers with a
separate length (no NUL terminator).

| Need | Helper |
| --- | --- |
| id / length / bytes of a string value | `emit_string_index`, `emit_string_len`, `emit_string_ptr` |
| one byte, or a byte test at an index | `emit_byte_at`, `emit_is_byte_at` |
| last `/` or last `.` in a path | `emit_after_last_separator`, `emit_after_last_byte` |
| a slice of a string as a new value | `emit_substring` |
| concatenation | `emit_runtime_concat` |
| a loop | `emit_while_loop` (condition and body closures) |
| a constant string | `string_id(state, "…")`, then `runtime_string_value` |
| a fresh list or tuple | `allocate_list` + `emit_list_append_value` (`emit_pair` for a 2-tuple) |
| a buffer you built into a string | `emit_malloc` + `emit_register_string` |
| a tag constant | `tag_const(state, TAG_STRING)` |
| an unrecoverable failure | `emit_trap(state, "pyib: …")` — writes to stderr and exits |
| a compile-time refusal | `Err(error_at(instruction, "…"))` |

New libc calls are declared in `compile_units_inner` (`src/compiler/entry.rs`)
and stored on `CompilerState` (`src/compiler/types.rs`) — `getcwd_fn` is the
smallest example of the three-line pattern. Keep to calls whose whole interface
is a path, a buffer, and an int: anything needing a C struct means depending on
its layout.

## Returning something that is not a value

Most members return a number, a string or a container. Two shapes need more, and
both are in the tree now as worked examples.

**A live OS resource.** `Path.open("w")` hands back a file that later statements
write to, so a descriptor has to outlive the call. `TAG_WFILE`'s payload indexes
a table of `FILE *` handles in `runtime/files.c`. Reading needs none of this —
`Path.open()` slurps the file and the payload is the string id of its contents —
which is why the two are separate tags rather than one tag with a mode: the
payload means a different thing, and every reader of a file value has to know
which.

**A value that may be absent.** `re.search(p, s)` answers a match *or* `None`,
which is not one tag -- so it is an `untagged_function`, and the emitter builds
the pair itself: the runtime returns `-1` for a miss, and `match_or_none` in
`re_builtins.rs` turns that into two `select`s, one for the payload and one for
the tag. Nothing downstream has to know a miss was possible, because every
consumer already dispatches on the tag. `m.group(2)` on a group that did not
take part is the same shape one level down.

The receiver of `m.group()` is therefore never *settled*, which is the second
half: `dynamic_method_kind` routes a method name to the `re` emitters when the
program imports `re`, exactly as it does for tkinter's types, and for the same
reason -- `group` and `span` are ordinary words, and claiming them in a program
with no regular expressions in it would take a name away from something else.

**An object with methods.** `csv.writer(f)` then `w.writerow(...)` is two
statements, so the writer has to carry the file between them. `TAG_CSVWRITER`'s
payload indexes a table in `runtime/csv.c` holding the file and, for a
`DictWriter`, the field order — two things, where a payload is one number.

Adding a tag means touching, in order: `runtime/pyib_rt.h` (the `PYIB_TAG_*`
define), `src/compiler/types.rs` (the constant *and* the list in the
`tags_match_the_runtime_header` test), `src/ir/tags.rs` (the `Tag` variant),
`src/ir/builtins.rs` (its methods), `src/compiler/ir_codegen.rs`
(`known_tag_of`, `builtin_method_kind`, and a `BuiltinMethod` arm), and
`lattice_tag` in `stdlib.rs` if a registry function returns it. `cargo build`
names all but the last, which is silent — a member whose declared tag has no
`lattice_tag` row settles as `Top`, and the first symptom is a method call on it
being refused as "not a method of any class here".

## Constraints worth knowing before you pick a function

- **Keyword arguments are opt-in per member.** A registry function declares the
  keywords it accepts (`keywords` on its row) and takes them as `names`, the way
  `Path.mkdir` parses them by hand. `csv.reader(f, delimiter=";")` is the worked
  example. An *unknown* keyword is refused rather than dropped — the error names
  the keyword and the function — so a `fmtparams`-style API can be left out
  safely without silently doing the wrong thing.
- **Reading in text mode translates newlines.** A file opened without `b` turns
  `\r\n` and a bare `\r` into `\n` on the way in, as CPython does; `"rb"` keeps
  the bytes. Writing is unaffected: pyib writes the bytes given, which is what
  CPython does under `newline=""` and what a `csv` writer needs.
- **A trap is not an exception.** pyib has no `OSError`, so a failing syscall
  writes a line to stderr and exits rather than raising something catchable.
  A function whose contract is "raises on failure" cannot be faithfully
  implemented yet.
- **Strings are ASCII byte buffers.** Anything needing Unicode case rules,
  encodings, or code points does not fit yet.
- **No `/` (true division) and no int/float split**, so numeric functions
  (`math.*`) print differently from CPython for most non-integral results. That
  is a float-repr problem to fix first, not something to work around per
  function.
- **A function pyib cannot lower is deferred, not fatal**, when it sits inside a
  function body: the call traps only if reached. A module body gets the compile
  error, since it runs.

## Where the registry is read

Useful when a change does not take effect: these are all the questions answered
from the registry, and none of them has a second list of names to update.

| Question | Reader |
| --- | --- |
| does this module exist / can it be imported | `is_builtin_module`, `builtin_module_names` (`entry.rs`, `calls.rs`) |
| what is `module.member` | `emit_builtin_member` (`calls.rs`, both the attribute and the alias path) |
| what does `module.member(...)` emit | `emit_builtin_call` (`calls.rs`) |
| what tag does a call return | `builtin_return_tag` (`analysis.rs`) |
| does this program need the list/dict tables | `stdlib_member_needs` (`entry.rs`) |
| which strings must be interned up front | `builtin_constant_texts` (`entry.rs`) |
| what is the compile-time value, for dead-branch pruning | `builtin_string_constant`, `builtin_bool_constant` (`pruning.rs`) |
