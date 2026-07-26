# TODO

Roadmap for further development, roughly in priority order.

Done from the previous list: dictionaries (literals, lookup, assignment,
printing, `len`), tagged function returns, list slicing, and tuples
(literals, unpacking, `a, b = b, a` swap, `tuple()`/`list()` conversion,
iteration, printing).

## Correctness first (small, high-value)

- [x] **Dynamic list/dict allocation.** The id tables now live on the heap and
  double via `realloc` whenever `next_list_id`/`next_dict_id` reaches the table
  capacity (starting at 256), so unbounded allocation no longer corrupts
  memory. Covered by `tests/table_growth.py`. Ids are still never reused, so a
  long-running loop leaks per-object buffers; a free-list needs liveness
  tracking that the runtime doesn't have yet.
- [x] **Negative indexing.** Subscript indices now flow through
  `emit_normalize_list_index`, which converts with a *signed* float->int cast
  and adds the list length when the index is negative (`a[-1]` == `a[len - 1]`),
  matching CPython. Applied to every list/tuple `BINARY_SUBSCR` and
  `STORE_SUBSCR` path (known-tag and the runtime dict/list dispatch branches).
  Slices already handled negative bounds. Covered by `tests/negative_index.py`.
  Out-of-range negatives still read/write garbage rather than raising
  `IndexError` (see the runtime error messages item below).
- [ ] **Deep container equality.** `==` on two lists/tuples/dicts compares their
  table *ids*, so it means identity: `[1, 2] == [1, 2]` is false where CPython
  says true. Needs a recursive runtime helper like `pyib_print_value` (elements
  nest arbitrarily and their tags are only known at runtime, so the recursion
  has to happen at runtime, not during emission), reusing `emit_runtime_equal`
  for the element compare. `is` is already correct -- identity is exactly what
  it should test. Noted while adding `tests/identity_ops.py`.
- [x] **Module-level variables in globals.** Every unit allocated its own
  alloca for each name it mentioned, so a module-level variable read inside a
  function was a *different* zeroed slot: `LIMIT = 5` followed by `def f():
  return LIMIT + 1` returned 1. Only string constants escaped, because
  `known_string_locals` folded them at compile time — which is why the bug
  survived so long. `collect_module_globals` now finds names bound at module
  level and gives each an LLVM global `(value, tag)` pair, and
  `collect_unit_global_names` decides per unit which names bind to those globals
  rather than to allocas. CPython has already made that decision for us: inside
  a function a global read is `LOAD_GLOBAL` and a local is `LOAD_FAST`, so a
  function-local shadowing a global still works. Globals are always tagged,
  never unboxed, since no single unit's view of a shared variable can justify
  it. `STORE_GLOBAL` (`global x`) is lowered too. Covered by
  `tests/module_globals.py`. Functions and classes are excluded: they resolve by
  name at their load site, so their `STORE_NAME` only writes a placeholder.
- [ ] **Runtime error messages.** Type guards and unsupported paths call
  `exit(1)` with no output. Print a one-line diagnostic ("TypeError at offset
  N") before exiting, and add checks for index out of range, pop from empty
  list, divide by zero, and `min`/`max` of an empty sequence.
- [x] **Multi-arg `print`.** `print(a, b)` now separates values with a single
  space and ends with one newline (CPython's default `sep=' '`/`end='\n'`).
  Container elements previously printed via `%.15g` on the raw value, so a
  nested list showed its id (`[[1, 2]]` printed `[0]`) and strings/bools inside
  lists printed as ids/numbers. Rendering now goes through a recursive runtime
  helper `pyib_print_value(value, tag, repr)` (`src/compiler/printing.rs`):
  containers nest arbitrarily deep and the element tag is only known at
  runtime, so recursion has to happen at *runtime* rather than during emission
  (emitting nested dispatch inline would not terminate). The `repr` flag
  selects CPython's container semantics, so strings are quoted inside
  containers (`['hi']`) but bare at top level (`hi`). Also fixed a related gap
  in `collect_unit_string_constants`: string elements of constant-folded
  tuple/list literals were never interned, so `["a", 1]` failed to compile.
  Covered by `tests/print_formatting.py`. Remaining gaps: `None` prints as `0`
  because there is no `TAG_NONE` (a real fix needs a distinct tag, not just a
  print change); string repr does not escape embedded quotes/backslashes, so
  `["it's"]` renders `['it's']` instead of CPython's `["it's"]`; and `sep=`/
  `end=` keyword arguments and nested constant tuples like `(1, ("x", False))`
  are still rejected, falling back to the Python launcher (so output stays
  correct, just not native).
- [x] **Audit `known_tag_locals` across control flow.** The compile-time tag map
  persisted linearly across basic blocks, so whichever branch happened to be
  emitted last decided the tag for everything after the merge. `if flag: s =
  "ab"` / `else: s = 5` left TAG_NUMBER behind, so `s + s` added the string
  *ids* and printed `0` where CPython printed `abab`; the same shape around
  `len` picked the list path over a string and segfaulted reading the wrong
  table. It is now cleared at jump/branch/loop/handler entries alongside its
  sibling `known_string_locals`, which `collect_jump_targets` already covered --
  those offsets are exactly the blocks with more than one predecessor. Unboxed
  locals are unaffected: `LocalRepr::Number` reports TAG_NUMBER from the
  representation, not from the map. Covered by `tests/branch_tag_merge.py`,
  which pins the branch merge, the fall-through merge, a loop back edge
  alternating string and list, and the merge after an `except`.

  Clearing outright turned out to be too blunt to ship on its own: it also
  dropped the tags of names that never change type, and for those the tag is
  not an optimisation. Attribute and method dispatch is resolved at compile
  time, so `d = {...}` followed by any loop made `d.get(...)` a compile error
  ("attribute 'get' is not supported by native lowering") -- a capability
  regression no existing test covered, since none called a dict method after a
  loop. The reset now restores `stable_tag_locals` instead of nothing: the
  specializer reports the names holding one provable tag in *every* state, and
  those cannot be wrong at a merge because no path reaches it holding anything
  else. That is the same all-states-agree argument `number_locals` already
  makes for unboxing, so it needs nothing new from the CFG -- in particular a
  handler block still contributes its own out-state, so a name the handler
  retypes disagrees and is refused, even though the analysis does not model the
  *edge* into the handler.

  This also required `TypeState::entry` to seed non-parameters with `Bottom`
  rather than `Number`. The `Number` seed claimed a type the code had not
  justified, which made every non-numeric name look like it changed type once
  (Number before its first store, its real type after) and so left nothing
  stable. `Bottom` is what "no value yet" means and `meet` already treats it as
  the identity, so a name assigned on only one branch still merges to that
  branch's type; `number_locals` is unaffected because it already accepted
  `Bottom` alongside `Number`.

## Language features (by likely impact)

- [x] **Runtime strings.** Strings are now heap-backed. A pair of module-global
  tables (`pyib_string_ptrs` / `pyib_string_lengths`) holds every string by id;
  compile-time constants are preloaded at startup and runtime values are
  `malloc`'d and appended, with the tables growing via `realloc` like the
  list/dict id tables (`src/compiler/heap_strings.rs`). Working: `str(n)` of
  numbers/bools/strings, runtime `+` concatenation, f-strings with computed
  values (`FORMAT_VALUE`/`BUILD_STRING`), single-substitution `%s` and `{}`
  formatting with runtime arguments, and `len()` of a runtime string. Constant
  expressions are still folded at compile time. Fixing this also required
  dropping stale `known_string_locals` constant tracking at loop/branch entries
  (see `collect_jump_targets`) so a string rebuilt in a loop is reloaded rather
  than pinned to its first value. Covered by `tests/strings_runtime.py` and
  `tests/strings_format.py`. Limitations: strings are immutable and never freed
  (leaked at exit); numbers render with `%.15g` (matching `print`, not always
  CPython's `repr`); f-string format specs (`{x:.2f}`) and `!r`/`!s` conversions
  are ignored; multi-argument/tuple `%`/`.format` is still unsupported; and
  length is counted in bytes (ASCII-correct only).
- [x] **Content-based string comparison.** String ids are not canonical -- the
  same text can be interned as a constant *and* rebuilt on the heap -- so
  comparing payloads compared ids, and `("hel" + "lo") == "hello"` was false.
  `==`/`!=` now route through `emit_runtime_equal` (`src/compiler/ops.rs`),
  which calls the `pyib_string_eq` runtime helper (id fast path, then length
  check, then `memcmp`). Ordering was wrong in the same way and worse, because
  ids follow interning order: `"zebra" < "apple"` was true. `<`/`<=`/`>`/`>=`
  now call `pyib_string_cmp` (`memcmp` over the shared prefix, shorter string
  first on a tie). Both dispatch on the tag at runtime when it isn't known at
  compile time, so `.sort()`, `min()`, `max()`, `in`, `.count()`, `.index()`,
  and dict key lookup agree. `min`/`max` also had to start carrying the winning
  element's *tag* -- they pushed `TAG_NUMBER`, so `min(names)` printed a table
  id. Covered by `tests/string_equality.py`. Limitations: comparison is on raw
  bytes, so it is ASCII-only; `'a' in 'abc'` (substring membership) is still
  unimplemented; and comparing a string against a number does not raise
  `TypeError`, it just reports unequal / falls back to a payload compare.
- [x] **`None` as a distinct value (`TAG_NONE`).** `None` used to be the number
  `0.0` with `TAG_NUMBER`, so it printed as `0` and `None == 0` was true. It now
  has its own tag: it prints as `None` (top level and nested in containers),
  `str(None)` and f-string interpolation give `"None"`, it is falsy, and it is
  equal only to itself. `abstract_const_type` had to stop classifying it as a
  number, or the specializer would unbox it and drop the tag. Interning `"None"`
  also exposed a latent constant-folding bug: `collect_string_constants` scans
  the constant pool, but a fold can produce text that appears nowhere in it
  (`f"value={x}"` with `x is None`), and the string table is emitted before any
  unit is compiled, so late interning is impossible. Folds now check that the
  combination was already interned and otherwise build on the heap (see
  `interned_fold_id`). Covered by `tests/none_values.py`. Limitation: a function
  returning `None` on one path and another type on another still miscompiles --
  see the return-tag item below.
- [x] **Return the tag from user functions.** Functions returned a bare `f64`
  and the caller took the tag from *static* inference, which collapsed mixed
  returns to `TAG_NUMBER` -- so a `str | None` function, the most common shape
  in real library code, silently returned the raw payload. Functions now return
  a `{double, i32}` struct (`tagged_type`, built in `src/compiler/entry.rs`);
  `emit_unit_return` packs the pair and the call site extracts both. Falling off
  the end returns `None` rather than `0.0`, and the exception-propagation return
  packs a placeholder to match the signature. `infer_unit_return_tag` now
  returns `Option<u64>` -- `Some(tag)` when every return agrees, `None` when
  they disagree -- and survives only as a `known_tag` hint so unambiguous
  functions keep compile-time dispatch and the specializer keeps unboxing them.
  Covered by `tests/function_returns.py`. Fixing this exposed a separate latent
  bug: `collect_unit_string_constants` interned strings from `LOAD_CONST` but
  not `RETURN_CONST`, so `def f(): return "yes"` never interned "yes", and the
  `unwrap_or_else` in the `RETURN_CONST` arm turned the failed lookup into a
  silent `return 0`. Both are fixed -- the arm now propagates the error.
- [x] **`range(start, stop[, step])`.** `range` accepts exactly one argument
  today.
- [ ] **Comprehensions.** List comps need `LIST_APPEND` (dict comps `MAP_ADD`);
  mostly reuses existing machinery.
- [x] **`in` operator** (`CONTAINS_OP`) for lists, tuples, and dicts. `x in c`
  and `x not in c` lower to `emit_contains_op` (`src/compiler/ops.rs`). Lists and
  tuples reuse the linear `emit_list_count_value` scan (membership is `count != 0`)
  and dicts reuse `emit_dict_find_index` over the keys, so equality follows the
  same tag+value rules as `==`/`count`/`index` (content-based string `==` is still
  unsupported, so string-element membership matches only when ids coincide). The
  container tag is resolved at compile time when known, with a runtime tag
  dispatch (dict vs. list/tuple) mirroring `emit_binary_subscr` when it isn't.
  Covered by `tests/in_operator.py`. Limitation: substring membership
  (`'a' in 'abc'`) is not implemented.
- [x] **Dict improvements: iteration and the view methods.** `for k in d` yields
  keys in insertion order, and `.keys()`/`.values()`/`.items()` build a fresh
  list (`emit_dict_keys_or_values` / `emit_dict_items` in
  `src/compiler/dicts.rs`). The parallel key/value arrays are already append-only
  with no deletion to reorder them, so index order *is* insertion order and a
  counted loop over `0..len` is the whole implementation. `.items()` yields real
  tuples, so `for k, v in d.items()` needs nothing new -- `UNPACK_SEQUENCE` and
  list iteration already handle them, as do `list()`, `len()`, and `sum()`.
  Iteration dispatches on the tag at runtime (`emit_get_iter` picks the end
  bound, `emit_push_iter_item` the element), which is what lets a dict and a
  list be iterated in the same program, and by the same loop. Covered by
  `tests/dict_iter.py` and `tests/dict_methods.py`.

  Views are snapshots here, not the live views CPython has: mutating the dict
  afterwards does not show up in a list already handed out. Nothing in the
  supported subset can observe the difference except by mutating *during*
  iteration, which CPython rejects outright (`RuntimeError`) and pyib does not
  detect. Still open: replacing the linear-scan lookup with hashing once dicts
  grow, and `.setdefault()`/`.pop()`/`.update()`.
- [ ] **More list methods.** `insert`, `remove`, `clear`, `extend`,
  `pop(index)`.
- [x] **`is` / `is not`.** `IS_OP`, `POP_JUMP_IF_NONE`, and
  `POP_JUMP_IF_NOT_NONE` are lowered (`src/compiler/ops.rs`). Identity is tag
  equality plus payload equality -- deliberately *not* `==`, so a runtime-built
  string is not identical to the equal constant, matching CPython's
  literals-only interning. The None jumps branch on the tag, since `None` and
  `0` share a payload. Covered by `tests/identity_ops.py`. Divergence: `1 is
  1.0` is true here (both are TAG_NUMBER 1.0) where CPython says false.
- [x] **Keyword and default arguments.** `KW_NAMES` records the names of a
  call's trailing arguments; `bind_call_arguments` (`src/compiler/calls.rs`)
  resolves positional args, then keyword args by name, then defaults, into one
  value per parameter. Defaults come from the `MAKE_FUNCTION` defaults tuple,
  read by `collect_function_defaults` (`src/compiler/analysis.rs`), which walks
  back from each `MAKE_FUNCTION` to the constant two slots earlier. Every
  failure -- too many arguments, unknown or duplicated keyword, a parameter with
  no value -- is a compile error rather than a wrong call. Covered by
  `tests/call_arguments.py`. Not supported: keyword-only defaults (`MAKE_FUNCTION`
  flag 0x02), closures (0x08), non-constant defaults, and keyword arguments to
  builtins (`print(x, sep='')`), all rejected with a named error. Annotations
  (0x04) are popped and erased. This also exposed that `+` only took the string
  path when a tag was known at compile time, so `a + b` on two parameters added
  string *ids*; `emit_dynamic_add` now dispatches on the tag at runtime.
- [x] **String methods.** `startswith`, `endswith`, `lower`, `upper`, `strip`,
  `lstrip`, `rstrip`, `split`, `join`, and `replace` are lowered over the heap
  string table (`src/compiler/string_methods.rs`), emitted inline since the
  tables are module globals. `join` and `replace` size the output buffer in a
  counting pass before allocating, so each result is one `malloc`. Dispatch is
  by method name at `LOAD_ATTR`: `count` and `index` are shared with `list` and
  stay on the list path. Covered by `tests/string_methods.py`. Limitations: byte
  comparisons throughout, so ASCII-only; `strip` takes no character argument;
  `split` requires an explicit separator (no whitespace-splitting `split()`) and
  yields `[s]` for an empty separator where CPython raises `ValueError`;
  `replace` treats an empty `old` as a no-op; `join` reads non-string elements as
  string ids instead of raising `TypeError`.
- [x] **`and`/`or`/`not`, chained comparisons, `COPY` opcode.** `and`/`or` and
  chained comparisons (`a < b < c`) already lower through the existing
  `COPY`/`SWAP`/`POP_JUMP_IF_*`/`COMPARE_OP` opcodes and short-circuit
  correctly (side effects included). The only missing piece was `UNARY_NOT`,
  now lowered in `emit_instruction` as a truthiness inversion (`value == 0.0`
  → bool), consistent with the `value != 0` test in `emit_conditional_jump`.
  `COPY` — previously only exercised by exceptions — was unmodeled in both
  abstract-stack passes (`infer_unit_return_tag` and the specializer); it is
  now modeled so a value copied across a branch (as `and`/`or`/chains do)
  keeps the merge-point stack depths in sync and doesn't skew unboxing.
  Covered by `tests/boolean_logic.py`. Limitation: `not`/`if`/`while`
  truthiness is id-based, so a non-empty container or string can still be
  treated as truthy-by-id rather than by emptiness (e.g. `not []` is unreliable
  when the list's id is nonzero) — shared with the existing branch lowering.
- [ ] **Slice assignment** (`STORE_SLICE`), and tuple slices keeping
  `TAG_TUPLE` instead of decaying to lists.
- [ ] **Keyword and default arguments** for user functions and builtins.
- [x] **Exceptions (`try`/`except`).** The 3.12 zero-cost model is now lowered:
  `python_bridge` extracts each code object's exception table, and the compiler
  drives control flow from it (`PUSH_EXC_INFO`, `CHECK_EXC_MATCH`, `POP_EXCEPT`,
  `RERAISE`, `RAISE_VARARGS`, `COPY`). Exceptions are modelled as integer type
  codes (see `src/compiler/exceptions.rs`); two globals `pyib_exc_type` /
  `pyib_exc_current` carry the in-flight and being-handled exception. Supported:
  bare/typed/tuple `except`, `except ... as e`, base-class matching
  (`ArithmeticError`/`LookupError`/`Exception`), `else`, `finally`, `raise`,
  bare re-raise, `assert`, and propagation across user-function calls. Covered by
  `tests/exceptions_basic.py`, `tests/exceptions_raise.py`, and
  `tests/exceptions_control.py`. Limitations: exceptions carry no value/message
  or traceback (only a type code); `ZeroDivisionError` is the only builtin
  operation wired to raise, and only when the program uses exception constructs
  (a bare `1 // 0` with no surrounding `try` anywhere still yields `inf`); an
  uncaught exception writes a one-line `<TypeName>` to stderr and exits 1 rather
  than a CPython traceback.
- [x] **Classes (first cut).** Instances are `TAG_OBJECT`, a payload id indexing
  `pyib_object_class` (class id) and `pyib_object_attrs` (a dict id holding the
  attributes). Attributes reuse the dict machinery wholesale -- keys are
  `TAG_STRING` and dict lookup already compares strings by content -- so any
  class forces `uses_dict` on. Classes themselves are compile-time only:
  `collect_classes` (`src/compiler/analysis.rs`) scans for `LOAD_BUILD_CLASS` and
  reads the method table off the class body, which is then never emitted; a
  class name resolves to `CallTarget::Class` the way `print` resolves to
  `CallTarget::Print`. Working: `__init__`, instance attributes (`self.x = ...`,
  `obj.x`, `obj.x = ...`), methods with `self`, methods calling other methods,
  keyword/default arguments on both, instances in containers, and methods with
  mixed return types. Two classes may define the same method name: the call
  dispatches on the receiver's class id at runtime. Covered by
  `tests/classes.py`. See `src/compiler/objects.rs`.

  Not supported, each a named compile error rather than a wrong answer:
  inheritance and `super()`, `@property` and any other decorated definition,
  class-level variables, `@staticmethod`/`@classmethod`, and classes as values
  (a class cannot be stored in a variable, passed to a function, or returned).
  A missing attribute exits non-zero instead of raising `AttributeError`, and
  printing an instance does not go through `__str__`/`__repr__`.

  Required keying code units by `co_qualname` rather than `co_name`, or two
  classes' `__init__` methods would collide in the function map;
  `python_bridge.rs` now emits both.
- [x] **Inheritance and `@property`.** Base classes are read off the
  `LOAD_BUILD_CLASS` call, where they are the operands after the name constant.
  `CompilerState::mro` walks them depth-first left-to-right, and
  `resolve_member` searches that order, so a subclass inherits `__init__`,
  methods, and properties. Dispatch enumerates one implementation per class via
  `member_implementations`, so an inherited method still resolves and an
  override still wins. `@property` is recognised by `decorator_before`, which
  matches the `LOAD_NAME property` / `MAKE_FUNCTION` / `CALL` / `STORE_NAME`
  shape; reading one lowers to a no-argument call on the receiver rather than an
  attribute-dict probe. Covered by `tests/inheritance.py`.

  This exposed a silent miscompile in the previous commit's attribute handling:
  `LOAD_ATTR` matched builtin method names *before* considering instance
  attributes, so `self.count`, `self.index`, and `self.split` were dispatched to
  the list/string method paths and evaluated to 0. Attribute loads now key off
  3.12's method bit (set for `xs.count(3)`, clear for `self.count`), which
  separates the two exactly. A name that is both a class method and a builtin
  method is refused rather than guessed at. Assigning to a `@property` is also
  refused; it used to write the attribute dict and shadow the getter.

  Not supported, each a named error: `super()` (needs `COPY_FREE_VARS` and cell
  variables), `@staticmethod`/`@classmethod`, parameterised decorators
  (`@lru_cache(maxsize=1)`), class-level variables, and property setters.
  Inheriting from a class pyib does not know (`ABC`) contributes no members
  rather than failing, which is why an ABC subclass works once its methods are
  all concrete.
- [x] **Local module imports.** The bridge walks the import graph from the
  compiled script, extracts every local `.py` it finds, and emits their units
  imports-first. Every symbol is keyed `module:name`, so two modules may define
  the same function, class, or constant. Each module body becomes its own
  `py_module_*` initialiser, and `main` runs them in that order before the
  script's own body — so an imported name is initialised before any importer can
  read it, and a module imported twice is still initialised once.
  `collect_import_aliases` reads the bindings: `from m import f` maps
  `importer:f` to `m:f`, and `import m` records a module reference that the
  following `LOAD_ATTR` resolves. Both are compile-time only; there is no module
  object at runtime. Working: `from m import f/Class/CONST`, `import m` with
  `m.f`, `as` aliases, transitive imports, import-time side effects, and
  imported names used inside functions, methods, and classes. Covered by
  `tests/imports/`, which `tests/run_compare.py` now picks up via `*/main.py`
  (a multi-module test is a directory whose siblings must not be compiled
  standalone).

  Two things had to be rejected rather than guessed. Importing a module that is
  not compiled alongside the script (`import os`) names the module in the error.
  And a name that is both imported and rebound in the same module is refused:
  Python decides which binding is live by statement order, pyib resolves names
  without any notion of order, so either choice is silently wrong somewhere.
  `from m import *` is unsupported (`CALL_INTRINSIC_1`), as are relative and
  dotted imports.
- [x] **Stdlib stage 1: builtin module registry, `os` and `sys` constants.**
  `src/compiler/builtins.rs` holds a table of `(module, member, value)` string
  constants, consulted by the three places a name can reach a module: the
  `IMPORT_NAME` check, the `ModuleRef` attribute load (`os.sep`), and alias
  resolution (`from os import sep`). Values are interned alongside
  `"True"`/`"False"`/`"None"`, so a builtin constant is an ordinary string with
  no runtime initialisation. Provided: `os.sep`, `os.altsep` (Windows),
  `os.pathsep`, `os.linesep`, `os.curdir`, `os.pardir`, `os.extsep`,
  `os.devnull`, `os.name`, and `sys.platform`. Covered by
  `tests/stdlib_constants.py`.

  Deliberately absent: `sys.prefix` and `sys.path` describe a Python
  installation, which a compiled binary does not have, so any value would be
  invented -- naming them is a compile error instead. Values are baked in for
  the machine pyib is built for, which is also the machine it targets, so a
  Linux-built compiler reports `sys.platform == "linux"` and a `win32` branch is
  unreachable in that binary.

  Fixing the alias path caught a silent zero: `from sys import prefix` fell
  through to an uninitialised local and printed `0`. An alias into a builtin
  module is now resolved eagerly and errors when the member is not provided.

  This also corrected a wrong assumption from the classes work: 3.12 sets the
  `LOAD_ATTR` method bit for `xs.count(1)` but *not* for `sep.join(parts)`, so
  dispatching on that bit alone sent builtin method calls down the
  instance-attribute path in any program containing a class. The receiver's
  known tag is checked first now, and settles it whenever it is known.
- [x] **Stdlib stage 2: `os.path`.** `join`, `basename`, `dirname`, `normpath`
  in `src/compiler/path_builtins.rs`, POSIX semantics. The `ModuleRef` marker
  now chains, so resolving `os.path` pushes a fresh marker for the `LOAD_ATTR`
  that follows; functions bind to `CallTarget::Builtin` and dispatch like
  `CallTarget::Print`. `import os.path` binds only `os` in Python, so the dotted
  form records the root package rather than the submodule. `join` unrolls its
  fold at the call site, since the argument count is known there; the others are
  byte-level scans built on `string_methods.rs`, except `normpath`, which needs
  a component stack for `..` and so reuses `split`/`join` and the list tables.

  Verified by `tests/fuzz_os_path.py`, a differential harness that generates 163
  path-shaped cases and diffs every result against CPython -- `run_compare.py`
  runs it after the fixed tests. Hand-written cases would not have been enough:
  the corner cases that matter all return a plausible wrong string rather than
  failing. Confirmed the harness has teeth by inverting the absolute-component
  check in `join`, which it caught as 44 of 163 cases differing. `tests/os_path.py`
  pins the same behaviour as a fixed test.

  Windows is rejected rather than approximated: `ntpath` differs enough -- drive
  letters, both separators, `\\?\` prefixes -- that one implementation would
  give quietly wrong paths on one of the two platforms.

  `expanduser` is deliberately left to stage 3: it reads `HOME`, so it belongs
  with environment access rather than with the pure string functions.
- [x] **Stdlib stage 3: `os.environ`, `os.getenv`, `os.path.expanduser`.**
  `src/compiler/env_builtins.rs`. `os.environ` is a real pyib dict, built in
  `main` from libc's `environ` before any module body runs, so `[]`, `in`,
  `.get`, `len`, and assignment all come from the dict machinery already in
  place. `dict.get(key[, default])` was added for it. Covered by
  `tests/os_environ.py`.

  `os.getenv` and `expanduser` read that dict rather than calling libc `getenv`.
  That matters: assigning `os.environ["X"]` calls `setenv` in CPython, so a
  later `getenv` sees it. Reading libc directly would have made the two disagree
  with nothing to indicate it -- the write would land in pyib's copy and the read
  would miss it.

  `expanduser` handles `~` and `~/...` via `HOME`. CPython falls back to the
  password database when `HOME` is unset and resolves `~user` through it too;
  reading `struct passwd` means depending on its layout, so rather than guess a
  wrong home directory those two cases exit non-zero.

  `os.makedirs` was dropped from this stage: platformdirs uses
  `Path.mkdir(parents=True)` instead, and filesystem side effects are awkward to
  test deterministically. It belongs with stage 4 if it is wanted at all.

  Two pre-existing silent bugs surfaced. `len()` of a value whose tag was only
  known at runtime took the list path and evaluated to 0, so `len(os.environ[k])`
  was 0 -- it now checks for a string first. And iterating a dict read the *list*
  tables at the dict's id, silently looping zero times; that is now rejected,
  since implementing it belongs with the dict improvements item below.
- [x] **Stdlib stage 4: `pathlib.Path` (pure parts).** No native-class
  machinery was needed after all: a `Path` is a string with different
  operations, so it gets its own tag. `TAG_PATH` carries a string id like
  `TAG_STRING`, and the tag is what makes `Path("/a") == "/a"` false and prints
  it as a path. `src/compiler/pathlib_builtins.rs`.

  Working: `Path(a, b, ...)` with its own normalisation (empty and `.`
  components dropped, repeated separators collapsed, `..` *kept* -- Path is not
  normpath), `str()`, printing (bare at top level, `PosixPath('...')` inside a
  container, matching CPython's str/repr split), the `/` operator, `.name`,
  `.parent`, and equality by text. Covered by `tests/pathlib_path.py`.

  Not implemented: everything touching the filesystem -- `mkdir`, `exists`,
  `is_dir`, `open`, `iterdir`. Those need syscalls whose errors pyib cannot
  surface, and `is_dir`/`is_file` would mean depending on `struct stat`'s
  layout. platformdirs needs `Path.mkdir(parents=True, exist_ok=True)`, so that
  is the next piece if this is taken further.
- [x] **Runtime attribute dispatch.** `LOAD_ATTR` chose its path from the
  *compile-time* tag, so a value whose tag is only known at runtime -- returned
  from a function or method, or read out of a container -- was assumed to be an
  instance. A `Path` taking that path indexed the object tables with a string
  id. `emit_dynamic_load_attr` (`src/compiler/objects.rs`) now branches on the
  tag and merges the two results, so `TAG_PATH` reaches the path attributes and
  `TAG_OBJECT` the attribute dict; anything else still traps. Gated on the
  program actually building Paths (`uses_paths`), so a class-free program keeps
  the clearer compile error, and on a class-free program the object branch is
  replaced by the trap rather than reading dummy tables.

  This completes a pattern the other operators reached one at a time: `+`, `/`,
  `len`, `==`, ordering, and method dispatch all learned runtime tag dispatch
  after a silent bug. Attribute access was the last one guessing.

  `tests/pathlib_path.py` pins the case that makes it necessary -- `.name`
  reaching an instance attribute *and* a Path in the same program, both through
  runtime-tagged values, where picking either statically gets one wrong.
- [ ] Longer-term: generators, star-unpacking (`UNPACK_EX`), and richer
  exceptions (messages/args, `raise ... from`, custom exception classes, more
  builtin operations wired to raise: index-out-of-range, `KeyError`, etc.).

## Toolchain & infra

- [ ] **Pin the Python bytecode version.** `python_bridge` takes the first
  interpreter on PATH; on Windows `python` is 3.14 while the compiler targets
  3.12 opcodes. Probe `sys.version_info` and reject/warn on mismatch, or add
  the 3.13/3.14 opcode variants (`POP_ITER`, `LOAD_FAST_BORROW`,
  `BINARY_OP []`, ...).
- [x] **CI.** A GitHub Actions job (Linux, LLVM 18, Python 3.12) running
  `tests/run_compare.py` would have caught the `STORE_SUBSCR` operand-order bug
  and the 3.12 `BINARY_SLICE` regression. Added in
  `.github/workflows/ci.yml`: installs `llvm-18-dev`/`clang-18` from the Ubuntu
  24.04 repos, pins Python 3.12, builds release, and diffs every
  `tests/*.py` against CPython on push/PR. Fails the build on any mismatch.
- [ ] **Fix or document the Windows build.** `llvm-sys` fails under MSVC when a
  global msys64 `CFLAGS` leaks in; the build is WSL-only in practice.
- [x] **Convert `include!` files to real modules** with unit tests for the
  analysis passes. Each `src/compiler/*.rs` is now a `mod` that opens with `use
  super::*`, with its items at `pub(crate)`; `src/compiler.rs` re-exports them
  all so the flat namespace they were written against is unchanged. 25 unit
  tests cover `infer_unit_return_tag`, `infer_binary_result_tag`, and the
  specializer, built on the `cfg(test)` bytecode builders in
  `src/compiler/testing.rs`, and `cargo test` runs in CI.

  The `include!` diagnosis of the ICE was wrong, though. Bisected it: rustc
  1.95 ICEs (`slice index starts at N but ends at M`, in
  `check_mod_deathness`) on the *rendering* of a multi-span dead-code lint,
  inside `annotate_snippets`, whenever diagnostic-width auto-detection returns
  a degenerate value — which it does whenever cargo's output is not a terminal.
  It reproduces identically before and after this refactor, and disappears
  under any explicit `--diagnostic-width`, which `.cargo/config.toml` now pins
  to 120. That, not the module split, is what stops the bisects.
- [ ] **Differential fuzzing.** Generate small random programs in the supported
  subset and diff against CPython; `tests/run_compare.py` is already most of
  the harness.
