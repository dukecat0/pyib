# CPython compatibility audit

Audited on 2026-10-11 against the official CPython **3.12.3** source distribution,
matching the WSL interpreter and pyib's bytecode frontend. The download is pinned
by SHA-256, includes the entire source tree and upstream LICENSE, and lives in
`tests/.pyib_artifacts/Python-3.12.3`. This cache is deliberately excluded from Git.

- [Official source archive](https://www.python.org/ftp/python/3.12.3/Python-3.12.3.tar.xz)
- [Upstream regression testing documentation](https://docs.python.org/3.12/library/test.html)
- Machine-readable results: [tests/cpython_compatibility_summary.json](tests/cpython_compatibility_summary.json)
- Minimal cases and both native outputs: [tests/cpython_audit/reproductions.json](tests/cpython_audit/reproductions.json)

## What was measured

The source inventory contains **1,090 Python test files** and **27,633 syntactic
test-function definitions**, including tests outside `Lib/test`. Nine files are
invalid-syntax fixtures. Definition counts are not runnable unittest case counts:
inheritance, parameterization, `load_tests`, generated cases and doctests differ.

All **435 main regression-suite entry points** were attempted with strict
bytecode lowering. All 435 were rejected. The most common blockers are imports
of the test framework and missing library modules. Lowering checks never execute
the original suites, and a successful lowering would not count as a test pass.

The isolated probe scan covers every inventoried Python file. It copies complete
eligible method bodies, replaces basic unittest assertions with explicit checks,
and adapts `assertRaises` to `try`/`except`/`else`. Methods requiring setup,
inherited fixtures, decorators, custom assertions, unresolved module globals or
unsupported assertion semantics are excluded rather than approximated.

Each eligible probe runs first under CPython. Only reference probes that finish
successfully and execute at least one check are run through pyib's JIT. A native
pass requires the same stdout, a successful exit and the completed assertion
marker. Compiler diagnostics are retained separately from stdout. Strict mode
prevents unsupported-unit stubs from looking like successful compilation.

The all-corpus scan considered 26,515 method definitions. It executed 1,462
eligible probes against CPython, of which eight could not establish a valid
reference result. The native results are:

| Outcome | Method bodies |
| --- | ---: |
| Native pass | **185** |
| Compilation rejected | 1,214 |
| Named runtime refusal | 18 |
| Behavior mismatch | **31** |
| Process crash | **2** |
| Internal runtime error | **4** |
| Reference blocked | 8 |
| Adapter excluded; behavior unverified | 25,053 |

The passing probes span 28 source files and execute 1,587 recorded basic
assertions. Selected passing areas illustrate the supported subset:

| Upstream area | Passing method bodies |
| --- | ---: |
| Selected pattern-matching cases (`test_patma`) | 38 |
| Regular expressions (`test_re`) | 23 |
| Exception control flow (`test_exception_variations`) | 21 |
| Assignment expressions (`test_named_expressions`) | 21 |
| F-strings (`test_fstring`) | 18 |
| Grammar cases (`test_grammar`) | 9 |
| Closures and scope (`test_scope`) | 7 |
| Dictionary operations, comprehensions and views | 11 |
| Boolean conversions and operations | 5 |

Each row covers specific passing bodies, not the complete feature or module.
For example, structural sequence-pattern opcodes are also a common compilation
blocker, and dictionary views have several behavior mismatches. The summary
contains every passing ID with its upstream line number and assertion count.

Final counts and every passing test ID are recorded in the JSON summary.
Raw inventory, module diagnostics, adapted scripts and probe outputs are saved
under `tests/.pyib_artifacts/cpython/`.

This is an audit of native support, with explicit blocked coverage. It does not
claim that the complete CPython unittest suite ran or that an excluded test
represents unsupported behavior.

## Fixes verified after the initial audit

The first support batch increases native passes from **180 to 185**, with no
previously passing probe lost, and reduces crashing probes from four to two.
The five newly passing upstream bodies are `BuiltinTest.test_repr`,
`TestCase.test_leading_trailing_spaces`, `TestRaise.test_except_reraise`,
`TestRaise.test_invalid_reraise`, and `RangeTest.test_repr`.

- Lists, dictionaries and tuples detect direct and indirect rendering cycles.
  Shared siblings render in full. `str()` and f-strings now use this renderer for
  containers, and range representations include start, stop and optional step.
- Bare `raise` without an active handler raises `RuntimeError` with CPython's
  message. Handlers save and restore the previous exception, including nested
  handlers and calls from their bodies. Bytecode cleanup re-raises its operand
  after restoring the handler state; saved exceptions remain rooted for GC.
- Regression fixtures cover cycles, shared values, range bounds, nested and
  completed handlers, finally cleanup, and catching the same instance twice.
  The minimal cases match CPython in both JIT and executable modes.

Validation: 216 Rust tests and 19 JIT integration tests passed. After the final
lifetime guard, targeted parity checks passed for the three new fixtures,
existing exception fixtures and collector roots, using runtime archive and
bitcode linking with GC stress. The new fixtures also matched in source and
bytecode modes with optimizations disabled. All three existing exception memory
growth shapes stayed within their ceilings through 1.6 million iterations.

This establishes the tested container and handler behaviors. It does not add
arbitrary precision range bounds, general recursion-depth errors, or complete
exception introspection and traceback support.

## Remaining confirmed defects

These smaller cases were checked independently of the assertion adapter. Each
disagrees with CPython in both JIT and executable modes.

| Case | CPython | pyib | Priority |
| --- | --- | --- | --- |
| `re.match(b'a', 'a')` | Raises `TypeError` | Returns a value printed as `0.0` | Preserve bytes/string distinction or refuse the domain |
| `except 42` while handling `ValueError` | Raises `TypeError` | Propagates `ValueError` | Validate exception matcher types |

The stored audit records two crashing probes covering huge right shifts and
negative shift counts. The numeric increment below fixes counts within pyib's
integer payload domain; a full upstream rerun is needed to update those counts.
The historical internal errors include reverse iteration over an empty
dictionary (fixed below), two assignment-expression/comprehension cases, and a
regex codesize case.

The broader probe results also identify dictionary view/set-operation behavior,
generator call handling, closure variables, exception causes, regex substitution
and matching semantics. Inspect the summary's `mismatches` and the detailed probe
records before grouping these into fixes; a failing method can contain several
assertions, and the first failure does not identify every remaining defect.

## Numeric edge support after the audit

- Negative shift counts raise `ValueError` with `negative shift count`, including
  when the operation occurs in a callee or an in-place assignment. Large right
  shifts return `0` or `-1`, and shifting zero by a large positive count returns
  zero. The shared runtime operation avoids unchecked machine shifts and left
  shift wraparound. Noninteger operands receive a named refusal/TypeError.
  The source frontend now lowers ordinary and augmented shifts through this
  same checked IR path, without requiring a Python bytecode subprocess.
- `round(1.6e308, -308)` and its negative counterpart raise `OverflowError`
  with `rounded value too large to represent`. Without `ndigits`, infinities
  raise `OverflowError` and NaN raises `ValueError`; with `ndigits`, those values
  are preserved. Coarse rounding preserves signed zero, and booleans produce
  integer results. Sparse wide integer identities remain supported.
- Integer-producing float rounding and negative-place integer rounding refuse
  results outside the existing arithmetic payload domain. Large nonzero left
  shifts also retain that explicit boundary; arbitrary precision integers and
  integer conversion protocols are not added by this increment.

The regression fixture is `tests/numeric_edges.py`, included in native AOT/JIT,
archive/bitcode, GC stress, and Python-version compatibility checks. The minimal
reproduction report now also includes huge and negative shift counts. The
historical all-corpus counts above are unchanged; focused cases do not establish
a new all-corpus pass count.

Validation: 216 Rust tests, the 19 existing JIT integration tests and the new
source/bytecode shift test passed. Numeric cases matched CPython in executable
and JIT modes with GC stress on 3.12, 3.13, 3.14 and released 3.15.0; focused JIT checks
also passed with both runtime archive and bitcode linking. The 21 named-error
checks and 14 audit-adapter tests passed.

Released 3.15.0 additionally uses `LOAD_COMMON_CONSTANT` for `None`, the empty
string, booleans and `-1`. These resolve through `dis` to ordinary constants in
the internal dialect, preserving their values and tags. Version checks include
explicit constants, implicit `None` returns, assertions and dynamic sequence
arithmetic in executable, JIT and GC stress modes. Dynamic list repetition now
reaches its list branch, and sequence/scalar addition reaches its named refusal;
two extra named-error cases cover both operand orders.

The warning cleanup removes unused compiler paths and metadata, updates LLVM
opaque pointer declarations, and limits test-only ABI helpers to test builds.
Release compilation succeeds with C `-Werror` and Rust `-D warnings`; CI enforces
both flags. All 216 Rust tests, 20 JIT integration tests and 23 named-error
checks pass after this cleanup.

## Dictionary iteration support after the audit

Direct dictionary loops now compare their original key count with the live
count before each step, including the exhaustion check. Insertions and removals
raise `RuntimeError("dictionary changed size during iteration")`; replacing
values and updating existing keys leave the loop valid. Checks use each loop's
own saved bounds, so nested loops, rebinding a name, and bounds saved across
generator suspension work independently. Without exception support, a size
change exits with the same named diagnostic.

Dictionary arguments to iterable builtins materialize insertion-ordered keys
before any list-table access. This fixes `list(reversed({}))` and preserves key
order for lists, tuples, reverse copies, sorting, enumeration and zip, as well
as key-based `sum`, `any` and `all`.

The regression fixture is `tests/dict_iteration_edges.py`, included in the
Python 3.12–3.15 executable/JIT/GC-stress matrix and the archive/bitcode JIT
suite. All 216 Rust tests pass with warnings denied; the 20 existing JIT tests
and two new native/frontend checks pass, as do the 25 named-error checks.
Dictionary cases also match with optimizations disabled in executable, archive
JIT and bitcode JIT modes under GC stress. Two isolated methods from the released
CPython 3.15.0 source, `DictTest.test_mutating_iteration` and
`DictTest.test_reverse_iterator_for_empty_dict`, pass with the audit adapter
(nine assertions total). These focused results do not change the historical
all-corpus counts above. The minimal reproduction report now matches eight of
ten cases in both native modes.

Dictionary views and reverse results still materialize snapshots. This batch
does not add lazy iterator objects or detection of key changes that restore the
original size before the next step. Generator coverage catches the size error
inside the generator; general propagation of exceptions escaping a generator
remains an audit gap.

## What to support next

1. **Correctness within the existing subset.** Fix the crashes and internal
   table errors, then silently wrong values and missing exceptions. Keep the
   minimal reproductions as regression checks. These defects take priority over
   adding more names to the standard-library registry.
2. **An upstream test execution path.** Direct suite execution needs `unittest`,
   `test.support`, their import dependencies, fixtures and discovery semantics.
   An external native assertion runner can expand coverage earlier, but must
   retain original setup, helper and assertion behavior. A missing framework
   import says nothing about individual language operations in that suite.
3. **Value and object protocols.** The probe diagnostics include bytes,
   bytearray, memoryview, builtin type/subclass construction, dynamic type and
   attribute operations, dictionary views, range objects and generator methods.
   Wider integer domains require a numeric representation beyond the current
   f64 payload. Tests combining these features remain blocked until their
   dependencies are implemented or explicitly refused.
4. **Library behavior and breadth.** Add the actually requested members of
   existing modules, then dependencies such as `collections`, `operator`,
   `copy`, `pickle`, `decimal`, `fractions`, `io` and `contextlib`. The JSON
   summary ranks observed import and probe blockers; it is not a complete
   dependency graph because compilation reports its first blocker.
5. **Explicit compatibility boundaries.** Backreferences, lookaround, atomic
   groups and possessive quantifiers exceed the current regex engine's stated
   subset. Implement them only if broader `re` compatibility is intended;
   otherwise keep named refusals. CPython C-API, bytecode introspection,
   `_testcapi`/`_testinternalcapi`, debug-build and platform-resource tests should
   be tracked separately from ordinary Python language parity.

Existing support documented in README.md remains broader than the subset of
tests this adapter can execute. Zero passes in a file with only excluded methods
does not disprove that module's documented support. Passing test IDs establish
the particular covered behaviors, not complete module compatibility.

## Reproduce and extend

On Linux/macOS/WSL:

```bash
make cpython-audit
```

This rebuilds pyib, checks the adapter, downloads/verifies the corpus, audits all
eligible files and reruns the nine minimal cases. It reports gaps without failing
the command. Use a parity gate explicitly:

```bash
python3.12 tests/cpython_compat.py --fail-on-gaps
python3.12 tests/cpython_audit/reproduce.py --fail-on-gaps
```

For a quicker focused scan, pass module suffixes, for example
`--probe-modules bool,dict,range,re --skip-modules`. For inventory alone, use
`--inventory-only`. Both commands overwrite the summary with their own scope,
which is recorded in `settings`; retain a full-run report when comparing changes.

The default uses four workers, a 15-second timeout per process, process-group
cleanup, and a 2 GiB address-space limit on Linux when `prlimit` is available.
Resource-limited reference failures remain unverified. The normal local
`tests/run_compare.py` suite excludes this downloading audit; it runs only when
explicitly invoked. The summary records the Git revision and compiler binary
hash so results can be tied to the compiler actually tested.
