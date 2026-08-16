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
- [x] **Deep container equality.** `==` on two lists/tuples/dicts compared their
  table *ids*, so it meant identity: `[1, 2] == [1, 2]` was false where CPython
  says true. `emit_runtime_equal` now keeps only the cases it can settle from
  compile-time tags and hands everything else -- a container, or a tag known
  only at runtime -- to `pyib_deep_equal` (`src/compiler/equality.rs`), a
  self-calling function in the same shape as `pyib_print_value`: sequences
  compare length then element-wise, dicts compare length then probe each left
  key in the right one with `emit_dict_find_index` (so order does not matter and
  tuple keys match by content), and elements recurse through the same call. Same
  tag with the same payload short-circuits to true, which is both the fast path
  and what stops a self-referential list from recursing forever. Because `in`,
  `.count()`, `.index()`, `.remove()` and dict lookup all share
  `emit_runtime_equal`, they became structural too. `is` is untouched -- identity
  is exactly what it should test. Covered by `tests/container_equality.py`.
  Cost: an unknown-tag comparison is now a call instead of an inline branch, so
  a loop doing 120M dict-probe comparisons went 0.13s -> 0.19s (~0.5ns each);
  `tests/benchmark_*.py` show no measurable change. Guarding the call with an
  inline numeric compare did not recover it, so that was left out.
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
  are ignored; `.format()` substitutes every `{}` but refuses positional `{0}`
  and named `{name}`; and tuple `%` and multi-argument `%s` formatting are still
  unsupported.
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
- [x] **Iterating a string.** *A silent wrong answer, not a missing feature:*
  `for c in "ab"` compiled cleanly and printed nothing where CPython prints two
  lines. `emit_get_iter` picks the iterator's end bound by dispatching on the
  iterable's tag, and it knew only lists/tuples (their length), dicts (their key
  count), and a fallback that treats the raw payload as a range's stop bound. A
  string fell into the fallback, so the end bound became its *table id* read as
  a float -- typically a small number, and 0 for the first string interned,
  which is why the usual answer was an empty loop rather than a wrong-length
  one. `emit_iter_item` had no string arm either, so even a correct bound would
  have loaded the id out of the *list* table.

  Both halves now handle `TAG_STRING`: the end bound is the string's length
  (`emit_string_len`), and the item is a fresh one-character string cut from its
  buffer (`emit_string_char_at`, next to `emit_substring` in
  `src/compiler/string_methods.rs`). A compile-time tag settles it while
  emitting -- `for c in "ab"` and a string in a local emit the string path
  directly, with no dispatch -- and an unknown tag (a parameter, a value off a
  container) checks at runtime.

  That runtime check is a *branch* on both sides, not the `select` the list and
  dict lengths use. The string tables are indexed by the payload, so an
  unconditional length read would index them by whatever a non-string carries
  there: `for i in range(1000000)` reaching the dynamic path would read a
  million entries past the table. The item side has to branch anyway, since
  producing the character allocates. Because the string tables always exist
  (unlike the list/dict ones, which are dummy globals in a program that builds
  neither), the string arm is emitted regardless of `uses_list`/`uses_dict` --
  a program whose only iterable is a string was previously not even reaching
  the dispatch.

  `emit_iter_item` and `emit_push_iter_item` now take the `StackValueInfo`
  rather than the bare `RuntimeValue`, which is what carries the compile-time
  tag to them; `FOR_ITER` and `SEND` both already had it in hand.

  Covered by `tests/string_iteration.py`: a literal, a local, an empty string
  (both forms), the items used as strings (concatenation, `==`, `len`),
  nesting, a parameter, a string built at runtime (`.upper()`), collection into
  a list and a comprehension, one loop fed a string/list/dict/range in turn so
  every dispatch arm runs, and `yield from` a string -- which inherited the bug
  through `emit_get_iter` and is fixed with it, including the empty case.

  Limits, both shared with the rest of the string machinery: indexing is by
  byte while `emit_string_table_init` records lengths in *characters*, so a
  non-ASCII string iterates by the wrong count and cuts multi-byte characters
  apart; and each character is a fresh table entry, so iterating a long string
  leaks one allocation per character (ids are never reused).
- [x] **`sub in s`.** `CONTAINS_OP` rejected a string container outright
  ("'in' is only supported for lists, tuples, and dicts"). It now has a string
  arm, at compile time where the container's tag is known and on a runtime tag
  test where it is not, so `def has(hay, pin): return pin in hay` serves a
  string, a list, a tuple, and a dict alike. `in` on a string is a *substring*
  test rather than an element test, which is the one place the operator changes
  meaning with its operand. The scan is shared with `str.index` --
  `emit_string_find` returns the first offset or `-1`, and `index` adds the
  `ValueError` on top -- so the two cannot disagree. Covered by
  `tests/string_contains.py`.
- [x] **`s[i]`.** String subscript is its own arm of `BINARY_SUBSCR`
  (`emit_string_subscript`), with CPython's negative indexing and
  `IndexError: string index out of range`. It had no arm at all before: a
  known-string receiver hit the `Some(_)` catch-all and a receiver of unknown
  type -- a parameter, or a value out of a container -- fell to the list
  branch, so `s[i]` read the list tables with a string id and returned a wrong
  character with no error. Both sites now test the tag, the dynamic one at
  runtime. The index conversion is `build_float_to_signed_int`, not
  `float_to_i32`, which is unsigned and makes `s[-1]` poison. Covered by
  `tests/string_subscript.py`.
- [x] **`int(s)` / `float(s)`.** Both used to truncate the argument's payload as
  a float, and a string's payload is its table id -- so `int("42")` returned
  whichever id that literal occupied, silently. They now branch on the tag
  (`emit_numeric_conversion`) and parse a string through `strtol`/`strtod`
  (`emit_string_to_number`), with the `endptr` out-parameter deciding whether
  the whole string was consumed: a partial parse is CPython's
  `ValueError: invalid literal for int() with base 10: '3a'` /
  `could not convert string to float: 'abc'`, built at runtime since the
  message names the text. Surrounding whitespace is allowed, as in CPython.
  Covered by `tests/numeric_conversion.py`. Divergences: `_` digit separators
  are rejected (`int("1_000")` raises where CPython gives `1000`), since libc
  does the parsing; and a value too large for `f64` loses precision, pyib having
  one number type. That same single number type is why a whole float still
  prints as `42` rather than `42.0` -- the separate float-repr problem, not
  this one.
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
- [x] **`range(start, stop[, step])`.** All three forms are lowered, and a
  range bound to a variable is iterable wherever `for` works — the fixed
  `range(10)` form was the easy case; a range in a local, a global, a function
  argument, or built with an explicit step is now covered too
  (`tests/range_binding.py`).
- [x] **List comprehensions.** "Mostly reuses existing machinery" turned out to
  be right, for a reason worth recording. 3.12 *inlines* a comprehension into
  the enclosing frame rather than giving it its own code object, so everything
  around it — `SWAP`, `GET_ITER`, `FOR_ITER`, `END_FOR`, `JUMP_BACKWARD` — is
  the ordinary `for` loop machinery. Two opcodes were new:

  * `LOAD_FAST_AND_CLEAR` saves the loop variable, because the inlined
    comprehension borrows that slot and the `STORE_FAST` after `END_FOR` puts
    it back. pyib has no unbound locals, so there is nothing to clear, and the
    saved value is only ever stored back, never read.
  * `LIST_APPEND(n)` pops the element and appends it to the list `n` slots
    down. Popping down to it and pushing back mirrors `emit_swap`, which keeps
    the compile-time shadow stacks in step for free.

  What made the depths in `SWAP 2` and `LIST_APPEND 2` line up is that pyib's
  iterator already follows CPython's stack discipline: `GET_ITER` leaves a
  marker, `FOR_ITER` pushes it back only on the yielding path, and `END_FOR` is
  a no-op because exhaustion already dropped it. Had the iterator been kept
  off-stack, every depth in a comprehension would have been one out.

  Both abstract-stack passes model the pair too, or their depths drift and the
  specializer unboxes on bad information. Covered by `tests/comprehensions.py`,
  which pins the loop-variable restore, nested loops, comprehensions over
  dicts/ranges/tuples, and one inside a method. Dict and set comprehensions
  (`MAP_ADD`, `SET_ADD`) are still unsupported, as are generator expressions.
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
  `lstrip`, `rstrip`, `split`, `join`, `replace`, `count`, `index`,
  `partition`, `rpartition`, `rsplit`, `splitlines`, `center`, `ljust`,
  `rjust`, and `zfill` are lowered over the heap
  string table (`src/compiler/string_methods.rs`), emitted inline since the
  tables are module globals. `join` and `replace` size the output buffer in a
  counting pass before allocating, so each result is one `malloc`. Dispatch is
  by method name at `LOAD_ATTR`, except for `count` and `index`, which `list`
  also defines: a receiver whose tag is known takes its type's path directly,
  and one whose tag is not known compiles to `CallTarget::SharedMethod`, which
  branches on the tag at runtime (`emit_shared_method`) rather than assuming
  list. That is what makes `def hits(x, n): return x.count(n)` correct for a
  string and a list argument alike. Covered by
  `tests/string_methods.py` and `tests/string_count_index.py`. Limitations: byte
  comparisons throughout, so ASCII-only;
  `split` requires an explicit separator (no whitespace-splitting `split()`) and
  yields `[s]` for an empty separator where CPython raises `ValueError`;
  `replace` treats an empty `old` as a no-op; `join` reads non-string elements as
  string ids instead of raising `TypeError`; `count`/`index` take no `start`/`end`
  bounds; and `str.index` raises `ValueError` for an absent needle while
  `list.index` still returns `-1`.

  `strip`/`lstrip`/`rstrip` now take the character-set argument too, scanned
  linearly per byte examined — the argument is a handful of characters in every
  real use, so a lookup table would cost more to build than the scan saves.
  Config files need it for unquoting (`value.strip('"')`). The second batch —
  `partition`, `rpartition`, `rsplit`, `splitlines`, `center`, `ljust`,
  `rjust`, and `zfill` — landed with the multi-argument `.format()` work, all
  pinned against CPython in `tests/string_methods_more.py`. `partition` and
  `rpartition` return the 3-tuple around the first/last hit, or `("", "", s)`
  on a miss; `splitlines` splits on `\n`, `\r\n`, and `\r` with a `keepends`
  flag; `center` uses CPython's `left = extra/2 + (extra & width & 1)`; and
  `zfill` puts the zeros after a leading sign. New limitations: `partition` and
  `rpartition` trap on an empty separator (CPython raises `ValueError`), the
  padding methods trap on a fill longer than one character, and `rsplit` takes
  no `maxsplit`.
- [x] **`with` blocks and reading a file.** `BEFORE_WITH` pops the context
  manager and pushes its bound `__exit__` followed by `__enter__()`'s result.
  pyib has no objects carrying those methods, so the only managers it accepts
  are builtin ones: a file is its own `__enter__`, both slots get the manager,
  and a `ContextExit` marker tells the eventual bare `CALL 3` what it is —
  there is nothing at that call site to resolve otherwise.
  `WITH_EXCEPT_START` answers the same way and returns falsy, so an exception
  passing through a `with` is re-raised rather than suppressed.

  `Path.open()` reads the whole file at open time and the value it returns *is*
  the contents (`TAG_FILE`, payload a string id), so `.read()` is a retag and
  `.close()` has nothing to release. Sized with `ftell` rather than `stat`,
  which keeps this to stdio — but that also means a procfs or sysfs file, which
  reports size 0, reads as empty. A file that will not open traps. Not
  modelled: writing, incremental reads, modes, encodings, a global `open()`,
  and any user-defined context manager. Covered by `tests/file_reading.py`.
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
- [ ] **Slice assignment** (`STORE_SLICE`). Tuple slices now keep `TAG_TUPLE`:
  `BINARY_SLICE` selects the result tag from the source at runtime rather than
  always saying `TAG_LIST`, and both abstract-stack passes follow the source
  too — claiming `TAG_LIST` for a tuple sent it down the wrong path anywhere
  the compile-time tag decides. Found by `tests/varargs.py`, where `base[1:]`
  on a `*args` tuple printed `[2, 3]` for CPython's `(2, 3)`.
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
  `tests/exceptions_control.py`. Limitations at the time: exceptions carried no
  value/message or traceback (only a type code), and `ZeroDivisionError` was the
  only builtin operation wired to raise. See the richer-exceptions item below
  for what that turned into.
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
- [x] **Stdlib stage 5: a registry, and the rest of the pure `os.path`.**
  The four stages above each added their names to a different list: a `(module,
  member, value)` table for constants, a `(module, member)` table for functions,
  a `match` in `emit_builtin_call`, a `match` in `scan_list_dict_usage` for the
  tables a function needs, and a blanket "every builtin returns a string" in the
  return-tag inference. Five places to edit for one function, and the last one
  was already wrong -- `os.getuid` returns a number, so a function whose body
  was `return os.getuid()` was inferred to return a string.

  `src/compiler/stdlib.rs` replaces `builtins.rs` with one row per member,
  carrying its kind (constant, value, or callable), arity, return tag,
  availability, and which runtime tables it needs. Everything else asks the
  registry: the import checks, attribute and alias resolution, the call
  dispatcher, `analysis.rs` for the return tag, `pruning.rs` for the
  compile-time value, and `scan_list_dict_usage` for the tables. Arity and
  availability are checked once, in the dispatcher, so an emitter only emits.
  `cargo test` covers the invariants that used to be conventions -- unique
  names, a registered parent for every submodule, every constant interned before
  the string table freezes, and `.with_lists()` on anything returning a tuple.

  Reading the needs off the registry fixed a real gap: `from os.path import
  normpath` did not turn the list tables on, because the scan only looked at
  `LOAD_ATTR`. It now consults the registry for `LOAD_NAME`/`LOAD_GLOBAL`/
  `IMPORT_FROM` too, so the imported spelling works.

  New members, chosen as the ones with an honest answer rather than by what
  another library needs: `os.path.isabs`, `split`, `splitext`, `exists`,
  `abspath`, and `os.getcwd`, plus the whole `string` module (character-class
  constants -- pure data, and the smallest possible worked example of adding a
  module). `split` is `(dirname, basename)`, which is how `posixpath` defines
  it; `abspath` is `normpath(join(getcwd(), p))`, where `join`'s absolute-tail
  rule does the `isabs` test for free; `splitext` ports CPython's walk over the
  leading dots of a filename, the rule that makes `.bashrc` all root and no
  extension. `exists` is `access(2)`, the call `Path.exists` already made;
  `isdir`/`isfile` stay out, since they mean depending on `struct stat`.

  `tests/fuzz_os_path.py` now runs six functions over its corpus, 235 cases,
  all matching CPython; `tests/os_path_more.py` and `tests/stdlib_string.py`
  pin the same behaviour as fixed tests. `STDLIB.md` is the procedure for
  adding the next one, including the two things that make a test lie: the
  working directory differs between the interpreter and the compiled binary,
  and floats print through `%.15g`.

  Left out deliberately: `math`, because pyib has no int/float distinction and
  prints through `%.15g`, so `math.sqrt(16)` would print `4` where CPython
  prints `4.0` and `math.pi` would lose a digit -- a float-repr problem to fix
  before a module leans on it. `sys.maxsize` for the same reason. `time.time`
  and `os.getpid` because a differential test cannot pin them.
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
- [~] **Generators (partial).** Every other unit keeps its frame in allocas,
  which is fine because the frame dies when the function returns. A generator's
  does not: it suspends at each `yield` and the next step resumes, so the
  locals, the operand stack, *and* any loop's iterator state have to outlive
  the call. So a generator gets a **heap frame** and its body becomes a state
  machine — the entry block switches on a resume index, `YIELD_VALUE` records
  the next one and returns, falling off the end reports done. Calling a
  generator function builds one without running the body;
  `src/compiler/generators.rs`.

  What kept this tractable is that `UnitState` already reaches its frame through
  pointers (`local_reprs`, `stack_ptr`, `tag_stack_ptr`, `sp_ptr`), so aiming
  them at heap memory left every other emitter untouched.

  Three things that were not obvious:

  * **Resume points must be block leaders**, or the entry switch jumps into the
    middle of a block and the values defined above it do not dominate their
    uses. That is the whole reason the frame had to leave the allocas.
  * **Frame pointers must be recomputed at each use, not cached.** The iterator
    slot GEPs were computed in the `GET_ITER` block and used from `FOR_ITER`,
    which a resume can enter directly — LLVM rejected it for exactly the same
    dominance reason.
  * **The resume must push the sent value.** CPython leaves what `send()`
    passed on the stack for the following `POP_TOP` to discard; iteration sends
    `None`. Omitting it underflowed the operand stack, and since that stack
    lives in the heap frame the next push wrote *below* the buffer — one
    generator silently corrupting another's locals.

  Working and covered by `tests/generators.py`: yields with and without
  arguments, state carried across a suspension, a `for` loop spanning a yield
  over lists, tuples, dicts and ranges, a generator held in a local and driven
  in the same block, generator methods, a generator driving another generator,
  an empty generator, and two generators of the same function driven
  independently. In `platformdirs` this takes the stub count from ten to two.

  Not done, each loud rather than silently wrong:

  * `send()` with a value of its own, `throw()`, `close()`, and generator
    expressions. `CLEANUP_THROW`, the block a resumed `throw()` lands in, is a
    trap; ordinary iteration never enters it.
  * A generator must reach its loop with a **compile-time tag**. Held across a
    block boundary the tag is dropped, and the loop traps rather than reading
    the generator id as a list id. Generator *methods* used to fail the same
    way — dispatch merges its branches into one value — and now do not: the
    result is marked TAG_GENERATOR when every candidate implementation is a
    generator, which is what makes `dirs.iter_cache_dirs()` work.
  Fixed after the first version shipped: a generator that yielded from inside a
  loop over anything but a `range` **segfaulted**. The entry block zeroed `sp`
  the way every unit does — correct for a frame that dies with the call, wrong
  for one that is saved, because it also ran on every *resume* and threw away
  the operand stack the suspension had preserved. The loop's iterator marker
  lives on that stack and `FOR_ITER` pops it each time round, so it came back as
  garbage and the element load faulted on a null buffer.

  Worth recording how it was found, because two days of source-level bisection
  did not find it: every hypothesis about the source shape had a working *and*
  a crashing example, which was the clue that the trigger was not semantic. An
  `lldb` backtrace put the fault on a `double` load from a null base, which
  identified it as an element read with a garbage list id; `PYIB_NO_OPT=1`
  (see `optimize_module_for_output`) then made the generator body visible as a
  function again instead of inlined into `main`, and the offending `store i32 0`
  was the third instruction of the entry block. Bisecting behaviour was the
  wrong tool; reading the IR took minutes.
  * `list()`, `tuple()`, `sum()`, `min()`, `max()`, `len()`, `reversed()` over a
    generator are refused — they read a length, which on a generator id would
    quietly give an empty result. Only a `for` loop drives one.
- [x] **`yield from`.** `SEND` turned out to be `FOR_ITER` with a different
  stack discipline, and that framing is the whole implementation. 3.12 lowers
  `yield from x` to `GET_YIELD_FROM_ITER`, `LOAD_CONST None`, then a two-edge
  loop: `SEND` steps the sub-iterator and either falls through to a
  `YIELD_VALUE` that re-yields the item, or jumps to `END_SEND` carrying what
  the sub-iterator *returned*. `GET_YIELD_FROM_ITER` is `iter()` except that a
  generator passes through unchanged, which is exactly the distinction
  `emit_get_iter` already makes from the compile-time tag — so it reuses it, and
  a sub-iterator is set up the way a `for` loop's is. `emit_send` is in
  `src/compiler/iteration.rs` beside `emit_for_iter`.

  What had to be got right is the **shadow-stack bookkeeping across the two
  branches**. `SEND` leaves the sub-iterator in place and replaces only the
  value being sent, so both edges are two deep: `[sub, item]` falling through,
  `[sub, result]` jumping. The emitter's compile-time stacks are linear — one
  entry per `push_value`, whichever branch actually runs — so the push has to
  happen *once*, in a block both edges pass through. The counted path therefore
  computes the item and the None result into a slot pair, branches both into a
  single push block, and re-tests `has_next` there to pick the successor
  (`has_next` is computed in the block that dominates it, so the second branch
  is free). Pushing separately in each branch would have left the shadow stack
  one deeper than the runtime one on every path after the split, and every
  later depth in the unit off by one.

  The other half is `END_SEND`, and it is the subtler one. Blocks are emitted in
  offset order, so the shadow stacks arrive there from the *yield* path — the
  `RESUME` that pushes what `send()` passed, which is None. The value that
  actually reaches that block came off the other edge and is whatever the
  sub-iterator returned. The depths agree, which is why nothing crashes; the
  compile-time *tag* does not, so `END_SEND` re-pushes the runtime value with
  nothing claimed about it. Carrying TAG_NONE through would have sent `x = yield
  from g()` down the wrong compile-time path at every use.

  A non-generator sub-iterable is counted exactly as a `for` loop counts it, and
  its position lives in the generator's frame: `yield from` spans a suspension
  by construction, so an alloca would restart it from zero on every resume.
  `GeneratorInfo::iter_index` now reserves slots per `SEND` as well as per
  `FOR_ITER` (`is_iteration_step`), and both opcodes recompute their frame
  pointers at use through the same `iterator_slots` helper. That path is not a
  nicety: `platformdirs/unix.py` delegates with `yield from
  self._site_config_dirs`, a property returning a *list*.

  A generator's `return` value now travels rather than being flattened to None
  when it finishes, since `yield from` evaluates to it. A `for` loop still
  discards it, which is what CPython does too.

  Covered by `tests/yield_from.py`: delegation to a generator, to an empty one,
  two delegations in one body, three-deep chaining, lists/tuples/ranges/dicts/a
  parameter/an empty list, mixed element types, delegation inside a loop, a
  `for` loop and a `yield from` sharing a frame, `x = yield from g()` reading
  the sub-generator's `return`, a generator method delegating to another, and
  recursive delegation. `platformdirs`' four `iter_*` methods now compile
  natively and match CPython, which was the last of the ten stubs generators
  started with.

  Inherited limits, both shared with `for` rather than new here: the
  sub-iterator must reach `SEND` with a compile-time tag (`yield from make(n)`,
  where `make` merely *returns* a generator, traps — as `for v in make(n)`
  already did), and `yield from "ab"` yielded nothing, because iterating a
  string was not modelled at all. That second one was silent rather than loud,
  and is now fixed where `for` handles it — see "Iterating a string" above.
- [x] **Star-unpacking (`UNPACK_EX`).** `a, *rest, b = seq`. The operand packs
  the count of targets before the star in its low byte and the count after it in
  the next; the starred slice is `seq[before : len - after]`, whose length is a
  runtime value, so `emit_unpack_ex` fills the star list with a counted loop over
  `max(0, len - before - after)` and then pushes the trailing targets, the list,
  and the leading targets -- in that order, so the leftmost target lands on top.
  Covered by `tests/unpack_star.py`. A sequence too short for the fixed targets
  leaves the star empty and the fixed ones reading past the end; CPython raises
  `ValueError` with a message counting both sides, which needs a runtime-built
  string.
- [x] **Richer exceptions.** An exception is now an *instance*, not a bare type
  code: `pyib_new_exception(code, message, args)` allocates an id into four
  parallel tables (class code, message string id, args tuple id, `__cause__`),
  and `pyib_exc_value`/`pyib_exc_current_value` carry it alongside the codes the
  control flow already used. What that buys:
  * **Messages and args.** `raise ValueError("boom")` keeps the text: `print(e)`,
    `str(e)`, and f-strings render it, `e.args` is a real tuple, and `repr()`
    (what a container element gets) prints `ValueError('boom')`. The message is
    rendered at *construction*, where the argument's tag is most likely known;
    `str(e)` afterwards has only the id. Several arguments render as the args
    tuple the way CPython does, except through `str()`/f-strings, which would
    need list formatting and yield `""`.
  * **`raise ... from`.** RAISE_VARARGS with two operands stores the cause on the
    instance; `e.__cause__` reads it back, and `from None` leaves the sentinel a
    plain `raise` starts with.
  * **Custom exception classes.** `class ConfigError(Exception)` gets a code
    appended after the builtins, and `pyib_exc_matches` walks a constant parent
    table instead of the hardcoded `ArithmeticError`/`LookupError` special cases
    -- so a user subclass is caught by a handler for any of its bases, at any
    depth. A subclass that defines members is rejected rather than silently
    reduced to a type code.
  * **Builtin operations that raise.** Index out of range on a list or tuple
    (load *and* store), a missing dict key (`KeyError('k')`, quoted the way
    CPython's repr does), `pop` from an empty list, `remove` of a value that is
    not there, and division/modulo by zero -- all with CPython's wording. Also
    `assert cond, "msg"`, whose message CPython passes in the callable's self
    slot, which took a `CallTarget` marker to read correctly.
  * An uncaught exception now writes `ClassName: message` to stderr (CPython's
    last traceback line) and exits 1.
  Covered by `tests/exceptions_messages.py`, `tests/exceptions_custom.py`, and
  `tests/exceptions_raising_ops.py`. Limits: the raising operations only raise in
  a program that uses exception constructs *somewhere*, since a program with no
  handlers emits no propagation checks and the flag would go unread (the same
  rule division by zero already followed); `.args`/`__cause__` need a receiver
  whose tag is known, so an exception read out of a container answers `str()` but
  not `.args`; and there is still no traceback.

## Running a real library: `platformdirs`

The four stdlib stages above were each chosen by what `platformdirs` needs. This
section is the rest of the distance, measured against the actual 4.2.0 source
(`api.py`, `unix.py`, `__init__.py`) rather than guessed at: every claim below
was probed against the compiler as it stands.

Three milestones, smallest first:

- **M1** — `from platformdirs.unix import Unix`, then
  `Unix(appname="myapp").user_config_dir`. Goes straight at the platform class,
  so it never needs a class as a value.
- **M2** — `import platformdirs`, then `platformdirs.user_config_dir("myapp")`.
  The front door adds exactly one thing: `PlatformDirs` is a *class held in a
  variable*, picked at import time by `_set_platform_dir_class()`.
- **M3** — the media dirs (`user_documents_dir` and friends). These are the only
  part of the library that reads a config file, and so the only part that needs
  `with`, `configparser`, and generators.

**The M1/M2 split turned out to be wrong, and Python is why.** Importing
`platformdirs.unix` runs `platformdirs/__init__.py` first — that is what
importing a submodule *means* — and the package body is where
`PlatformDirs = _set_platform_dir_class()` lives. There is no way to reach the
platform class without executing the line that returns a class as a value, so
classes-as-values moved from M2 into M1.

**M1 is reached, and most of M2 with it.** Unmodified `platformdirs` 4.2.0,
vendored beside the script, compiles to a native binary whose output is
byte-identical to CPython's:

```python
import platformdirs
print(platformdirs.user_config_dir("myapp"))          # /home/you/.config/myapp
print(platformdirs.user_log_dir("myapp"))             # /home/you/.local/state/myapp/log
print(platformdirs.user_runtime_dir("myapp"))         # /run/user/1000/myapp
d = platformdirs.PlatformDirs("app", version="2.0", ensure_exists=True)
print(d.user_cache_dir)                               # and the directory is created
```

Verified for `user_data_dir`, `user_config_dir`, `user_cache_dir`,
`user_state_dir`, `user_log_dir`, `user_runtime_dir`, the `PlatformDirs` object
API, `appauthor`/`version` arguments, `XDG_*` overrides, and `ensure_exists`
actually creating the tree.

**M2 is complete.** `site_config_dir`, `site_data_dir`, and `site_cache_dir`
went through `_site_config_dirs`, a list comprehension — that landed (see the
comprehensions item above), and the whole directory API now matches CPython.
Everything still stubbed in a `platformdirs` build is a generator:

```text
note: 10 function(s) could not be lowered and will exit(1) if called:
  platformdirs.api:PlatformDirsABC.iter_config_dirs: RETURN_GENERATOR
  ... and the other nine iter_* methods
```

**M3 is half done, and the half that is missing is a `configparser`.** The
media dirs (`user_documents_dir` and friends) now compile and are correct:

```text
/home/jason/Documents   /home/jason/Downloads   /home/jason/Pictures ...
```

That took `with`, `Path.open()`/`.read()`, and `strip(chars)` — all landed, see
the items below. But the answer is only correct on a machine with **no**
`~/.config/user-dirs.dirs`. Where that file exists, `_get_user_dirs_folder`
reaches `ConfigParser` and traps:

```text
pyib: 'ConfigParser' needs module 'configparser', which pyib cannot build
```

Loud rather than wrong, and confined to one function — but it does make the
media dirs machine-dependent, which is worth knowing before relying on them.
Note that the earlier framing of M3 as needing *generators* was wrong: the
generators in `platformdirs` are the `iter_*` methods, a separate API surface,
not part of the media dirs.

Closing that gap means a native `configparser`, which is a project rather than
a step. The shape is clear enough — a parser is a dict of section name to a
dict of options, so `parser["top"]`, `key in section`, and `section[key]` all
fall out of the existing dict machinery, and the parsing loop is `split`,
`strip`, and `startswith` over the lines. What makes it a project is the
semantics: CPython lowercases option names via `optionxform`, and has
interpolation, comment prefixes, duplicate-key errors, and `DEFAULTSECT`.
Getting a subset of that subtly wrong is exactly the failure mode
`tests/fuzz_os_path.py` exists to catch, so it wants a differential harness of
its own rather than hand-written cases.

The ordering below is a dependency order, not a wish list. Items 1-2 are
independent of `platformdirs` and worth doing regardless; 3-5 are what make a
real package compile at all; 6-9 are the specific constructs the library uses.

- [x] **Tag-aware truthiness.** *Blocker, and a silent wrong answer today.*
  `if`/`while`/`not` test `value != 0.0` on the payload, so a string or dict is
  truthy whenever its *id* is nonzero. `unix.py` uses `if not path.strip():` six
  times to decide whether an XDG variable was set; with an unset variable that
  reads `""`, whose id is nonzero, so the fallback never runs. Probed directly:

  ```python
  path = os.environ.get('XDG_CONFIG_HOME', '')
  if not path.strip():
      path = 'fallback'
  print(path)          # CPython: fallback     pyib: (empty line)
  ```

  Truthiness has to dispatch on the tag the way `len`, `==`, `+`, and attribute
  loads already learned to: `TAG_NONE` false, `TAG_NUMBER` false at 0.0,
  `TAG_STRING`/`TAG_PATH` false at length 0, `TAG_LIST`/`TAG_TUPLE`/`TAG_DICT`
  false at length 0, `TAG_OBJECT` always true. That is `emit_truthy` in
  `ops.rs`, called from `emit_conditional_jump` and `UNARY_NOT`, with the
  compile-time tag short-circuiting the dispatch where it is known — so
  `number_locals` keeps its cheap test and loop conditions do not regress.
  `bool()` is also unsupported today (`CALL has no callable target`) and falls
  out of the same helper. `[]` is *accidentally* falsy right now because the
  first list gets id 0; a test has to pin a non-first empty container, or it
  will pass for the wrong reason.

  Landed as designed. Defaulting an *unrecognised* tag to true rather than to
  the payload test is the detail that matters: an instance holding object id 0
  has no emptiness to test and must stay truthy. `bool` yields to a user
  function of the same name, which `tests/boolean.py` turned out to rely on;
  the older builtins around it do not, which is a pre-existing gap rather than
  a decision. Covered by `tests/truthiness.py`.

- [x] **Prune provably-dead branches.** `sys.platform` and `os.name` are baked
  in at compile time (stage 1 decided that deliberately), so
  `if sys.platform == "win32":` has a known answer while pyib still lowers both
  arms. That one fact is behind three separate failures:

  - `unix.py` defines `getuid` in the `win32` arm and imports it from `os` in the
    other, which trips the "imported and also defined as a function" rejection.
  - `__init__.py` imports `windows`/`macos` in arms that cannot run on Linux.
  - `if TYPE_CHECKING:` blocks import from `typing` purely for annotations.
    Interning `TYPE_CHECKING` as a compile-time `False` makes these dead too, and
    then no `typing` stub is needed for them at all.

  Don't delete instructions — jump targets and the exception table are indexed by
  offset. Compute the unreachable offsets from a constant-folded conditional
  jump, emit `unreachable` for those blocks, and skip them in the analysis passes
  (`collect_import_aliases`, `collect_classes`, `collect_module_globals`, the
  rebind check, and the specializer). Skipping the analyses is the point: it is
  what lets the win32 `def getuid` stop conflicting with the real import.

  Landed in `src/compiler/pruning.rs`, and simpler than planned: unreachable
  instructions are rewritten to `NOP` *in place*. Offsets stay put, so jump
  targets and the exception table keep meaning what they meant, and every
  analysis pass already filters `NOP` out — so not one of them needed touching.
  Blanking the store was not enough on its own: the dead `def getuid` still had
  a code object, and `resolve_symbol` prefers a defined function over an import
  alias, so units that only dead code defines are dropped too. Two extensions
  the real source forced — a module-level name bound exactly once to a boolean
  literal counts as constant (`platformdirs/version.py` writes
  `TYPE_CHECKING = False` longhand instead of importing it), and modules
  nothing reachable imports any more are dropped outright, which is what spares
  a Linux build from having to make sense of `windows.py` and its `ctypes`.

- [x] **Packages and relative imports.** `from .api import PlatformDirsABC` and
  `from platformdirs.windows import Windows` are both rejected today, and
  `local_imports` in `python_bridge.rs` filters out exactly these
  (`node.level == 0` only). Needs: resolving `pkg/__init__.py` and
  `pkg/sub.py`, dotted module keys, and `level > 0` resolved against the
  importing module's package. The `module:name` symbol key already tolerates
  dots in the module part, so most of the compiler is unaffected — this is
  mostly bridge work plus `IMPORT_NAME`/`IMPORT_FROM` in `analysis.rs`.

  Landed. `IMPORT_NAME` carries the name as *written* (`from .api import X`
  says only `api`), so `collect_import_names` resolves each one against its
  module once and everything else reads that map — the alias pass and the
  lowering cannot disagree about which module an import names. Three things the
  design missed: aliases have to *chain*, since a package re-export means
  `__main__:f` reaches `pkg:f` and only then `pkg.api:f`; `from pkg import sub`
  binds a submodule, not a member, whenever `pkg.sub` is itself compiled; and
  reading `pkg.f` has to go through `resolve_symbol` rather than a bare
  `qualify`, because `f` may be a name the package imported rather than defined.
  Covered by `tests/imports_package/`, which nests two packages, re-exports
  through both, and reaches back up with `..`.

- [x] **Compile-time-only module stubs.** `__future__` (a directive, not a
  module — the import should lower to nothing) and `abc` (`ABC` contributes no
  members, which the inheritance work already handles; `abstractmethod` is
  identity). `typing` needs a stub only for its *unconditional* uses —
  `unix.py` has a bare `from typing import Iterator` at module level, used only
  in annotations, which `from __future__ import annotations` turns into strings
  that are never evaluated. So the binding needs to exist and never be read;
  binding it to a poison value that errors on use is honest and keeps the
  "named error rather than a guess" rule.

  Landed as `STUB_MODULES` in `src/compiler/builtins.rs`, plus a boolean
  constant table so `typing.TYPE_CHECKING` is a real `False`. A base class pyib
  cannot model now resolves in the one position where the value is provably
  discarded — between `LOAD_BUILD_CLASS` and its `CALL`, where the only loads
  are the name constant and the bases. Covered by `tests/stdlib_stubs.py`.

  The bridge also erases annotations outright now (`EraseAnnotations` in
  `python_bridge.rs`), which was not in the plan and turned out to be load
  bearing. A bare `x: int` exists only to write `__annotations__`, so compiling
  it means evaluating an arbitrary typing expression for a dict nothing can
  read — and worse, a function annotation sets `MAKE_FUNCTION`'s 0x04 flag and
  pushes its own operands, which shifted the defaults tuple away from where
  `collect_function_defaults` looks for it. `def f(a, b: int = 7)` was reading
  its defaults off the annotations. That is a latent bug this uncovered, not one
  `platformdirs` introduced.

- [x] **Trap stubs for units pyib cannot lower.** *The leverage item.* Today one
  unsupported opcode anywhere aborts the whole compile. In `unix.py`,
  `_get_user_dirs_folder` uses `with` (`BEFORE_WITH`) and `ConfigParser`, and
  `iter_config_dirs` uses `yield` (`RETURN_GENERATOR`) — neither is reachable
  from `user_config_dir`, but both stop the build. That is the general shape of
  every real library: branches for platforms and features the caller never
  touches.

  When lowering a unit fails, emit its body as a call to a
  `pyib_unsupported(name, reason)` runtime helper — one line to stderr, exit 1 —
  keeping the `{double, i32}` signature so call sites are unchanged, and print a
  compile-time summary of everything stubbed. The program then compiles and is
  correct as long as it never calls those functions, and fails loudly rather
  than wrongly if it does. Keep the current behaviour behind `--strict`, and
  never stub a module body or `__main__`: a stubbed initialiser would skip
  module setup with nothing to show for it.

  This turns generators, `with`, and `configparser` from M1 blockers into M3
  work. Note the granularity, though — a stub fires per *unit*, so a
  rarely-taken branch inside a function that *is* called still needs real
  support. That is exactly why `Path.mkdir` below is on the critical path even
  though `ensure_exists` defaults to `False`.

  Landed as `emit_unsupported_stub` / `emit_trap` in `entry.rs`; strictness is
  `PYIB_STRICT=1` rather than a flag, since the compiler takes positional
  arguments only. The emit loop already stops at a terminated block, which is
  what lets a trap stand in for a single *instruction* as well as for a whole
  body. Covered by `tests/imports_stubbed/`, where the imported module has a
  generator, a `with` block, and an import of a module pyib has no answer for,
  and the caller compiles and runs because it touches none of them.

  Two things the real library forced beyond the plan. An import of a module
  pyib cannot build binds nothing rather than trapping at the import —
  `platformdirs/unix.py` imports `configparser` at module level and touches it
  in one method, so trapping at the import would kill the program at startup
  over a name it never uses; reading such a name is what traps. And a *module
  body* that will not lower is no longer fatal either: the module is dropped
  and the compile retried without it, so `platformdirs/android.py` (decorated
  `@lru_cache(maxsize=1)`, reachable only when `$ANDROID_DATA` says the machine
  is a phone) costs an import-site trap instead of the whole build. `__main__`
  is still exempt from both: the script in front of the user gets the compile
  error, because its imports are not optional.

- [x] **Classes as first-class values (`TAG_CLASS`).** *Now M1 — see above.*
  `_set_platform_dir_class()` returns a class, `PlatformDirs` holds it, and
  `PlatformDirs(appname=...)` constructs from it. Classes are compile-time only
  today and storing one is a named error. A `TAG_CLASS` carrying the class id
  that `ClassInfo.index` already assigns is the natural fit, with `CALL` on a
  runtime class value dispatching over the known class ids to the right
  `__init__` — the same shape `member_implementations` already emits for method
  dispatch, so it needs no new machinery, just a third caller.

  Landed. A class name in a *value* position pushes its `ClassInfo.index`
  under `TAG_CLASS`; a `CALL` on such a value switches on that id and
  instantiates in each arm. Only classes whose `__init__` accepts the call get
  an arm — a class that cannot is not a compile error, since the value may
  never hold it, but a program where *no* class can is. Covered by
  `tests/class_values.py`.

  What made this more than a tag was the *call-target stack*. Resolving a
  callable at its load site means `call_targets` gets one entry per call, and a
  callee that is only a value pushed nothing — so the inner call in
  `print(pick("dog")("Rex"))` popped `print`'s target and everything after it
  was off by one. `PUSH_NULL` is the fix: CPython emits it exactly where a
  callable is about to be loaded, so it pushes a `Value` marker that a load
  which *does* resolve replaces (`push_call_target`). Every target push has to
  go through that helper — the two that did not were enough to break
  `sep.join(...)`, because `LOAD_ATTR` on a builtin constant is one of the
  places CPython spells the call with `PUSH_NULL` rather than the method bit.

  Two failures are deferred rather than reported, for the same reason the trap
  stubs are: reading a name from a module pyib cannot build, and calling
  something that is not callable, both become runtime traps *inside a
  function*, where the path may never be taken. In a module body they stay
  compile errors, because a module body always runs — which is what lets the
  retry drop `platformdirs/android.py` instead of failing the build. The cost
  is real: `CALL has no callable target` is no longer a compile-time error
  inside a function.

  Fixed along the way, and needed before this one can be reached: a class
  inheriting from a class in *another module* never resolved. `collect_classes`
  can only qualify a base with the module that names it, so
  `class Unix(PlatformDirsABC)` recorded `platformdirs.unix:PlatformDirsABC`
  while the class lives at `platformdirs.api:PlatformDirsABC` — the MRO stopped
  at the subclass and every inherited member, `__init__` included, looked like
  it did not exist. `resolve_class_bases` follows the import aliases.

- [x] **Decorator stacking and `abstractmethod`.** `decorator_before` matches a
  single `LOAD_NAME`/`MAKE_FUNCTION`/`CALL`/`STORE_NAME` shape; `api.py` stacks
  `@property` over `@abstractmethod` on sixteen members. Generalise it to a
  chain, treat `abstractmethod` as identity (the subclass override is what
  resolves anyway), and decide `staticmethod`/`classmethod` while there.
  Class-level variables belong here too: they are currently a named error, and
  while the `user_*_dir` path does not need them, `__all__` and the version
  constants make them the next thing anyone hits.

  Landed as `decorators_before`, returning the whole chain outermost-first,
  with `abstractmethod` filtered out as an identity decorator so
  `@property @abstractmethod` reads as a plain `@property`.
  `@staticmethod`/`@classmethod` and class-level variables are still named
  errors. Divergence worth knowing: CPython refuses to instantiate a class with
  an unimplemented abstract member, and pyib will call the stub body instead.

  This also fixed a second, bigger miss: an *annotated* `@property` pushes an
  extra `LOAD_CONST` before the code object, so matching a fixed offset back
  from the store walked straight past it and reported every annotated property
  as an unsupported member. `platformdirs` annotates all of them.

- [x] **Varargs and star-unpacked arguments.** `_append_app_name_and_version(self,
  *base)` needs a varargs parameter (bound as a tuple), and its body calls
  `os.path.join(base[0], *params)`, which needs `CALL_FUNCTION_EX` /
  `LIST_EXTEND` / `CALL_INTRINSIC_1`. `bind_call_arguments` resolves everything
  at compile time from a known argument count; a star-unpacked list is only
  known at runtime, so `os.path.join` in particular has to grow a runtime loop
  over a list rather than the unrolled fold it uses now. Keyword-only defaults
  (`MAKE_FUNCTION` flag 0x02) are rejected today and are cheap to add alongside.

  Landed. `*args` gets **one extra parameter pair**, always passed, holding a
  tuple the call site packs from whatever positional arguments the named
  parameters did not take — so the signature does not vary with the call, and
  the fixed one-pair-per-parameter convention is untouched. The vararg counts as
  a parameter to the specializer, or it would be seeded like an ordinary local,
  unboxed, and stripped of `TAG_TUPLE`. `scan_list_dict_usage` also has to know
  about it: a program whose only sequence is a vararg still needs the list
  tables, and without that the tuple was packed through dummy globals.

  Star-unpacked *calls* serve two callees, which is what real code uses.
  `os.path.join` folds over the sequence (`emit_path_join_sequence`, seeded with
  `""` so one loop covers the first component too), and a function whose only
  parameter is `*args` takes the tuple through unchanged, which is argument
  forwarding. Anything else would mean splitting a runtime-length tuple across
  fixed parameters, which this calling convention cannot express, so it is a
  named error. `LIST_TO_TUPLE` is a retag rather than a copy: lists and tuples
  share storage, and the list being converted was built by the compiler for this
  one purpose. Covered by `tests/varargs.py`.

  The note above about keyword-only defaults was wrong, and they are still
  rejected. They need a second parameter group that positional arguments cannot
  fill, not just a defaults source — `function_params` currently *is* the
  positional list, so adding kwonly names to it would let positionals spill into
  them. `platformdirs` does not use any.

- [x] **`Path.mkdir(parents=True, exist_ok=True)`, `Path.exists()`,
  `os.getuid()`.** The first filesystem syscalls. `_optionally_create_directory`
  is called on every `user_*_dir` access, so `mkdir` must really exist even
  when `ensure_exists` is `False` (see the granularity note above). `parents=True`
  is a scan for separators plus one `mkdir(2)` per prefix, treating `EEXIST` as
  success, which is also what `exist_ok=True` means. `exists()` should use
  `access(path, F_OK)` rather than `stat`, which sidesteps the `struct stat`
  layout dependency that kept `is_dir`/`is_file` out of stage 4 — those two still
  need `stat` and can stay out. `getuid()` is a bare libc call feeding
  `f"/run/user/{getuid()}"`.

  Landed in `src/compiler/pathlib_builtins.rs`, with `mkdir`/`access`/`getuid`
  declared alongside the other libc functions. Two things the plan did not
  anticipate. Both `mkdir` flags are tested at *runtime*, not folded: arguments
  travel through the operand stack, so by the time a call site sees one it is a
  load rather than an LLVM constant — and requiring a literal would refuse
  `mkdir(parents=flag)` for no reason. And EEXIST is detected by asking
  `access` after a failed `mkdir` rather than by reading `errno`, which keeps
  this to calls with an int interface and no libc-internal layout. A failure
  `exist_ok` does not forgive traps: there is no `OSError` to raise, and
  pretending the directory is there would be worse.

  `Path` methods needed their own call target, since `.name`/`.parent` are
  attribute *reads* while these are calls that take keyword arguments. A
  receiver whose tag is only known at runtime dispatches by method name, which
  is safe because `mkdir` and `exists` belong to no other type here and a class
  defining one still wins. Covered by `tests/pathlib_fs.py`, written to be
  idempotent so the native and CPython runs can share one directory.

Found while probing, unrelated to `platformdirs` but hit by the same shapes:
two `def`s of the same name in one module (the `if sys.platform` idiom) collide
in the function map and fail *LLVM verification* — `Global is external, but
doesn't have external or weak linkage` — rather than producing an error naming
the construct. Dead-branch pruning fixes the `platformdirs` case, but the
general collision should be a named error.

## Toolchain & infra

- [x] **Pin the Python bytecode version.** `python_bridge` took the first
  interpreter on PATH; on Windows `python` is 3.14 while the compiler targets
  3.12 opcodes. The extract script now refuses any other version, and a
  mismatch makes the bridge try the *next* candidate rather than fail — on
  Windows `python` is often 3.14 while `python3` is the 3.12 this needs, so
  falling through finds it. Only when every candidate is the wrong version does
  it stop, naming the versions it found.

  Worth doing before more features, not after: the compiler reads 3.12 bytecode
  closely — `PUSH_NULL` as the call marker, bit 0 of `LOAD_GLOBAL`, the method
  bit on `LOAD_ATTR`, the `MAKE_FUNCTION` flag layout, inlined comprehensions,
  `RETURN_GENERATOR` — and 3.13/3.14 renumber and restructure enough of that to
  be *misread* rather than rejected. Supporting them means the opcode variants
  (`POP_ITER`, `LOAD_FAST_BORROW`, `BINARY_OP []`, ...), which is a project;
  refusing them is fifteen lines.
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
