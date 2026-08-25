# pyib

Python script, but in binary

`pyib` translates a subset of Python bytecode into LLVM IR and builds a native executable.

## What It Does

- Prompts for a Python script path when no CLI argument is provided.
- Uses Python's `dis` module to extract bytecode instructions. There is a
  second frontend that parses the source in Rust instead, covering a smaller
  subset and giving diagnostics that point at a line and column: set
  `PYIB_FRONTEND=source` to use it where it applies and fall back to bytecode
  where it does not, or `source-only` to fail instead of falling back. Both
  frontends produce the same IR, and everything downstream is shared. See
  DESIGN.md, *Frontend: source, not bytecode*.
- Lowers supported bytecode ops into LLVM IR via the Inkwell API.
- Automatically falls back to a runtime Python launcher executable when bytecode or lowering is unsupported.
- Invokes `clang -O2` to emit an executable.

## Supported Instruction Subset

- Stack/control: `RESUME`, `CACHE`, `EXTENDED_ARG`, `NOP`, `PUSH_NULL`, `POP_TOP`, `RETURN_VALUE`, `RETURN_CONST`
- Constants and names: `LOAD_CONST`, `LOAD_SMALL_INT`, `LOAD_NAME`, `LOAD_GLOBAL`, `LOAD_FAST`, `STORE_NAME`, `STORE_FAST`
- Arithmetic: `UNARY_NEGATIVE`, `BINARY_OP` for `+ - * // % & | ^ << >>`
- Calls: `PRECALL`, `CALL`, `CALL_FUNCTION`, `KW_NAMES`, `MAKE_FUNCTION` (with a
  defaults tuple)
- Imports: `IMPORT_NAME`, `IMPORT_FROM` (local modules and packages)
- Comprehensions: `LOAD_FAST_AND_CLEAR`, `LIST_APPEND` (list comprehensions;
  dict and set comprehensions and generator expressions are not supported)
- Generators: `RETURN_GENERATOR`, `YIELD_VALUE`, and `yield from` via
  `GET_YIELD_FROM_ITER`, `SEND`, `END_SEND` (driven by iteration only;
  `send()`, `throw()` and `close()` are not supported)
- Context managers: `BEFORE_WITH`, `WITH_EXCEPT_START` (a file from
  `Path.open()`; user-defined managers are not supported)
- Star arguments: `CALL_FUNCTION_EX`, `CALL_INTRINSIC_1` (`LIST_TO_TUPLE`)
- Unpacking: `UNPACK_SEQUENCE`, `UNPACK_EX` (`a, *rest, b = seq`)
- Identity: `IS_OP`, `POP_JUMP_IF_NONE`, `POP_JUMP_IF_NOT_NONE`
- Exceptions: `PUSH_EXC_INFO`, `CHECK_EXC_MATCH`, `POP_EXCEPT`, `RERAISE`, `RAISE_VARARGS`, `COPY`, `LOAD_ASSERTION_ERROR` (driven by the code object's exception table)
- Strings: `BUILD_STRING`, `FORMAT_VALUE` (f-strings), `str()`, `+` concatenation, single-substitution `%s`/`{}` formatting

Current native value support is focused on integer arithmetic and single-argument `print` with integer/string/None.

Strings are heap-backed (`src/compiler/heap_strings.rs`): every value is an id
into module-global tables, with compile-time constants preloaded and runtime
values (`str(n)`, concatenation, computed f-strings) allocated on the heap.
Comparison is content-based: ids are not canonical (the same text can be both
interned and rebuilt at runtime), so `==`/`!=` go through `pyib_string_eq`
(length check plus `memcmp`) and `<`/`<=`/`>`/`>=` through `pyib_string_cmp`
(lexicographic, ASCII-only). `in`, `.count()`, `.index()`, `.sort()`, `min()`,
`max()`, and dict key lookup all share that equality and ordering.
Numbers render as CPython's `repr` does: the shortest decimal that reads back
as the same double, found in `pyib_format_number` by bisecting on the digit
count and round-tripping each candidate through libc. `0.1 + 0.2` prints
`0.30000000000000004`, and the fixed/exponent threshold and the exponent's
shape match CPython too -- `tests/fuzz_float_repr.py` checks that over 20,000
values including random bit patterns. The one divergence left is the single
number type: a whole float prints as `42` rather than `42.0`, which a distinct
integer tag is what fixes. f-string format specs and multi-argument formatting
are not yet supported.

String methods (`src/compiler/string_methods.rs`): `startswith`, `endswith`,
`lower`, `upper`, `strip`/`lstrip`/`rstrip`, `split`, `join`, `replace`. All
operate on bytes, so they are ASCII-only; `split` needs an explicit separator
and `strip` takes no character argument.

Dicts (`src/compiler/dicts.rs`) keep keys and values in parallel append-only
arrays, so index order is insertion order: `for k in d` yields keys in that
order, and `.keys()`/`.values()`/`.items()` build a list in it. `.items()`
yields real tuples, so `for k, v in d.items()` and `list(d.keys())` reuse the
existing list machinery. Iteration dispatches on the tag at runtime, so a dict
and a list can be iterated in the same program and by the same loop. The view
methods return snapshots rather than CPython's live views. Lookup is a probe
of an open-addressed index of entry positions, kept beside the entry columns
rather than reordering them -- which is what keeps insertion order intact
while `d[k]` costs a hash and a probe instead of a scan.

Equality (`src/compiler/equality.rs`) is structural for containers: `[1, 2] ==
[1, 2]` is true for two distinct lists, dicts compare key by key regardless of
insertion order, and a list never equals a tuple. Elements nest arbitrarily and
their tags are only known at runtime, so the walk is a self-calling function,
`pyib_deep_equal`, in the same shape as the runtime printer; comparisons whose
tags are known at compile time are still emitted inline. `is` is unaffected --
it compares tag and payload, which for a container is its table id, so identity
stays identity.

Classes (`src/compiler/objects.rs`): `__init__`, instance attributes, methods
with `self`, single and multiple inheritance, `@property`, `super()`,
`@staticmethod`/`@classmethod`, and runtime dispatch on the receiver's class.
Instances are `TAG_OBJECT` and store their attributes in a dict. Class-level
variables, property setters, and decorators applied to a class or to a method
are rejected with a named error.

Functions are values: a nested `def`, a closure over a local (a *cell*, which
`nonlocal` writes through), a function passed as an argument or stored in a list
or a global, and decorators — `@` included, parameterised or not. A call through
a value dispatches on the tag it carries, so the callee may be a class, a plain
function or a closure and need not be known until it runs. Generator expressions
are the shape this does not reach yet, and a wrapper taking `*args` is another;
both refuse by name.

Imports of modules that sit next to the compiled script work: the whole import
graph is compiled into one binary, each module body running as an initialiser in
dependency order. `from m import f`, `import m` with `m.f`, `as` aliases, and
transitive imports are all resolved at compile time, so symbols are keyed
`module:name` and two modules may reuse the same names. Installed modules are not
compiled, and importing one says so by name.

Standard-library members provided natively are declared in one registry
(`src/compiler/stdlib.rs`), a row per member saying what it evaluates to, how
many arguments it takes, what tag it returns, which runtime tables it needs, and
which targets it works on. Every part of the compiler that asks a question about
a stdlib name — the `IMPORT_NAME` check, attribute and alias resolution, the
call dispatcher, return-tag inference, dead-branch pruning, and the scan that
decides whether to allocate the list and dict tables — reads that registry, so
adding a function is a row plus an emitter. [`STDLIB.md`](STDLIB.md) is the
procedure.

Currently provided: the `os` constants `sep`, `altsep`, `pathsep`, `linesep`,
`curdir`, `pardir`, `extsep`, `devnull`, and `name`; `sys.platform`; the whole
`string` module of character-class constants; the `os.path` functions `join`,
`basename`, `dirname`, `normpath`, `expanduser`, `isabs`, `split`, `splitext`,
`exists`, and `abspath`; `os.environ` with `os.getenv`; and `os.getcwd` and
`os.getuid`. POSIX semantics: a Windows target rejects the path functions by
name rather than approximating them. All are reachable as `os.sep` /
`os.path.join` or via `from os import sep` / `from os.path import join`.

`os.path.split` and `os.path.splitext` return real tuples, so
`root, ext = os.path.splitext(name)` unpacks; `isabs` and `exists` return
booleans (`exists` is `access(2)`, the same call behind `Path.exists`, chosen
over `isdir`/`isfile` for the same reason — no dependence on `struct stat`'s
layout); and `abspath` is `normpath(join(getcwd(), p))`, so it needs no
`isabs` test of its own. All are checked against CPython over the generated
corpus in `tests/fuzz_os_path.py`.

`pathlib.Path` is a tagged value rather than a class: construction (with
Path's own normalisation, which keeps `..`), `str()`, printing, `/`, `.name`,
`.parent`, and equality by text all work. `Path.mkdir(parents=..., exist_ok=...)`
and `Path.exists()` are the filesystem operations provided, built on `mkdir(2)`
and `access(2)` — calls whose whole interface is a path and an int. `is_dir` and
`is_file` are not: they would mean depending on the layout of `struct stat`. A
`mkdir` failure that `exist_ok` does not forgive writes a line to stderr and
exits, since there is no `OSError` to raise.

`Path.open()` reads the whole file at open time, so the value it returns *is*
the contents: `.read()` is a retag and `.close()` has nothing to release. A file
opened for reading is therefore a snapshot, not a stream — no incremental reads.
`Path.open("w")` (or the builtin `open(p, "w")`) hands back a live write handle,
and the two spellings reach the same emitters. `with` blocks work over a file
(`with p.open() as f:`); user
defined context managers do not, since pyib does not model `__enter__`/`__exit__`.
Sizing uses `ftell`, so a procfs file, which reports size 0, reads as empty. Attribute loads dispatch on the
tag at runtime when it is not known at compile time, so `.name`/`.parent` work
on a Path returned from a function or read out of a container, in the same
program as an instance attribute of the same name.

`os.environ` is a real dict, built from the process environment at startup, so
`[]`, `in`, `.get()`, `len()`, and assignment all work on it. `os.getenv` and
`expanduser` read that same mapping, so assigning to `os.environ` is visible to
both — as it is in CPython, where the assignment calls `setenv`. Anything else in those modules is a named error rather
than a fabricated value — `sys.prefix` and `sys.path` in particular describe a
Python installation the compiled binary does not have. The values are those of
the machine pyib was built for, which is also the machine it targets.

The `readline` module configures the line editor behind the builtin `input()`:
history (`add_history`, the item/length queries, the history-file readers and
writers, `set_history_length`, `set_auto_history`), completion
(`set_completer`/`get_completer`, the delimiters, `parse_and_bind`), and the
startup/pre-input hooks. `input(prompt)` reads an edited line when stdin is a
terminal and raises `EOFError` at end of file, as CPython's does. The module is
present when the build machine has GNU readline or libedit; without either,
`input()` still works (an unedited read) while the module provides nothing.

Module-level variables live in LLVM globals, so functions and methods see them;
`global x` rebinds one. A function-local of the same name still shadows rather
than writes, following CPython's own `LOAD_FAST`/`LOAD_GLOBAL` split.

User functions accept keyword arguments and constant defaults. Closures,
keyword-only defaults, non-constant defaults, and most keyword arguments to
builtins are rejected with a named error -- a few builtins (`csv.reader`,
`csv.writer`, `Path.open`) accept the keywords they declare.

`None` is its own tag (`TAG_NONE`), so it prints as `None`, is falsy, converts
to `"None"` via `str()`, and is unequal to `0` and `False`.

User functions return a `{payload, tag}` struct rather than a bare double, so a
function may return a different type on each path (`return "yes"` on one branch,
`return None` on another) and the caller sees the right one. Static return-tag
inference is kept only as a hint: when every return agrees, the call site still
gets a compile-time tag and the specializer can still unbox the result.

`set` is supported: literals, `set()`/`set(xs)`, set comprehensions, `in`,
`len`, iteration, `add`/`discard`/`remove`/`clear`/`update`/`copy`, the
`union`/`intersection`/`difference`/`symmetric_difference` methods and their
`|`/`&`/`-`/`^` spellings, `issubset`/`issuperset`, and equality. The table in
`runtime/sets.c` reproduces CPython's, so a set prints in CPython's order rather
than in insertion order -- exactly, for every set built at runtime. A set
*literal* whose members collide is the exception: CPython folds one to a
marshalled frozenset constant and copies its table wholesale, and that layout
cannot be recovered from the members. See DESIGN.md, *Sets*.

`try`/`except` is lowered from CPython 3.12's exception table. Bare, typed, and
tuple `except` clauses, `except ... as e`, `else`, `finally`, `raise`, bare
re-raise, `assert`, and propagation across user-function calls are supported.
An exception class is an integer type code; an *instance* is an id into the
`pyib_exc_*` tables, holding the class, the rendered message, the args tuple, and
`__cause__`. So `raise ValueError("boom")` keeps its text -- `print(e)`, `str(e)`,
f-strings, `repr()` inside a container, and `e.args` all match CPython -- and
`raise X from Y` records the cause. Classes inheriting from `Exception` get a code
of their own and are matched by walking a constant parent table, so a user
subclass is caught by a handler for any of its bases (one that defines members is
rejected instead: an instance carries only class, message, and args). Index out of
range, a missing dict key, `pop` from an empty list, `remove` of an absent value,
and division by zero raise with CPython's wording -- but only in a program that
uses exception constructs somewhere, since one without handlers emits no
propagation checks at all. An uncaught exception writes `ClassName: message` to
stderr and exits 1, in place of a traceback. See `src/compiler/exceptions.rs`.

## Compiling a real library

`platformdirs` 4.2.0, unmodified and vendored beside the script, compiles to a
native binary whose output matches CPython's byte for byte:

```python
import platformdirs

print(platformdirs.user_config_dir("myapp"))
print(platformdirs.PlatformDirs("app", version="2.0", ensure_exists=True).user_cache_dir)
```

The whole directory API matches: the `user_*` and `site_*` directories, the
media directories, `PlatformDirs` objects, `appauthor`/`version`, `XDG_*`
overrides, and `ensure_exists` genuinely creating the tree.

Getting there needed packages and relative imports, dead-branch pruning on
`sys.platform`, stub modules for `__future__`/`typing`/`abc`, classes as values,
`*args`, star-unpacked calls, `Path.mkdir`, `with` blocks, `Path.open()`,
`strip(chars)`, list comprehensions, and generators -- the `iter_*` methods are
generators, and `unix.py` delegates from them with `yield from`. One gap
remains: the media directories fall back to a `configparser` on a machine that
has `~/.config/user-dirs.dirs`, where they trap rather than answer.

What makes a library of this size compile at all is that a function pyib cannot
lower no longer fails the build: its body becomes a stub that writes one line to
stderr and exits if it is ever called, and the compiler lists what it stubbed.
The same applies one level up, to a module whose body will not lower — it is
dropped and every import of it traps. Real libraries always carry code for
platforms and features a given caller never reaches. `PYIB_STRICT=1` restores
the old behaviour, where any of that fails the compile.

Unsupported scripts (for example ones with imports like `import os`) are
rejected with an error naming the construct; there is no launcher fallback, so
`tests/run_compare.py` only ever compares genuinely native output.

## Build

```bash
cargo build --release
```

`PYIB_SANITIZE=1` builds the C runtime with AddressSanitizer and
UndefinedBehaviorSanitizer, and every program that build compiles links the
instrumented copy — so an out-of-bounds table index or a use-after-free inside
`runtime/` aborts the program that provoked it, with a stack:

```bash
PYIB_SANITIZE=1 ASAN_OPTIONS=detect_leaks=0 python3.12 tests/run_compare.py
```

The harness builds the compiler itself, so that one command is the whole
procedure. What it covers is the runtime's own memory accesses; code pyib
emits is not instrumented, since it is generated LLVM IR rather than compiled
C. A sanitized build links the runtime as an archive rather than as bitcode
(instrumented bitcode linked into the generated module loses ASan's module
constructor — `build.rs` has the account), so it is slower by design and is not
what any benchmark should be timed under. Leak detection is off in CI for a
reason recorded in `.github/workflows/ci.yml`.

## Run

Prompt mode:

```bash
cargo run --release
```

Argument mode:

```bash
cargo run --release -- path/to/script.py path/to/output_executable
```

If output path is omitted, the executable is placed next to the script (with `.exe` on Windows).

## Requirements

- Rust toolchain (`cargo`)
- Python 3 (`python`, `py`, or `python3` in PATH)
- LLVM/Clang (`clang` in PATH)

## Example Script

```python
a = 40
b = 2
print(a + b)
```

This compiles to an executable that prints `42`.
