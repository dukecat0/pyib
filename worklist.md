# Worklist

Nine tasks, in dependency order, each standalone: assume the reader has no
context beyond the repository. Supersedes the previous worklist, whose ten tasks
all landed — generation bumps, the widened `attrs` column, the id-cast audit,
the handler-depth translation, the emitter's removal, the column guard, the
stale-id tests, the re-baselined ceilings, and the always-run harnesses.

**Read this first.** Every runtime check that would *raise* is compiled out of a
program that contains no `try`/`except` anywhere. `uses_exceptions`
(`src/compiler/entry.rs:853` and the gates listed at Task 1) is a whole-program
scan, and when it is false the emitter skips the check rather than trapping. The
result is not a missing error message — it is an unchecked read:

```python
xs = []
print(xs.pop())      # CPython: IndexError.  pyib: 3.23875e-319
d = {"a": 1}
print(d["zz"])       # CPython: KeyError.    pyib: 0.0
print("ab"[5])       # CPython: IndexError.  pyib: prints nothing
print(1 // 0)        # CPython: ZeroDivisionError. pyib: inf
```

Add `try:`/`except ValueError: pass` anywhere in any of those files and the same
programs raise correctly, which is how the hole stayed invisible: every test that
exercises a bounds check also uses exceptions. Task 1 closes it, and nothing else
here should start before it does.

How to run things:

```bash
cargo build --release && cargo test --release
python3.12 tests/run_compare.py          # the differential suite, 103 programs
python3.12 tests/memory_growth.py        # the allocation ratchet
make compare-mem                         # CPython vs pyib vs Codon, peak RSS
```

Builds and tests run under WSL on this machine; a native Windows `cargo build`
is broken (`TODO.md:1237`). Run `git` from Windows, not WSL — the checkout is
CRLF and WSL's git reports every line of every file as changed.

---

## P0 — shipped correctness holes

### Task 1: Trap on a failed runtime check when the program models no exceptions — Done

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/exceptions.rs`, `src/compiler/heap_strings.rs`
- Signatures & Types Needed:
```rust
// The gates. Each currently returns early, emitting no check at all:
//   exceptions.rs:906    if !state.uses_exceptions { ... }
//   exceptions.rs:954    if !state.uses_exceptions { ... }
//   exceptions.rs:1013   if state.uses_exceptions && is_division_symbol(&symbol)
//   exceptions.rs:1203   if !state.uses_exceptions { ... }
//   heap_strings.rs:374  if state.uses_exceptions { ... }
//
// The trap already exists and is the right shape -- it writes a line to stderr
// and exits, which is what pyib does for every unrecoverable failure:
pub(crate) fn emit_trap<'ctx>(state: &mut CompilerState<'ctx>, message: &str)
    -> Result<(), String>;
```

**2. Implementation Requirements**
1. At each gate, the `!uses_exceptions` arm must emit the *check* and branch to
   `emit_trap` on failure, rather than emitting nothing. The condition being
   tested does not change — only what happens when it fails.
2. The message must name the failure the way CPython names it, so a user reading
   stderr can map it to the exception they would have seen:
   `pyib: list index out of range`, `pyib: key not found`,
   `pyib: division by zero`, `pyib: string index out of range`.
3. Keep the `uses_exceptions` gate itself. When the program *does* model
   exceptions the existing raise path is correct and must be left alone; this
   task only replaces "do nothing" with "trap".
4. Walk every gate in the list above and check for others:
   `grep -rn 'uses_exceptions' src/compiler/`. Classify each hit as
   *emits a check* (fix it) or *builds machinery* (leave it) — `entry.rs:255`
   and `:560` are the second kind, allocating tables and emitting the exception
   helpers, and must stay conditional.

**3. Constraints & Edge Cases**
- A trap is not an exception and cannot be caught. That is the accepted trade
  and is already documented in `STDLIB.md` — the alternative is compiling the
  whole exception machinery into every program that indexes a list, which is
  what the gate exists to avoid. Trapping is strictly better than reading
  uninitialised memory, which is what happens today.
- `int("notanumber")` already traps without exceptions (`exit=1`), so at least
  one path got this right. Use it as the model for the others.
- Do not "fix" this by forcing `uses_exceptions` on. That compiles the exception
  tables, the landing pads and the class hierarchy into every program, and the
  gate is there because most programs need none of it. Measure the binary size
  before and after if you are tempted.
- The check itself must stay cheap. These are inner-loop operations; a bounds
  test is one compare and a cold branch, which is what it already is on the
  exception path.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
```
Then confirm each shape traps rather than reading, in a program with no
`try`/`except` in it:
```bash
cd /tmp && for p in 'xs=[]
print(xs.pop())' 'd={"a":1}
print(d["zz"])' 'print("ab"[5])' 'print(1//0)'; do
  printf '%s\n' "$p" > t.py
  /path/to/pyib t.py t >/dev/null 2>&1 && ./t; echo "  exit=$?"
done
```
Every one must exit non-zero with a message. Add `tests/unguarded_errors.py`
covering the four shapes — it cannot compare against CPython (which raises where
pyib exits), so assert the *exit code and stderr* from a harness rather than
adding it to the differential glob, or split each shape into its own file that
`run_compare.py` skips. Say which you chose and why in the commit message.

---

### Task 2: Make `repr` escape what CPython escapes — Done

**1. Target Module & Interfaces**
- Target File / Path: `runtime/print.c`
- Signatures & Types Needed:
```c
/* print.c:29 -- the whole of string repr today. It quotes, and does nothing
 * else: no escaping, and no choice of quote character. */
static void print_string_id(double id, int32_t repr) {
    printf(repr ? "'%s'" : "%s", pyib_str_buffer(id));
}
```

**2. Implementation Requirements**
1. Under `repr`, escape as CPython does: `\\` for a backslash, `\n`, `\r`, `\t`,
   and `\xNN` for any other byte below 0x20 or equal to 0x7f. Bytes above 0x7f
   are UTF-8 continuation bytes of characters pyib stores whole — pass them
   through unchanged rather than escaping them, which is what CPython does for
   printable non-ASCII.
2. Choose the quote character the way CPython does: single quotes normally,
   double quotes when the string contains a single quote and no double quote.
   Only the *enclosing* quote character is escaped inside the string.
3. `printf("%s")` stops at the first NUL and pyib's strings are
   `(pointer, length)` with no terminator guarantee for their interior — write
   the bytes with an explicit length loop rather than a format string.
4. Non-repr printing (`print(s)`) is unchanged: it writes the bytes as they are.

**3. Constraints & Edge Cases**
- This is what containers print through. `print(xs)` renders elements with
  repr(), so the bug shows up on every list of strings with a tab or a backslash
  in it — and the *quote* half produces genuinely ambiguous output today:
  ```
  CPython: ['a\nb', 'c\\d', "e'f", 'g"h', 'i\tj']
  pyib:    ['a
  b', 'c\d', 'e'f', 'g"h', 'i^Ij']
  ```
  The third element is the serious one: `'e'f'` cannot be read back.
- `tests/csv_module.py` works around this by swapping newlines for pipes before
  printing, with a comment saying why. Remove the workaround when this lands and
  let the test print the field directly — that is the regression test.
- A `Path` prints as `PosixPath('/a')` under repr and reaches the same helper
  (`print.c:151`). Its inner string needs the same escaping.
- Do not change how a string prints *outside* a container. `print("a\nb")` emits
  a real newline in both, and always has.

**4. Verification**
```bash
cargo build --release && python3.12 tests/run_compare.py
```
Add the five shapes above to a test and diff against CPython:
```bash
printf 'xs = ["a\\nb", "c\\\\d", "e%sf", %sg\\"h%s, "i\\tj"]\nprint(xs)\nprint({"k": xs[0]})\n' "'" "'" "'" > /tmp/r.py
diff <(python3.12 /tmp/r.py) <(/path/to/pyib /tmp/r.py /tmp/r >/dev/null && /tmp/r)
```

---

## P1 — finishing the memory work

`MEMORY.md` is the design document for all three of these and its *Open
questions* section names each one. Read it before starting; every claim in it is
current as of the last commit.

### Task 3: Sweep object rows in the collector — Done

**1. Target Module & Interfaces**
- Target File / Path: `runtime/collect.c`
- Signatures & Types Needed:
```c
/* collect.c:160-169 -- one bitmap per traced table. Objects have no entry,
 * which is exactly what stops them being swept. */
typedef struct {
    uint8_t *lists;
    uint8_t *dicts;
    uint8_t *strings;
    uint8_t *slots;
    uint8_t *exceptions;   /* traced but never swept: no free list */
    /* add: uint8_t *objects; */
} PyibMarks;

/* The object table gained a free list and a generation when it moved into
 * containers.c, so the release side already exists: */
void pyib_object_release(double packed);
```

**2. Implementation Requirements**
1. Add an `objects` bitmap, sized from `pyib_next_object_id`, allocated and
   freed alongside the others.
2. `mark_value`'s `PYIB_TAG_OBJECT` arm (`collect.c:264`) currently marks the
   instance's *slots* and returns. Mark the object row first and return early if
   it was already marked — that is also what makes a cycle through instance
   attributes terminate on the object bitmap rather than relying on the slots
   one.
3. Add an object pass to `sweep`, matching the four already there: skip a row
   whose class is negative (already free), skip a marked row, otherwise
   `pyib_object_release(pyib_id_pack(id, pyib_object_gens[id]))`.
4. Update `MEMORY.md`'s *Instances are traced but not swept* bullet, which exists
   only to record this gap.

**3. Constraints & Edge Cases**
- `pyib_object_release` releases the instance's slots as well as its row, so the
  slots pass must not also release them. Sweeping objects *before* slots means a
  swept instance's storage is already free and its `pyib_slot_counts` is
  negative, which the slots pass skips — check that ordering holds rather than
  assuming it.
- An instance reachable only from a region log must not be swept. `mark_roots`
  already walks the log through `pyib_region_tracked_at`, and a tracked instance
  arrives there tagged `PYIB_TAG_OBJECT`, so this should work — confirm it does
  rather than assuming, because the failure mode is a live instance freed.
- The collector only runs at a safepoint, and a safepoint is only placed at the
  header of a loop in a *module body*. A test that builds instances inside a
  function will never exercise this.
- `PYIB_GC_STRESS=1` collects at every safepoint and is the only way to reach
  this code in the test suite.

**4. Verification**
```bash
cargo build --release && python3.12 tests/run_compare.py
PYIB_GC_STRESS=1 python3.12 tests/run_compare.py
```
`tests/collector_roots.py` keeps a value alive across a module-level loop by
each route the root table lists; add an instance to it. Then measure: a
module-level loop building and dropping instances should stop growing.
```bash
python3.12 tests/memory_growth.py     # object_in_call must stay within 5.0
```

---

### Task 4: Register the three roots that take a program out of collection — Done for `os.environ` and argparse; the generator frame is deferred

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/entry.rs`, `runtime/collect.c`, `src/runtime_api.rs`
- Signatures & Types Needed:
```rust
// entry.rs:853 -- any one of these and the program gets no safepoint at all,
// so nothing in it is ever collected:
collector_safe: !uses_generators && !uses_environ && !uses_argparse_anywhere,
```
```c
/* The pattern to follow -- the exception tables were exactly this problem and
 * are registered from `main` before any module body runs: */
void pyib_gc_register_exceptions(double *const *messages, double *const *args,
                                 const int32_t *const *causes, const int32_t *next_id,
                                 const int32_t *in_flight, const int32_t *current);
```

**2. Implementation Requirements**
1. Take them one at a time, cheapest first, and land each separately.
   - **`os.environ`** is a dict in a module-internal global (`pyib_env_dict`).
     Registering that one id as a root is the whole fix.
   - **An argparser** holds its strings in a compile-time registry; the ids it
     names are permanently live, so register them the way the interned string
     constants are — as a range the sweep refuses rather than as a traced root.
   - **A generator's frame** is two heap buffers the generated module owns
     (`pyib_gen_values`, `pyib_gen_tags`) with a per-generator stack pointer.
     Tracing it means walking the live frames' value/tag pairs, which is the
     same shape `mark_roots` already walks for the module globals.
2. Each one removes a term from `collector_safe`. When all three are gone,
   delete the field and the scan that computes it.
3. Update the *Three features are not collected* bullet in `MEMORY.md` as each
   lands, rather than at the end.

**3. Constraints & Edge Cases**
- The generator frame is the one with a real hazard: a suspended generator's
  operand stack holds values above its stack pointer that are *dead* but not
  cleared, so tracing the whole buffer would mark garbage as live. That is safe
  (it leaks) but defeats the point; trace up to `pyib_gen_sp[id]` and say in a
  comment that the tail is deliberately not traced.
- A generator that has finished (`pyib_gen_done`) has a frame that must not be
  traced at all.
- Do these in order and stop if the generator one gets hard. `os.environ` and
  argparse are small and each independently un-blocks whole programs; the
  generator case is worth its own worklist entry if it grows.

  *Status: `os.environ` (a root registered by pointer to its dict index) and
  argparse (names were already interned constants) are done and removed from
  `collector_safe`. The generator frame is deferred: it is two buffers sized per
  generator kind and holding a mix of tagged values and raw iterator state, with
  `pyib_gen_sp` written once and never maintained and no per-generator "finished"
  flag — tracing it is a design change, not a registration call. See the
  updated bullet in MEMORY.md.*

**4. Verification**
```bash
cargo build --release && python3.12 tests/run_compare.py
PYIB_GC_STRESS=1 python3.12 tests/run_compare.py
```
For each feature, confirm a program using it now gets a safepoint:
```bash
./target/release/pyib tests/os_environ.py /tmp/oe >/dev/null 2>&1
grep -c '@pyib_gc_safepoint' /tmp/oe.ll     # must be > 0
```

---

### Task 5: Widen the interprocedural reclamation — Done

**1. Target Module & Interfaces**
- Target File / Path: `src/ir/escape.rs`, `src/ir/program.rs`
- Signatures & Types Needed:
```rust
// escape.rs:257 -- today the returned value has to *be* the allocation, so
// `return Point(x, y)` qualifies and `p = Point(x, y); return p` does not.
pub fn returns_fresh(func: &Func, tags: &TagInfo, receivers: &Receivers) -> bool;

// program.rs:133 -- methods only, keyed by bare name. A `CallStatic` target is
// not summarised at all, so `p = make_point()` in a loop reclaims nothing.
fn fresh_returns(program: &Program) -> BTreeSet<String>;
```

**2. Implementation Requirements**
1. Let `returns_fresh` see through one level of local indirection: if the
   returned value is a `LoadLocal` of a slot whose every stored value is a fresh
   allocation, and the slot is not a parameter, the function still returns
   something fresh. `rebind_reclaimable_locals` already computes almost this
   predicate for its own locals — factor the shared half out rather than writing
   it twice.
2. Extend the summary to `CallStatic`. The obstacle is naming: `CallStatic::func`
   may be bare or already qualified (`m:helper`), and resolving it needs the
   *calling* unit's module, where `Receivers` sidesteps this by keying on a bare
   method name. Resolve it the way codegen does (`resolve_ir_name`) and key the
   set by the resolved unit name.
3. Measure the hit rate over `tests/` before and after, and put the numbers in
   the commit message: how many locals qualify, and how many did before.

**3. Constraints & Edge Cases**
- The two guards in `rebind_reclaimable_locals` are what make this sound, and
  widening the summary does not widen them: a value is still only reclaimable if
  the slot is its only name. `tests/object_rebind.py` has eight shapes that each
  make a second name by a different route, of which exactly three are reclaimed
  and five refused. Re-run it and confirm the same five are still refused — if a
  refusal turns into a reclamation, that is the bug this task can cause.
- `tests/object_rebind_retained_init.py` covers the `__init__`-keeps-`self`
  guard, which is the one whose failure is a segfault rather than a wrong
  answer.
- One owner per value: anything a reclaimed local owns is removed from the
  region's temporaries, or the second release lands on a row already handed to
  something else. `frame_region` does this today; keep it exact.
- The conservative direction is refusing. A local that no longer qualifies leaks
  exactly as it did before this feature existed.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
python3.12 tests/memory_growth.py
```
Then confirm the new shapes actually reclaim, by checking the release is emitted
in the function you expect rather than trusting the output:
```bash
PYIB_NO_OPT=1 ./target/release/pyib tests/object_rebind.py /tmp/orb >/dev/null 2>&1
awk '/^define /{fn=$0} /@pyib_release_value/{print fn}' /tmp/orb.ll | sed 's/define.*@//;s/(.*//' | sort | uniq -c
```

---

## P2 — the gaps the `csv` work exposed

### Task 6: Keyword arguments for builtin and stdlib calls — Done

**1. Target Module & Interfaces**
- Target File / Path: `src/ir/lower.rs`, `src/compiler/stdlib.rs`
- Signatures & Types Needed:
```rust
// lower.rs -- `CallStdlib` is the one call shape that drops `kwnames` on the
// floor. It is refused rather than mis-lowered, which is why this is a missing
// feature and not a bug:
//   "keyword arguments are only supported on user functions, classes and methods"
Inst::CallStdlib { dst, member, args, tag }   // + kwnames: Vec<String>

// stdlib.rs:35 -- an emitter receives positional arguments only:
pub(crate) type StdlibCallEmitter = for<'ctx> fn(
    &mut CompilerState<'ctx>, &mut UnitState<'ctx>,
    &PyInstruction, &[StackValueInfo<'ctx>],
) -> Result<RuntimeValue<'ctx>, String>;
```

**2. Implementation Requirements**
1. Carry `kwnames` on `CallStdlib` and pass them to the emitter, the way
   `emit_path_method` already receives `names` and `Path.mkdir` parses them by
   hand.
2. Declare the accepted keywords per member in the registry so arity and name
   checking stay in one place rather than in each emitter. An unknown keyword
   must remain a compile error naming the keyword and the function.
3. User functions, classes and methods already support keyword *and* default
   arguments — this is builtins only. Do not touch the working path.

**3. Constraints & Edge Cases**
- This unblocks the things `csv` had to leave out: `csv.reader(f,
  delimiter=';')`, `csv.writer(f, quoting=csv.QUOTE_ALL)`, and
  `Path.open(mode="w")`. The `csv` runtime already takes the delimiter and quote
  character as arguments (`runtime/csv.c`) precisely so that this task changes
  no C.
- A keyword whose value is not a compile-time constant has to be refused for
  anything that decides a *tag* — `Path.open`'s mode is the example, and
  `src/ir/tags.rs`'s `open_result` reads it as a literal.
- Do not silently accept and ignore a keyword. The current refusal is the honest
  behaviour and the reason `csv` could leave `fmtparams` out safely; a
  half-implementation that drops one is worse than no implementation.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
```
Extend `tests/csv_module.py` with a non-comma delimiter written and read back,
and confirm an unknown keyword still refuses with a message naming it.

---

### Task 7: A builtin `open()` — Done

**1. Target Module & Interfaces**
- Target File / Path: `src/ir/builtins.rs`, `src/compiler/calls.rs`
- Signatures & Types Needed:
```rust
// `open` is a Path *method* today (builtins.rs, the PATH table). As a bare
// name it is not a builtin at all, and the error says so unhelpfully:
//   "'open' has no module-global storage"
//
// The two emitters already exist and are what this should reach:
pub(crate) fn emit_path_open<'ctx>(...) -> Result<RuntimeValue<'ctx>, String>;
pub(crate) fn emit_path_open_write<'ctx>(
    state: &mut CompilerState<'ctx>, path: RuntimeValue<'ctx>, append: bool,
) -> Result<RuntimeValue<'ctx>, String>;
```

**2. Implementation Requirements**
1. Add `open` as a builtin taking a path (a string or a `Path`) and an optional
   literal mode, dispatching to the same two emitters `Path.open` uses. The mode
   classification is `ir::builtins::open_mode`, already shared between the
   lattice and codegen.
2. The result tag depends on the mode, exactly as `Path.open`'s does — see
   `open_result` in `src/ir/tags.rs`, which will need the same treatment for a
   builtin call.
3. Until Task 6 lands, `newline=`, `encoding=` and `buffering=` are keyword
   arguments and therefore already a compile error. Say so in the refusal rather
   than letting the generic keyword message stand, since `open(p, "w",
   newline="")` is the single most common way this is written.

**3. Constraints & Edge Cases**
- `open()` is the idiomatic form in nearly all `csv` code, which is the reason
  this is worth doing at all — `Path("x.csv").open("w")` works today and is the
  documented way.
- Do not model file *objects* differently from the two tags that exist.
  `TAG_FILE` is a snapshot of the contents; `TAG_WFILE` is a live handle. A
  builtin `open` returns one of those two and nothing new.

**4. Verification**
```bash
cargo build --release && python3.12 tests/run_compare.py
```
Add a case to `tests/file_writing.py` using the builtin rather than the method,
and confirm both forms produce the same file.

---

### Task 8: Translate newlines when reading a file in text mode — Done

**1. Target Module & Interfaces**
- Target File / Path: `src/compiler/pathlib_builtins.rs`, `runtime/files.c`
- Signatures & Types Needed:
```c
/* Reading opens "rb" and hands the bytes back untouched. CPython's text mode
 * turns \r\n into \n on the way in, which is universal-newline mode. */
```

**2. Implementation Requirements**
1. A file opened in text mode (no `b` in the mode) must have `\r\n` and a bare
   `\r` translated to `\n` as it is read. A file opened `"rb"` must not.
2. The translation belongs in the runtime, beside the read, not in the emitter.
3. Writing is already correct and must not change: pyib opens `"wb"` and writes
   the bytes given, which is what CPython does under `newline=""` and what a
   `csv` writer needs.

**3. Constraints & Edge Cases**
- This is a real divergence today and is documented in `STDLIB.md` under
  *Constraints worth knowing*: a `csv` round trip through `csv.reader` agrees
  with CPython, but comparing a written file's raw bytes does not, because
  CPython's reader translated the `\r\n` a csv writer emits.
- `tests/csv_module.py` avoids raw-byte comparison for exactly this reason, with
  a comment saying so. When this lands, those assertions can compare bytes
  directly — which is the regression test.
- `tests/file_reading.py` reads `/etc/hostname` and compares against a stripped
  copy of itself; check it still passes on a file with no CRLF in it.
- pyib has no `newline=` keyword until Task 6, so text mode is the only mode
  reachable without one. Do not invent a way to spell `newline=""`.

**4. Verification**
```bash
cargo build --release && python3.12 tests/run_compare.py
```
Write a file containing `\r\n` with pyib, read it back with both pyib and
CPython, and confirm the two agree — which they do not today.

---

## P3 — the largest missing capability

### Task 9: Calling a function held as a value — Done

**1. Target Module & Interfaces**
- Target File / Path: `src/ir/lower.rs`, `src/ir/tags.rs`, `src/ir/builtins.rs`,
  `src/compiler/types.rs`, `src/compiler/ir_codegen.rs`, `runtime/pyib_rt.h`
- Signatures & Types Needed:
```rust
// lower.rs:411 -- the refusal. A function is resolved by *name* at its call
// site, so binding one to anything is unrepresentable:
//   "function 'work' is used as a value, which needs an indirect call"
//
// types.rs:56 -- `MakeFunction` consumes a `Const::CodeObject` and produces a
// placeholder number. That placeholder is what has to become a real value.
Inst::MakeFunction { dst: ValueId, code: ValueId }

// The precedent to copy, in every particular. A class held as a value is
// `TAG_CLASS` carrying the class id, and `CallValue` dispatches it through a
// runtime switch over this program's classes:
pub(crate) fn emit_instantiate_dynamic<'ctx>(   // objects.rs:361
    state: &mut CompilerState<'ctx>, unit: &mut UnitState<'ctx>,
    instruction: &PyInstruction, callee: StackValueInfo<'ctx>,
    args: &[StackValueInfo<'ctx>], kw_names: Option<&[String]>,
) -> Result<(), String>;
```

**2. Implementation Requirements**
1. Add `TAG_FUNCTION` / `Tag::Function`, carrying a compile-time function index
   the way `TAG_CLASS` carries a class index. `STDLIB.md`'s *Returning something
   that is not a value* section lists every file a new tag touches and which one
   fails silently — read it first; `lattice_tag` is the one the compiler does
   not catch.
2. `MakeFunction` produces that value instead of a placeholder, and the lattice
   settles its `dst` as `Tag::Function`.
3. `CallValue` gains a `Tag::Function` arm: a switch over the program's
   functions in index order, each case a *direct* call to that function, with a
   trap on the default. Mirror `emit_instantiate_dynamic` — it sorts candidates
   by id so the cases are stable, which is what keeps the emitted module
   deterministic.
4. Delete the `Callee::Static` arm of the refusal at `lower.rs:411`. Leave the
   others: a builtin or `range` used as a value is a different feature and
   should keep refusing with its own message.
5. A call whose argument count does not match the chosen function must trap with
   a message naming the function and both counts. That check is per switch case,
   because each case knows its own arity.

**3. Constraints & Edge Cases**
- **A switch, not a function pointer.** pyib passes each parameter as a
  `(double, i32)` pair, so functions of different arities have different LLVM
  signatures and there is no one type to point at. The switch also keeps every
  call *direct*, which is what lets the inliner keep working — a pointer call
  would defeat it at every indirect site. This is the same reason
  `emit_instantiate_dynamic` is a switch.
- **The corpus has zero coverage.** No program under `tests/` reaches this
  refusal today — I checked every `tests/*.py` and `tests/*/main.py` by grepping
  their `PYIB_EMIT_IR` reports. So `DESIGN.md:2424`'s table claiming *"the
  callee is a value, which needs an indirect call — 5 units"* is stale; re-derive
  the number and fix the table. It also means the differential suite will not
  tell you this works: the tests are the deliverable, not an afterthought.
- **A function value is not heap-allocated.** Its payload is a compile-time
  index, so `Tag::Function` must *not* join `on_the_heap` in
  `src/ir/escape.rs` — a region would otherwise try to release it as if it were
  a table row.
- **Specialisation.** `specialize.rs` compiles argument-tag-specialised copies of
  a function. An indirect call does not know its argument tags at the call site,
  so the switch must reach the general version. If a function exists *only* as a
  specialisation, that is the case to find before writing the switch, not after.
- **A generator function used as a value is out of scope.** `MakeGenerator` is a
  separate instruction and calling one builds a frame rather than running a body;
  keep refusing it and say so in the message.
- **A bound method (`obj.method` as a value) is also out of scope.** It needs a
  receiver carried beside the function index, which is a second payload and
  therefore a second design. Keep refusing it.
- This is the prerequisite for any threading API — `Thread(target=worker)` has
  no representation without it — but do not build toward that here, and do not
  read it as threading becoming close. The runtime has 60 mutable process-global
  variables and no locks or thread-local storage at all (`DESIGN.md:644` records
  that as a deliberate choice), the region log is a single global array whose
  `enter`/`exit` pair assumes one stack of frames, and the collector's whole
  argument for needing no shadow stack is that no user frame is live at a
  safepoint. A callable value is the first of many prerequisites, not the last.

**4. Verification**
```bash
cargo build --release && cargo test --release && python3.12 tests/run_compare.py
```
Write `tests/function_values.py` covering, at minimum: a function bound to a
local and called; passed as an argument and called by the callee; returned from
a function and called; stored in a list and called out of it; the same name
rebound to a second function between calls; and a recursive function reached
indirectly. Each must match CPython.

Then confirm the refusal is gone but still reachable for the shapes that keep
it:
```bash
printf 'def w():\n    return 1\nf = w\nprint(f())\n' > /tmp/fv.py
./target/release/pyib /tmp/fv.py /tmp/fv && /tmp/fv        # must print 1
printf 'f = len\nprint(f([1,2]))\n' > /tmp/fb.py
./target/release/pyib /tmp/fb.py /tmp/fb 2>&1 | tail -1    # must still refuse
```
And confirm the wrong-arity trap fires rather than reading a garbage frame:
```bash
printf 'def w(a):\n    return a\nf = w\nprint(f())\n' > /tmp/fa.py
./target/release/pyib /tmp/fa.py /tmp/fa >/dev/null 2>&1 && /tmp/fa; echo "exit=$?"
```

---

## P4 — smaller language items

Open items in `TODO.md`. None blocks anything above. Two entries from the
previous worklist's table are gone because they landed: the list methods
(`insert`, `remove`, `clear`, `extend`, `pop(index)`) all work, and keyword and
default arguments work for user functions — it is builtins that lack them, which
is Task 6.

| item | `TODO.md` |
|---|---|
| Runtime error messages — type guards and unsupported paths | `:59` |
| Slice assignment (`STORE_SLICE`) — still refused at compile time | `:401` |
| Fix or document the Windows build (`llvm-sys` under MSVC) | `:1237` |
| Differential fuzzing — generate small random programs | `:1255` |

The `csv` module has its own list of what it deliberately does not model, at the
top of `src/compiler/csv_builtins.rs`: `Sniffer`, `register_dialect`,
`get_dialect`, `list_dialects`, `csv.Error`, `field_size_limit`, and a lazy
`reader`. Each needs something pyib does not have yet — a catchable exception, a
dialect object, or a generator whose frame is a parser's state — so none is a
`csv` task, and each should be reconsidered when its blocker lands rather than
attempted now.

---

## Sequencing

```
Task 1 ──> Task 2                      (independent of everything below)

Task 3 ──> Task 4                      (MEMORY.md's remaining edges)
Task 5                                  (independent of 3 and 4)

Task 6 ─┬─> Task 7
        └─> Task 8

Task 9                                  (independent; the biggest of the nine)
```

- **Task 1 first, alone.** It is the only item here that is a memory-safety hole
  in shipped behaviour, and every other task's verification runs the suite that
  the hole hides in.
- Task 2 next, while `print.c` is fresh, and because two tests currently work
  around it.
- Tasks 3 and 4 are one subject and share `collect.c`; do 3 first, since 4's
  verification wants a collector that sweeps everything else.
- Task 5 touches only the escape analysis and can go at any point, but its
  verification is the memory ratchet, so it wants Task 3 landed if both are in
  flight.
- **Task 6 gates 7 and 8 in practice**, not in code: both are reachable without
  it, and both are half-features until keyword arguments exist. `open(p, "w")`
  without `newline=` and text-mode reading without `newline=""` each leave the
  obvious next question unanswerable.
- **Task 9 depends on nothing and nothing here depends on it**, which is why it
  is last rather than first. It is also the largest, and the only one whose
  tests do not exist yet in any form — budget for writing the corpus, not just
  the feature. Take it when there is room for a whole task rather than slotting
  it between two others.
