# pyib design, support and roadmap

This is the maintained project reference: architecture, runtime ownership,
library support, contributor procedures, verification, open work and dated
measurements. [README.md](README.md) contains installation and quick-start
commands. The [LC-3 example guide](examples/lc3/README.md) stays with that workload.
The [documentation index](docs/README.md) also links the canonical language/package
support notes, separate benchmark records, and test/benchmark directory guides.

Consolidated on 2026-10-15. Repeated plans and implementation diaries have been
replaced by the current contracts below and one [open roadmap](#roadmap).
Detailed chronological experiments remain in Git history. Dated measurements
describe their recorded machine and compiler, rather than the current checkout.
Generated benchmark artifacts are usually ignored by Git and may need reproducing.

- [Product and compatibility contract](#product-and-compatibility-contract)
- [Compiler and backend](#current-compilerbackend-boundary)
- [Memory and ownership](#memory)
- [Adding standard-library support](#standard-library)
- [C API compatibility](#c-api-compatibility)
- [Native NumPy](#numpy)
- [Tcl and Tkinter](#tkinter)
- [Enums](#enums)
- [Complex values](#complex-values)
- [Performance engineering](#performance)
- [CPython compatibility audit](#compatibility-audit)
- [Verification](#verification)
- [Open roadmap](#roadmap)
- [Historical measurements](#historical-measurements)

## Product and compatibility contract

pyib compiles a restricted Python subset to native executables or native code
run through LLVM ORC LLJIT. Native programs use a C runtime and pyib's object
model; they do not embed the CPython interpreter. The opt-in
[C API compatibility layer](#c-api-compatibility) implements a source-compatible
subset for rebuilt, statically linked extensions. Existing CPython binaries
cannot be linked as ordinary pyib modules.
The supported surface is defined by behavior, not just by registered names.

Preserve these rules when extending it:

1. Match CPython within the supported domain. Refuse unsupported constructs or
   domains by name rather than fabricating plausible values.
2. Distinguish compilation rejection, terminating runtime refusal and catchable
   Python exceptions. A trap is not an implementation of a catchable exception.
3. Keep unsupported-unit stubs visible. Use `PYIB_STRICT=1` for native coverage
   checks so a deferred stub cannot masquerade as successful compilation.
4. Generated programs should not acquire optional library dependencies that
   they do not use. Verify the resulting executable's link dependencies.
5. Optimization proofs fail closed: an unknown type, escape, mutation, caller
   or identity observation keeps the generic path.

Values retain the `(f64 payload, i32 tag)` ABI. Exact i64/f64 literals preserve
their legacy inline `INT` representation, including sparse wide values. Other
integer literals travel as validated canonical decimal strings and become
immutable, generation-checked heap handles with internal tag `BIGINT=35`.
Both identify as Python `int`; a handle is never a raw numeric double.

Scalar integer `+`, `-` and `*` share checked i64 overflow/range lowering and
fall back, with the original evaluated tagged operands, to the vendored
LibTomMath backend. Results within `±(2**53-1)` are inline; other results
promote. Potentially promoting SSA/return facts are `Integer` -- an int of
either representation, joined from `Int` and `BigInt` -- never raw-f64-safe
`Number`. Whole-function i64 variants still exclude `Bin`; a native i64 *loop*
region (`int_loops`) admits `+`, `-`, `*`, `//` and `%` because it can
replay: an out-of-range result or a zero divisor sets a flag, and the loop's
exit runs the whole loop again on the tagged path, which promotes or raises
(findings 46 and 47).
`Integer` rules out every non-integer runtime tag, so chained arithmetic keeps
the checked scalar lowering instead of the generic sequence/float dispatch;
consumers still read the runtime tag, and escape analysis treats each such
result as a possible BigInt allocation.
Literal construction and arithmetic participate in allocation/root analysis;
the collector marks/sweeps BigInt leaves, regions release owned rows, and
allocation debt never collects before generated root spills. Module startup
resets the table and normal main teardown frees remaining limbs for JIT unload.
LibTomMath's pinned subset/configuration is shared by archive and bitcode builds.

Integer `//`, `%` and `divmod` also use original tagged integer operands, with
one exact division followed by Python floor/remainder-sign correction. Scalar
`//` and `%` on two inline integers within `±(2**53-1)` do that division in
i64 inline (`sdiv`/`srem` plus the sign correction); the bound keeps the result
inline and `i64::MIN // -1` unreachable, so only heap or wider legacy operands
call LibTomMath. `divmod` always takes the native helper. Each
output normalizes independently; the compiler checks divisor value (not a heap
handle's numeric bits) and emits catchable zero-division errors before the C
domain guard. A fresh `divmod` tuple owns its fresh heap elements only when the
existing container-read/element-escape proof permits deep region release.

The existing conservative nested-function GC policy still limits reclamation
when arithmetic operands have unsettled types: discarded BigInt temporaries
can remain until a later permitted collection or module teardown. Region
rollback is bounded for the proven integer-family path tested by
`tests/bigint/check_promotion_memory.py`; that result is not a claim of bounded
temporary memory for every dynamically typed call profile.

Printing, storage, truth, int type identity, negation, equality and integer
`sum` accumulation understand heap integers. Remaining arithmetic, ordering,
hash/key integration, conversions and mixed-float operations are staged work
and explicitly refuse heap operands. `int(float)` and stored NumPy int64 scalar
extraction retain their documented legacy boundaries; this increment does not
claim full Python integer semantics. See [exact scope](docs/python-support.md#staged-arbitrary-precision-integers).

The frontend accepts supported programs using CPython 3.12–3.15 bytecode;
the native stdlib's compatibility baseline remains CPython 3.12. A newer
bytecode interpreter does not imply support for every new language or library
feature. See the fixtures and [audit](#compatibility-audit) for measured scope.

## Current compiler/backend boundary

```text
Rust source parser / normalized Python bytecode
                    ↓
         shared ir::Program + analyses
                    ↓
     LLVM module → verification + optimization
                    ↓
       backend::Compiled(module, linkage, report)
                 ↙                  ↘
          ORC owns module       write .ll + link requirements
                 ↓                    ↓
             JIT runs          aot::LinkPlan → clang
                                      ↓
                                  executable
```

`backend::CompilationContext` owns the LLVM context; `backend::Compiled`
borrows it until emission or transfer. ORC keeps the shared context and owns
generated code through execution. RAII releases unsubmitted modules and error
paths. AOT releases LLVM before spawning clang. Runtime linkage is chosen once
and travels with the compiled artifact.

The AOT boundary extracts optional Tcl/Tk and readline requirements from the
final module's function and global symbols, not from string searches over
serialized IR.
It recognizes both archive runtime entry points and native-library calls left
after bitcode inlining, including readline's history APIs and native globals;
printed symbol names do not add library dependencies.
Readline's exact-name inventory is conservatively tokenized from the embedded
adapter, including adapter-local and comment identifiers; it is not a C parser.
Only actual LLVM symbol names are queried, never initializer string contents or
suffixes of generated user-function names.
`src/aot.rs` resolves toolchain, SDK and optional-library flags once per build.
The immutable link plan is reused for PGO training and final linking, retaining
the opt-in policy, GUI exclusion, timeout and ordinary-build fallback. LLVM is
still released before clang starts, and the `.ll` output remains available.

Embedded runtime bitcode is parsed directly from static bytes. Native archives
need a filesystem path for clang or ORC's archive loader. Archive JIT is the
startup-oriented default; `PYIB_JIT_BITCODE=1` enables whole-runtime optimization,
and `PYIB_NO_BITCODE=1` forces the archive. Bitcode can improve execution while
losing total launch time. See [benchmark methodology](#performance).

The numeric sort specialization is a deliberately narrow native boundary.
`runtime/sort.c` validates scalar representations, while `sort_simd.cpp` contains
baseline-safe CPU/OS dispatch and per-target Highway kernels. These kernels do
not enter runtime bitcode, so its target-attribute cleanup cannot erase ISA
boundaries. Bitcode AOT adds the native archive only when the optimized module
still references the exact private helper symbols. JIT binds explicit addresses
for those two table-free helpers; every generated runtime table remains owned
by its program. Native thread-local RNG state stays in the host rather than
requiring ORC to load TLS relocations from a C++ object. General `pyib_*` process
lookup is still forbidden. The vendored pin/license live in `third_party/highway`.

### Frontends

JIT tries the Rust source frontend and falls back for the whole program when
syntax or imports exceed its subset. Executable mode defaults to bytecode.
`PYIB_FRONTEND=bytecode` forces bytecode; `source` requests source with fallback
diagnostics; `source-only` refuses rather than falling back. Bytecode discovery
honors an explicit `PYIB_PYTHON`; both frontends normalize to the same IR.
Frontend syntax coverage is checked by `tests/source_frontend.py` and the
versioned compatibility harnesses, rather than inferred from parser support.

The October 16, 2026 source-only audit compiled **195 of 205** single-file
programs, up from **180** in the preceding audit and **129** before the source
expansion: **15 fewer refusals in this pass, 66 overall**, with no previously
supported program lost. The audit's existing 205-file
denominator includes several harness scripts, so this is a corpus coverage
measure, not a percentage of Python syntax implemented. All 195 compiled
programs matched CPython's output and exit status.

The native stack lowerer now handles list, set and dict comprehensions (nested
loops, filters and private target bindings), f-strings with literal format specs,
ordinary generator functions, `yield` and `yield from`, lazy generator expressions
with captured locals, and function-level `global` declarations. It also handles
complex literals, `*args` and `**kwargs` parameters, starred calls and displays,
starred assignment, defaults evaluated at definition time, supported method
decorators (`property`, `staticmethod`, `classmethod`, `abstractmethod`),
zero-argument `super()` calls, file `with` blocks, `try`/`except`/`else`/`finally`,
handler returns and exception chaining. Nested functions, captured lambdas,
`nonlocal` writes, function decorators, ordinary slice assignment, assignment
expressions outside comprehensions, class method aliases, enum `auto()` members,
and bounded scalar constant tuple repetition are also supported. Comprehension iterables and dictionary keys
retain Python's evaluation order. Private slots preserve surrounding names even when evaluation
raises. Shared fixes keep nested containers alive across loop boundaries,
retain set elements, apply sign-aware numeric zero padding, and preserve generator
return arguments when `next()` raises `StopIteration`. Complex formatting also
preserves signed zero and uses CPython's sign convention for imaginary NaNs.

File context managers close in reverse order on normal completion, exceptions,
returns and loop exits, including exceptions while evaluating a later manager.
Protected instruction ranges exclude cleanup that exits their scope, so an error
raised by `finally` is not sent through the same cleanup twice. A return, break
or continue in `finally` can override the pending exit. Handler returns and loop
exits restore the enclosing exception state. Yield inside `with` remains a named
source refusal, and the existing file API's restrictions still apply. `except*`
is also unsupported. Generator expressions evaluate their outermost iterable
at creation and their bodies on demand. Captures share cells, so writes before
or between resumes remain visible. Hidden generator parameters retain those cells
in the heap frame rather than relying on the current-closure call global.
The normalized `SOURCE_MAKE_GENERATOR` operation builds the existing generator
IR with these explicit frame arguments. Shared fixes retain an escaping
iterator's source and captured values returned by closure calls, and materialize
generators whose types are known only at runtime.

Keyword-only parameters (`def zeros(*size, dtype=None)`) lower the way CPython
compiles them: the names follow the positional parameters in `varnames`, and
their defaults become the `MAKE_FUNCTION` keyword-defaults map, so the binder
sees the same signature from either frontend. A method's keyword-only defaults
are evaluated in the module body before its class, into
`$pyib$method_default$N` globals, as the bytecode bridge does; a default that
reads a name bound in the class body, and keyword-only defaults on nested
functions, are refused. Starred calls with keywords and `**mapping` calls emit
`CALL_FUNCTION_EX` over a merged dict (`BUILD_MAP` and `DICT_MERGE`). A star
call into a static callee whose signature is not a bare `*args` binds through
the `"*"` and `"**"` markers at run time, so a missing keyword-only argument or
a value given twice is CPython's TypeError when the call runs. The same
mistake in a plain call is still a compile-time diagnostic.

Constant tuple repetition expands at most 1,024 scalar elements; empty tuples
are handled without iterating the repeat count. Runtime tuple repetition keeps
the shared backend's named refusal. Nested functions and lambdas require scalar
constant defaults because defaults are currently stored per code unit. A closure
with defaults remains a shared-backend refusal. Nested generator functions with
free variables, captures of eager-comprehension target bindings, assignment
expressions inside comprehensions, and actual stepped slice assignment also
remain named refusals. Repeated nested definitions receive distinct code units
so function values saved before rebinding still call their original bodies.

The remaining first refusal per program gives this worklist. A program can
contain more than one missing feature, so removing a blocker may reveal another.

| First blocker | Programs |
| --- | ---: |
| Nested, async or decorated functions | 3 |
| Generator expressions capturing enclosing locals | 2 |
| Bytes literals | 2 |
| Nested/decorated classes | 1 |
| Assignment expressions | 1 |
| Stepped slice assignment in the shared backend | 1 |
| **Total refused** | **10** |

Run `python3.12 tests/source_frontend.py --json /tmp/source-coverage.json` to
record compiled programs, placed refusal reasons and any output mismatches.
`tests/fuzz_source_frontend.py` checks AOT and JIT against CPython with the
bytecode helper disabled for source-only runs, plus named refusals for remaining
unsupported forms. It also checks shared formatting and generator fixes through
the bytecode frontend. Computed format specs, `!a`, and zero padding combined
with digit grouping remain explicit refusals.

### The IR and analysis contracts

`src/ir/` represents explicit control flow with block parameters and terminators.
Values crossing blocks must be passed explicitly; handler transfers also obey
definition-before-use. The verifier runs after transformations, including
generator lowering and scalarization. `ir::Program` finalizes whole-program
facts before codegen and publishes convergence/cap status.

Tag and ownership analysis includes global tags, parameter and return element
facts, tuple-position facts, callable targets, attribute facts keyed by name,
and mutation summaries. Unknown or externally reachable callers invalidate
closed-world assumptions. Iteration exhaustion widens/discards proofs; joining
stale speculative results can incorrectly freeze `Top` or claim an unsound type.
Diagnostics and emitted code consume the same finalized facts.

Codegen prepares its program-wide range-producer census once per finalized
`Program`, then borrows it and the existing per-unit origins throughout emission.
`CodegenFacts` belongs to one compile attempt and is rebuilt on module-pruning
retries; it does not cache evolving type facts or change range-row proofs.
`PYIB_TIMINGS=1` reports this preparation under `codegen_facts`.

Escape analysis uses an invocation-local structural context borrowing the same
immutable function. Alias classes are prepared once; loop bodies and local
liveness are initialized lazily and reused for allocation-site and deep-owned
element queries. Per-value carrier propagation and escape verdicts remain
separate, including receiver-exempt and exception-seeding modes. Nested-loop
ordering and header read-before-overwrite rules are unchanged. Work-count tests
guard against rebuilding structural facts for every candidate.

Unknown callable values branch on their runtime tag once. Plain functions and
closures prepare a function index, then join through an LLVM phi into one shared
function-index dispatch. Only the closure arm installs captured cells. Argument
binding, wrong-arity traps, class/object/NumPy branches and caller-side exception
propagation use the existing implementations; LLVM verification checks the join.

For a proved plain function, finalized callable identities can instead select a
direct call or a switch over only the known targets. Every qualified target must
have a function index; an unknown/empty/incomplete set keeps the generic switch.
Parameter target sets require a function referenced only by statically enumerated
calls: escaped or forwarded wrappers cannot publish a partial caller census.
Exceptional edges discard normal-exit local callable identities, since an earlier
instruction may have raised before a rebinding. Argument binding and runtime
arity traps remain shared with generic dispatch; closures keep their environment
setup and existing dispatch. `PYIB_DISABLE_NEW_OPTIMIZATIONS=1` disables narrowing.
This consumes existing analysis facts; it does not clone functions, add
polyvariant type analysis, or implement lazy basic block versioning.

Language effects live in `src/ir/effects.rs`; runtime C signatures and private
lifecycle hooks live in `src/runtime_api.rs`. Effects describe Python mutation,
callbacks, exceptions and retention; they are not LLVM purity attributes.
In-place intent is explicit: mutable list/set operations preserve aliases,
whereas frozenset operations allocate fresh rows. Callback return conventions
must follow each generated function's LLVM ABI.

Scalarization handles at most eight block-local sequence elements with constant
valid indices and unobserved identity. Fixed-index list writes update a virtual
element vector in instruction order; reads forward the value at that point,
not the final contents. Local aliases share the same virtual state. Resizing,
dynamic or invalid indices, tuple writes, escaping values, closures, cross-block
uses and generator frames exclude the complete alias class. Dictionary value
specialization requires visible writes and no invalidating escapes or unknown
mutators. Known constructor origins can select direct instance-method calls.
Bounds checks and the supported integer-domain checks remain in native paths.

The mutable-list extension adapts the virtual heap and store/load forwarding in
Bolz et al., [Allocation Removal by Partial Evaluation in a Tracing JIT](https://doi.org/10.1145/1929501.1929508),
PEPM 2011, sections 4–5. The related array-contraction principle appears in
Kristensen et al., [Fusion of Array Operations at Runtime](https://arxiv.org/html/1601.05400v2),
arXiv:1601.05400v2, section IV-A2 and Figure 1: replace an internal temporary
container's allocation and accesses with scalar computation. This implementation
is a bounded adaptation to local Python lists, not either paper's complete
system: it does not add tracing, WSP partitioning, general loop fusion, virtual
objects across CFG joins, or materialization of escaping virtual objects.

### Source map and future structure

The optional `compact-ir` Cargo feature exposes lowered-body snapshot export
and compact instruction analysis. `--ir-analyze` validates the envelope and
keeps an offset index over the snapshot bytes; it does not rebuild `Vec<Func>`.
Snapshot export uses the compiler's pruned units and symbol tables before
Program verification, degen and optimization; it refuses incomplete exports.
Ordinary AOT and JIT compilation do not use this storage backend. Snapshots omit full program metadata and cannot execute alone.

| Concern | Current location |
| --- | --- |
| CLI and backend ownership | `src/main.rs`, `src/backend.rs`, `src/jit.rs` |
| AOT link plans and profile-guided training | `src/aot.rs` |
| Source and bytecode input | `src/frontend.rs`, `src/frontend/`, `src/python_bridge.rs` |
| IR, verifier, tags, effects and escape analysis | `src/ir/` |
| LLVM emission and builtin adapters | `src/compiler/` |
| Runtime declarations | `src/runtime_api.rs`, `runtime/pyib_rt.h` |
| Native runtime and build probes | `runtime/`, `build.rs` |

The earlier proposed syntax/IR/passes/codegen/runtime/driver crate split remains
a possible organizational target, not the current workspace layout. Several
older scratch-stack and rescan rules remain. Migrate them incrementally against
verified contracts; neither NaN boxing nor a general i64 value ABI has landed.
The [HTML overview](docs/how-it-works.html) is an additional visual introduction.

### Dynamic value protocol

Every builtin operation has two halves. When the lattice settles an operand's
kind, the emitter specialises: `len(xs)` on a list is a load from
`pyib_list_lengths`. When it does not, the operation used to grow its own
runtime tag switch, and each switch ended in a guess ("anything else reads as
a list"). That guess is how `len(None)` answered 2 and `for x in obj` ran zero
times without an error.

`runtime/protocol.c` replaces the guesses. It holds one entry per operation,
and each entry is total over every tag: it handles the kinds the operation
applies to and raises CPython's TypeError, worded as CPython words it, for the
rest. Emitters keep their fast paths for the kinds they know and send every
other kind, untyped or settled-but-unhandled, through the protocol entry
(`src/compiler/protocol.rs`). A new value kind then needs one case in each
protocol entry, not a hunt through every emitter.

| Operation | Entry | Notes |
| --- | --- | --- |
| `len(v)` | `pyib_value_len` | objects with `__len__` dispatch before reaching it |
| iteration (`for`, comprehensions, `list`/`tuple`/`set`/`sorted` inputs) | `pyib_value_iter_list`, `pyib_value_iter_copy` | returns the elements as a list |
| `sum`, `min`, `max`, `sorted` | `pyib_value_sum_check`, `pyib_value_min_check`, `pyib_value_max_check`, `pyib_value_order_check` | type checks over the items; the emitted loop still does the work |
| `v[i]` | `pyib_value_getitem` | ranges, plus "not subscriptable" for scalars, sets and objects |
| `v[a:b:c]` | `pyib_value_getslice` | range slices to a range; a dict fails with KeyError |
| `x in v` | `pyib_value_contains_check`, `pyib_value_contains` | str/bytes operand types, non-containers; ranges arithmetically, arrays as `(a == x).any()` |
| `+`, `*` and other operators with no emitted arithmetic | `pyib_value_binary_fallback` | bytes concatenation and repetition, Counter `+`/`-`, TypeError for the rest (`None + None`, `"a" + 1`, instances without the dunder) |
| `tuple(v)` | `pyib_value_tuple_of` | a copy of any iterable, TypeError otherwise |
| `sep.join(items)` | `pyib_value_join_check` | TypeError naming the first item that is not a str |

Entries share one signature shape: operands as `(payload, tag)` pairs, then
`int32_t *out_tag` when the result's kind depends on the operands, then
`int32_t *status, double *message`. A negative status is an exception (-1
ValueError, -2 TypeError, -3 IndexError, -4 KeyError), raised at the call site
by `emit_negative_status_raise` like any other runtime failure. The runtime
knows user class names (`pyib_register_class_name`, called once per class at
start-up), so messages and the default `repr` name the class:
`<__main__.Thing object at 0x...>`.

#### Calls with `*sequence` / `**mapping`

`f(*args, **kwargs)` whose sequence or mapping only the run time knows is
lowered as the ordinary call it is equivalent to, with the two values passed
last under the keyword names `"*"` and `"**"`. `bind_call_arguments` binds
them against the callee's signature at run time. For each parameter not bound
explicitly, it takes the tuple's next element, then the mapping's key, then the
default. Leftovers go to the callee's `*args`/`**kwargs`. CPython's TypeErrors
(too many positionals, multiple values, a missing argument, an unexpected
keyword) are raised from `runtime/protocol.c`. Every callee shape the compiler
already binds (functions, methods, `super()`, constructors, values) gets this
for free. `DICT_MERGE` (`{**a}`, and the mapping a `**` call builds) is a dict
update that raises "'X' object is not a mapping".

#### `iter()`

`iter(x)` is rewritten by both frontends into `(v for v in x)`. A generator
is pyib's iterator: `next()`, `StopIteration`, loops and every consumer of an
iterable already work on it, lazily. `x`'s own iterator is still taken at the
call, so `iter(3)` raises TypeError there, as in CPython. Only the one-argument
form of an unshadowed `iter` is rewritten.

#### Attributes named at run time

Instances keep their attributes in slots the compiler lays out from
`STORE_ATTR`. A program that uses `setattr`/`getattr`/`hasattr` or reads
`__dict__` gives every class two hidden slots:
- `$dict` holds attributes whose names have no slot.
- `$order` lists first assignments, so `__dict__` comes out in CPython's
  insertion order.

Each class's slot names are registered at start-up so a run-time name finds its
slot. A literal name (`getattr(obj, "x")`) lowers to an ordinary attribute
access, so properties, methods and class attributes resolve as `obj.x` does. An
attribute miss raises AttributeError, where it used to exit silently.

#### Attribute protocol: `__setattr__` and `__getattr__`

`obj.x = v` is `type(obj).__setattr__(obj, "x", v)`. pyib keeps that
definition and makes it cheap with what it knows at compile time, the whole
class table:

- In a program where no class overrides `__setattr__`, every store is
  `object.__setattr__`'s raw slot write, the `SetAttr` IR instruction, with
  the fast path and the store-site type facts it always had.
- Once some class overrides it, lowering turns each store (and `setattr` with
  a literal name) into the call `obj.__setattr__("x", v)`
  (`lower_attribute_store`). Being an ordinary `CallMethod` is the point:
  escape, effect and tag analysis see user code that may run, as for any
  method call, without each learning that a store might. Codegen
  (`emit_attribute_store_protocol`) switches once on the receiver's class id:
  classes whose MRO resolves an override call it, every other class gets the
  raw write, and a function receiver still writes its attribute table.
- `object.__setattr__(obj, name, v)`, and `super().__setattr__(name, v)` in a
  class none of whose bases overrides it, are the raw store: `SetAttr` for a
  literal name, `obj.$pyib$object_setattr(name, v)` (the runtime's by-name
  store) otherwise. `object` is accepted only in that spelling; `object()` and
  other uses are still refused.
- A store by a name known only at run time (`setattr(o, name, v)`,
  `object.__setattr__` or `super().__setattr__` with a variable) can write
  any attribute with any value, so `attr_seed` drops every store-site attribute
  fact in such a program. Stores through the protocol drop the facts of the
  names they write.
- A method call that finds neither a slot value nor a method (`self.fc(x)`
  where `__setattr__` filed `fc` in a registry dict) looks the attribute up
  through `$dict` and `__getattr__` and calls the result, as Python's
  `getattr(obj, "fc")(x)` does.
- `getattr`/`hasattr` with a run-time name call `__getattr__` when the
  runtime's lookup misses on an instance of a class defining it. An
  AttributeError from the override means "absent" for `hasattr` and for
  `getattr` with a default; any other exception propagates.
- `__getattribute__` and `__delattr__` are refused by name.

`tests/cases/setattr_override.py`, `module_attribute_protocol.py` (a
torch.nn.Module-shaped program) and `runtime_named_attribute_types.py`.

#### Speculative dispatch arms raise, they do not refuse

A call through a value of unknown type emits one arm per kind of callable the
value could be. An arm the run time may never take must not fail the
compile: when no class's `__call__` can bind the call's arguments, the
instance arm raises TypeError, as CPython would if the value turned out to be
such an instance. A method installed on a class at run time can only be a
function or closure (the store refuses anything else), so its arm has only
those two dispatches (`emit_call_function_value`).
`tests/cases/callable_attribute_dispatch.py`.

#### Operator protocol: unary, orderings, `@`, bitwise and `abs`

An operator whose operand may be an instance asks the instance, as Python
does, and keeps its old code for every other operand. The question is asked
of the run-time tag (`ops::emit_instance_dunder`): an operand the lattice
settled as something else never pays for it, one settled as an instance takes
only the instance arm, and an unsettled one branches. A program in which no
class defines the dunder keeps its unsettled operators exactly as they were.

- `-v`, `~v` and `abs(v)` call `__neg__`, `__invert__` and `__abs__`.
  Before, an instance fell through to the number operation on its row id:
  `-v` and `abs(v)` gave `v` back.
- `<`, `<=`, `>`, `>=` call `__lt__` and friends, then the reflected method
  on the right operand, and the answer is whatever the method returns -- an
  elementwise array for a tensor wrapper. The lattice types such a result
  `Top` (`tags.rs`, `Cmp`). Before, `v < 2.5` compared two payloads and
  answered `True`. The instance arms park their result on the same compare
  join the untyped-array arm uses (`pending_compare_join`), so the scalar
  path after them is unchanged.
- `@`, `&`, `|`, `^`, `<<`, `>>` join `+`'s table of forward and reflected
  dunders (`operator_dunders`). An operand settled as an instance never
  reaches the plain operator, which is now unreachable rather than compiled
  (`'**' needs numbers` used to stop the compile for a branch that cannot
  run).
- The instance arm switches on the class id (`emit_instance_dunder_call`):
  classes that resolve the dunder call it, the rest raise CPython's TypeError,
  which `except TypeError` catches. The message is a fixed string (CPython
  names the types).
- An untyped operand of `-`/`~` in a program with arrays may be an array at
  run time (`-self.data` inside `__neg__`); it branches to the array kernel
  instead of negating the array's table id.

`==`/`!=` keep their registered `__eq__` path, which answers a bool, and
unary `+` is still unsupported. `tests/cases/operator_protocol.py`.

#### Context managers: `__enter__` and `__exit__`

In a program where some class defines `__enter__` or `__exit__`, `with m as
x:` binds `m.__enter__()`, and `m.__exit__` runs on every way out: with three
`None`s on a normal exit, `return`, `break` or `continue`, and with
`(type(e), e, None)` when the body raises, in which case a true answer
swallows the exception. Lowering emits these as ordinary `CallMethod`s
(`enter_context`, `exit_context` in `lower.rs`), so analysis sees user code;
codegen answers them for a file as before (`emit_context_protocol`: a file is
its own `__enter__`, its exit closes a write handle and suppresses nothing).
A program with no such class lowers `with` exactly as it did.

The source frontend keeps the manager in a temporary rather than on the
stack and asks for the halves separately: `BEFORE_WITH 2` enters,
`BEFORE_WITH 1` is the normal exit, and its exception path is an `except`
clause whose test is the pseudo-op `WITH_EXCEPT_EXIT` (`with_items` in
`frontend/stack.rs`). CPython's own `BEFORE_WITH` takes no argument.

Bytecode needed two lowering fixes once the swallowing path became
reachable (it used to read the constant `False`): a raise hands its handler
the pending calls beneath the handler's depth (the `with`'s `ContextExit`)
and only those, and the `POP_TOP` that discards an unused `__exit__` drops
its pending `ContextExit` too. `tests/cases/context_managers.py`.

#### Slice objects and run-time keys

`t[1:3]` and `t[0, 1:]` on an instance call `__getitem__` with a slice object
and a tuple holding them, as CPython does. A slice object is a three-element
list row (start, stop, step, each None when omitted) wearing `TAG_SLICE`,
built by `pyib_slice_new`; it prints as `slice(1, 3, None)` and the collector
marks it like a tuple. Codegen builds one only where the receiver may be an
instance with `__getitem__` (`needs_instance_dunder`), so the `Slice` and
`IndexTuple` instructions keep their direct paths for everything else, and
`uses_slice_objects` is false in any program where no class defines
`__getitem__`.

The other half is a key that arrives in a variable, as in `self.data[key]`
inside that `__getitem__`. A subscript whose key tag is unknown branches on
it at run time:

- A slice object on a list, tuple or string reads its three bounds back
  (`emit_slice_object_operands`) and takes the ordinary slice path.
- On an untyped container it goes through `emit_untyped_slice`, which also
  covers arrays.
- On an ndarray, a slice object, or a tuple holding slice objects or None,
  goes to `pyib_numpy_scalar_index`. That function hands them to
  `pyib_array_index_key`, which turns each element into the same index parts
  `a[1:, 0]` written in place produces.
- An instance or a dict never takes the slice branch.

To make an omitted step reach `__getitem__` as None rather than 1, the
lowerer now emits a None for it inside an index tuple. The array indexer reads
None as "omitted" for every bound. `tests/cases/dynamic_subscript_keys.py`.

The `slice(...)` builtin builds the same row, so a program that calls it uses
slice objects even with no `__getitem__` (`state.slice_builtin`). The lattice
has no slice tag; a slice value is `Top`, and `s.start`, `s.stop` and `s.step`
on a `Top` receiver test for `TAG_SLICE` at run time and read the row
(`emit_untyped_slice_attribute`), as `untyped_array_attribute` does for
arrays. `slice` is also a builtin type identity, for `isinstance` and `type`.

`id(v)` is derived from what `is` compares, the tag and the payload
(`pyib_value_id`). A handle or a small non-negative int gives
`payload * 64 + tag`, which is exact. A float or other int gives a 52-bit mix
above that range, which can collide only with another such value.
`tests/cases/slice_and_id_builtins.py`.

#### Base calls through the class

`Base.method(obj, ...)` is `super()`'s call with a different start. It lowers
to `CallSuper` with `class: Some(Base)`, and the first argument becomes the
receiver. Codegen resolves `method` along `Base`'s own MRO, starting at
`Base`, where `super()` starts at the bases. It then calls that
implementation directly, so `Base.__init__(self, x)`, `Base.__repr__(self)`
and a grandparent's method all work. The analyses already treat `CallSuper`
conservatively: every argument escapes and the result is `Top`.

The rewrite applies when the receiver is a `ClassRef` to a class this program
defines and at least one positional argument is present. It is skipped for a
name that something binds differently: a static or class method, a property,
a decorated, runtime or generator method, or `__setattr__`. Those keep their
earlier handling. Reading the method as a value (`f = Base.method`) is still
refused. `tests/cases/explicit_base_calls.py`.

#### Wrapper classes over ndarrays

A class that wraps an ndarray in `self.data` and mirrors its API, as
`examples/torch_subset` does for tensors, reuses ndarray names on purpose.
Inside the class `self.data` is untyped, so these points decide at run time:

- **Attributes.** `self.data.shape` where some class also defines `shape`
  branches on the receiver's tag (`untyped_array_attribute`): an array arm
  reads the ndarray attribute, the other arm the property or field.
- **Methods.** `self.data.sum(axis=1)` where a class also defines `sum`
  (`untyped_array_collision`) emits an array arm through `emit_array_method`
  and the instance arm through the usual method dispatch, merged through
  `pending_compare_join`. An arm whose arguments can't bind compiles to a
  run-time TypeError rather than refusing the program, since only one arm
  runs. The tag fold starts from the array method's result, so the join is
  not narrowed to whatever the class method returns.
- **Rich `==` and `!=`.** `Cmp` with Eq/Ne tries `__eq__`/`__ne__` on an
  instance operand before the identity fallback. When some definition of
  that name returns something other than a bool, the result tag is Top, so
  `mask == 0` can be a bool ndarray that `np.where` then uses.
- **`@`.** An untyped `@` with no class defining `__matmul__`/`__rmatmul__`
  still traps; with one, a miss on both sides raises
  `TypeError: unsupported operand type(s) for @`.
- **`np.arange` bounds of unknown type** choose int64 or float64 at run time
  from the argument tags, as NumPy does.
- **`mod.Class()(x)`.** A method-form load of a module member no longer pops
  the unresolved-callee marker, so calling the new instance resolves.

Calling through a value whose type the compiler can't see (`self.fc(x)` when
`__getattr__` or `__setattr__` hides attribute types) dispatches over field
slots, `__getattr__` and methods installed at run time. Each of those arms
used to emit its own unknown-callee call. They now store the callable in a
slot and branch to one shared call block per site
(`emit_runtime_method_call`), which cut a three-call `forward` from 570,000
lines of IR to under 50,000 and the torch-subset MLP's JIT compile from 58 s
to about 10 s. The dispatch itself then moved out of the site altogether;
see the next section.
`tests/cases/wrapper_name_collisions.py`, `tests/torch_subset_compare.py`.

#### Call dispatch per call shape

A call whose target the compiler can't settle expands into a switch with an
arm per possible target, and each arm binds the arguments and calls inline.
There are two such switches: a method call that several classes define
(`x.forward(h)`, over the receiver's class id), and a call through a value of
unknown type (`emit_call_value`, over the callee's tag: classes, functions,
closures, `__call__` instances, dtypes). Neither depends on anything about
the site except its shape: the method name, the argument count and the
keyword names. Yet each was emitted again at every site.

`compiler/outline.rs` emits each shape once, as an internal function
`pyib_call_shape_N(payload, tag, ...) -> {payload, tag}` cached by a key of
the shape and the module. A site calls it and checks for an exception, so a
site is a handful of instructions. The helper's body is the same emitter
that ran inline, given the helper's parameters as its operands, so outlined
and inline dispatch can't diverge. The sites lose only compile-time facts
about the operands (a constant tag, a known string), and the dispatch tests
those at run time anyway.

- **Exceptions.** The helper has no exception table, so a raise inside it
  returns with the exception in flight, and the site's propagation check
  sends it to the handler the inline raise would have jumped to.
- **The collector.** Only sites inside functions are outlined (the
  `outline_calls` flag, set per unit in `try_emit_from_ir`). A direct callee
  of the module body may collect, relying on its caller having preserved its
  live values, and the helper would be an unknown frame holding the callee
  and arguments in registers. Below a function frame, a callee is at least
  two calls deep and never collects, so the helper changes nothing there.
- **What stays inline.** A method one class defines is a direct call already.
  A dispatch whose arms are all generators needs the generator tag at the site.
  A call that names its class (`C.m()`) is static.
- **Refusals.** An emitter that refuses a shape the caller then falls back
  from deletes the half-built helper, so the module still verifies.

The error paths got the same treatment. `emit_raise_builtin` (a fixed class
and message) and a negative runtime status each built the exception inline:
an args tuple, a `pyib_list_append` the optimiser inlines, the instance, the
in-flight globals. Repeated at every fallible runtime call, that cold code
was the largest share of the optimised IR in a numeric program. Both now call
one internal `cold` function (`pyib_raise_builtin_shared`,
`pyib_raise_status_shared`) to put the exception in flight; the site keeps
only the transfer, which depends on where it is.

On the torch-subset examples:

| | Optimised IR (lines) | JIT run | Build executable |
| --- | ---: | ---: | ---: |
| MLP before | 303,000 | 8.4 s | 22.2 s |
| MLP after | 219,000 | 4.6 s | 15.3 s |
| GPT before | 365,000 | 11.7 s | 26.8 s |
| GPT after | 231,000 | 4.7 s | 16.3 s |

The executables also run slightly faster. About 88,000 of the remaining
lines are runtime code linked in as bitcode. The unit test
`unknown_calls_share_one_dynamic_dispatch` checks that two unknown calls in
one function share one helper with one dispatch.

#### Executable build time

An executable build used to do three expensive things more than once:

- **Runtime linking.** The runtime's bitcode modules were linked into the program module one at a time. Each link scans the destination module's types, so the scan of the whole program repeated once per runtime module. The runtime modules are now linked into an empty module first, and that module is linked into the program once (`link_runtime_bitcode`).
- **Optimization, twice.** The module was optimized here at `O1`, printed as text, then parsed by clang and optimized again at `-O2`. Now the pipeline runs once, at `O2` with the host target machine (`module_opt_level`). clang gets bitcode with `-Xclang -disable-llvm-optzns`, so it only generates code and links (`codegen_only` in aot.rs).
- **Dead runtime code.** The runtime is linked in whole. A `globaldce` before the pipeline drops the functions the program never reaches before the first function passes run over them.

The readable `.ll` is still written. It is printed while clang works on the bitcode.

clang still runs its own pipeline in four cases:

- with `PYIB_PGO=1`, whose instrumentation lives there;
- in sanitizer builds, for the same reason;
- with `PYIB_NO_OPT=1`, which keeps its meaning (pyib's pipeline off, clang's on);
- with an explicit `PYIB_CLANG_OPT`.

The JIT is unchanged: it stays at `O1`.

MLP phases, in seconds:

| Phase | Before | After |
| --- | ---: | ---: |
| Runtime linking | 2.2 | 0.6 |
| Module pipeline | 4.9 (`O1`) | 6.0 (`O2`) |
| clang | 9.3 | 4.5 |
| **Whole build** | **17.3** | **12.2** |

Whole build and best-of-nine run time, old pipeline then new. Run times differ by no more than run-to-run noise. `benchmark_n_queens` measured 24.6 against 30.2 ms once, and in alternating reruns the two builds traded places between 27 and 32 ms. Output is identical for every program.

| Program | Build (s) | Run (ms) |
| --- | --- | --- |
| `benchmark_dataset` | 4.9 → 3.8 | 891 → 871 |
| `benchmark_dict` | 3.6 → 2.7 | 11.7 → 10.5 |
| `benchmark_gc_scan` | 4.0 → 3.1 | 84.6 → 87.5 |
| `benchmark_generators` | 4.1 → 3.2 | 26.1 → 27.5 |
| `benchmark_objects` | 3.5 → 2.7 | 11.7 → 11.8 |
| `benchmark_string_keys` | 4.1 → 3.1 | 481 → 489 |
| `mlp.py` | 16.9 → 11.9 | 2.7 → 2.6 |
| `tiny_gpt.py` | 18.1 → 12.3 | 46.0 → 46.3 |

What is left is roughly half optimization and half code generation of a module whose size scales with the program. Cutting it further means emitting less IR per construct, as the call-shape helpers above do.

#### `del c[k]`, `__setitem__` and `list.sort(key=...)`

`del c[k]` lowers to `c.__delitem__(k)` (`DELETE_SUBSCR` in `lower.rs`; the
source frontend emits the same opcode). A step-less `del c[a:b]` is
`c[a:b] = []` instead. The emitter sends `__delitem__` to
`pyib_value_delitem`, which deletes a list element (IndexError), a dict key
(KeyError), goes through a dict or list subclass's base, or raises CPython's
TypeError. When a class defines `__delitem__`, an instance calls it instead.
`c[k] = v` dispatches to a class's `__setitem__` the same way
(`emit_store_subscr`). The dispatch's miss arm, for a class without the
dunder, takes the protocol (`pyib_value_setitem`, `pyib_value_delitem`), so a
dict subclass that overrides `__setitem__` and calls `super().__setitem__`
works, and a plain object raises "does not support item assignment".
`tests/cases/del_subscript.py`.

`key=obj.method` (`max(scores, key=scores.get)`, `key=self.score`) becomes
`key=lambda v: obj.method(v)` in the bytecode frontend (`BoundMethodKeys` in
`python_bridge.rs`): pyib has no bound-method values, and a lambda is a
function value it does have. A module or builtin type on the left is left
alone (`tests/cases/bound_method_key.py`). `round()` of a value whose type is
unknown checks its operand at run time (`pyib_value_round_operand`): a number
passes, a NumPy scalar becomes the Python number it holds, and anything else
raises CPython's TypeError (`tests/cases/round_untyped.py`).

`print(*xs)` and `zip(*rows)` with a sequence known only at run time are
rewritten in the bytecode frontend (`StarredBuiltinCalls`):
`print(*xs, sep=s, end=e)` is `print(s.join(map(str, xs)), end=e)` when `sep`
is absent or a str constant, and `zip(*rows)` calls a transpose helper the
transform adds to the module, which builds the tuples eagerly
(`tests/cases/builtin_star_calls.py`).

`enumerate(x, k)` and `enumerate(x, start=k)`, for a constant or a name `k`,
are `((i + k, v) for i, v in enumerate(x))` (the same transform,
`tests/cases/enumerate_start.py`).

`hash(x)` is `pyib_value_hash`: an int, bool or integral float hashes to
itself as in CPython, an instance to its class's `__hash__` (inherited
through the MRO), lists, dicts, mutable sets and builtin-based instances
raise "unhashable type", and anything else gets the table hash (CPython's
own string hashes are randomized, so no program depends on those). A dict or
set hashing an instance asks the same `__hash__` (`pyib_register_object_hash`,
`emit_object_hash_function`), so objects with `__eq__`/`__hash__` deduplicate
(`tests/cases/object_hash.py`). `type(e)` of an exception instance is its
exception class, and `type(e).__name__` reads the exception table's name list.

A loop over a value whose type is unknown that turns out to be a generator
(`yield from child.walk()` where `child` came out of a dict) drains it into a
list first and walks that, where it used to stop. A finite generator reads the
same; an infinite one in that position no longer terminates
(`tests/cases/hf_module_tree.py`).

`functools` has no source pyib can compile, so the bridge handles the common
uses before anything resolves the import (`FunctoolsLite`): `reduce` calls a
helper added to the module (a builtin passed as the function is wrapped in a
two-argument lambda), and the `lru_cache`/`cache`/`wraps` decorators are
removed -- a cache changes how often a pure function runs, not what it
returns, and `wraps` copies metadata pyib does not model. It applies only when
every use of the module is one of those and no `cache_info`/`cache_clear` is
read; the rest of the module leaves the program alone, and its import refuses
as before (`tests/cases/functools_lite.py`). `partial(f, *bound, **kw)` calls
a helper returning a closure that merges a call's keywords over the bound
ones; a bound method as `f` (`partial(tok.encode, ...)`) is wrapped in a
forwarding lambda, and a builtin as `f` leaves the program alone
(`tests/cases/functools_partial.py`). A closure whose defaults are
constants (`def inc(step=1)` inside a function) compiles: the defaults are the
compile-time ones, so the closure needs no stored tuple
(`tests/cases/closure_defaults.py`).

`@dataclass(frozen=True)` generates `__hash__` over the compared fields (so
instances key sets and dicts), and since pyib cannot intercept assignment
the bridge refuses a module that assigns, anywhere outside the generated
`__init__`, an attribute named like a frozen field
(`python_dataclasses.py`). An ABC whose abstract methods (its own, or
inherited and not overridden) are not all implemented refuses a direct
`Cls(...)` with CPython's TypeError (`AbstractInstantiation`); construction
through a class value is not checked (`tests/cases/frozen_and_abstract.py`).
An instance whose class has `__len__` and `__getitem__` but no `__iter__`
iterates as `obj[0] .. obj[len(obj) - 1]` (`emit_dunder_iter_list`).

The lowering reads `PUSH_NULL; LOAD_NAME C` as a constructor call, so `C`
becomes a pending callee. Two shapes that are not that are now told apart:
`C.registry["x"](...)` (an attribute load with no method bit, so the class is
a value and the marker goes back), and `Ex(D.norm(t))`, where the method load
on `D` used to take the *enclosing* `Ex` callee for its receiver. The class
callee is the receiver only when the instruction just before created it
(`fresh_class_callee`) (`tests/cases/class_callee_values.py`). The bridge's
Python is sent to the interpreter on stdin, since as a `-c` argument it had
outgrown the kernel's 128 KiB single-argument limit.

`math` also has `tan`, `asin`/`acos`/`atan`, `sinh`/`cosh`/`tanh`, `erf`/`erfc`,
`log1p`/`expm1` (libm by name), `atan2`/`hypot`/`copysign`/`fmod`, `trunc`,
`degrees`/`radians`, `isnan`/`isinf`/`isfinite` and `isclose(rel_tol=,
abs_tol=)`. `lgamma` is left out: CPython's own implementation differs from
glibc's in the last place (`tests/cases/math_more.py`).

`xs.sort(key=f, reverse=r)`, when no class defines `sort`, lowers to
`xs[:] = sorted(xs, key=f, reverse=r)`: the same stable sort `sorted` uses,
written back into the same list (`tests/cases/list_sort_key.py`).
`list.copy()` is `pyib_list_copy`; `dict.copy()` is `pyib_dict_copy`, which
keeps a defaultdict's, Counter's or OrderedDict's kind and factory, and
`dict.clear()` empties the row in place (`tests/cases/dict_copy_clear.py`).
On a value whose type is unknown, `copy()`/`clear()` branch on the tag
between a list, a set and a dict. `dict.fromkeys(iterable, value=None)` on
the `dict` class is `pyib_dict_fromkeys`.

#### `dict` subclasses and `__getattr__`

An instance of a `dict` subclass (`class BatchEncoding(dict)`) is an ordinary
object, so its attributes, methods and `super()` work as for any class. Its
hidden `$base` slot holds the dict, created empty at construction.

What falls back to `$base` when the class defines no dunder for it:
- `x[k]` and `x[k] = v`, `in`, `len` and iteration;
- repr, `json.dumps`, `**x`, `dict(x)` and `{**x}`;
- the dict methods (`keys`, `get`, `update`, ...);
- `isinstance(x, dict)`.

`super().__init__(source, **kw)`, and the constructor of a subclass without
`__init__`, fill `$base`. When some class defines `__getattr__`, an attribute
miss calls it (after `$dict`, in dynamic programs) instead of raising.

A `list` subclass (`class Stack(list)`) is the same shape, with a list in
`$base` (`pyib_list_base_init`). Indexing, item assignment and slicing (a
slice is a plain list), `in`, `len`, truth, iteration, `==`, `+` and `*` (a
plain list again), repr, `json.dumps`, `isinstance(x, list)` and the list
methods reach it; `super().__init__(iterable)` and the constructor of a
subclass without `__init__` fill it, and `super().append(x)`, `super().__repr__()`
and the other `super()` calls a class can make on `list` or `dict` itself
(`__getitem__`, `__setitem__`, `__len__`, `__contains__`, the methods) go to
the base. A method name some class does define still reaches the base for
the classes that do not: the dispatch's miss arm asks the base before
stopping. When both a dict and a list subclass exist, a name both have
(`pop`, `copy`, `clear`) picks by the base's tag at run time
(`emit_builtin_base_method`). `tests/cases/list_subclass.py`.

A subclass of `collections.OrderedDict` (`class ModelOutput(OrderedDict)`) is
a dict subclass whose base row is marked ordered (`pyib_ordered_base_init`),
so `move_to_end` and `popitem(last=)` work and repr is `Name({...})`, or
`Name()` when empty (`tests/cases/ordered_dict_subclass.py`,
`tests/cases/hf_model_output.py`).

A class's `__contains__` answers `in` for its instances (`emit_contains_op`).
The method dispatch's miss arm sends `__getitem__`, `__contains__` and
`__len__` to the protocol, the same way it does `__setitem__` and
`__delitem__`, so an instance of a class without the dunder still answers
from its builtin base or raises CPython's TypeError.

`OrderedDict`, `defaultdict` and `Counter` imported from `collections` and
read outside call position are their class identities (`ClassRef
$builtins:...`), so `isinstance(x, OrderedDict)` works, alone or in a tuple,
and an OrderedDict subclass instance answers from its base row's kind
(`tests/cases/isinstance_collections.py`).

A class value holding `list`, `set`, `dict` or a `collections` type can be
called (`for t in (list, set): t(xs)`, `type(x)(items)`,
`factory = defaultdict; factory(list)`): the dynamic class call's switch has
an arm per `BuiltinType::CALLABLE` identity, and the containers build a fresh
list, set or dict from the iterable, draining a generator first
(`tests/cases/type_values_called.py`). In a function, `type(x)(y)` is
`PUSH_NULL; LOAD_GLOBAL (NULL + type)`, and the global's own NULL bit no
longer swallows the outer call's marker.

`Counter` and `defaultdict` bases work the same way (`dict_kind` 3 and 2,
`pyib_kinded_base_init`): the base row takes the kind, `super().__init__` and
a constructor without `__init__` count their source (Counter) or set the
factory (defaultdict), a missing key reads through `pyib_dict_missing` (0, or
a stored default for a builtin factory; a function factory is refused at run
time), and repr shows the class name in place of the kind
(`tests/cases/counter_defaultdict_subclass.py`).

Not yet: the attribute spelling `collections.OrderedDict` as a value,
and subclasses of `set` or `tuple`. `+=` and `*=` on a list subclass extend or
repeat its base in place and keep the instance, and `xs *= n` on a plain list
repeats in place (`pyib_list_imul`, `tests/cases/list_inplace_multiply.py`).

Attributes set on functions (`wrapper.calls = 0`, `fn.is_tagged = True`)
live in one pinned runtime dict keyed by the function's tag, payload and the
name (`pyib_function_attr_set`/`_get`). A load or store on a receiver typed
`Function`/`Closure` goes there directly; on an untyped receiver, for a name
some code stores as an attribute, the access branches on the tag, and a
function or closure takes the table while an instance takes its slots. A
closure's payload is its row, so a dead closure whose row is reused would see
the old attributes. Reading a name nothing ever stores on an untyped function
raises AttributeError with the generic instance message
(`tests/cases/function_attributes.py`).

Every name stored as an attribute (`self.lower = True`) is a runtime method
name, so that a callable kept in an attribute can be called as a method. A
call of that name on a value of unknown type (`text.lower()`) used to go to
instance dispatch and fail on a str; when no class defines it as a method and
a builtin type has it, the call branches on the tag: an instance takes the
runtime method path, anything else the builtin method
(`attribute_shadowed_builtin_kind`, `tests/cases/attribute_named_like_method.py`).

Class-level containers (`SPECIAL_TOKENS = ["bos", "eos"]`) are lifted to rooted
module globals by the bridge (`python_defaults.py`), like other non-constant
class data.

The three constructors take keyword entries (`OrderedDict(a=1)`,
`Counter(x=2)`), stored after the positional source; a stdlib member whose
keyword list holds `"**"` accepts any keyword
(`tests/cases/collections_keywords.py`).

`collections.defaultdict`, `Counter` and `OrderedDict` are dict rows with a
kind beside them (`runtime/collections.c`): table, hashing, iteration and
every dict method stay the dict's own. In a program that imports
`collections`, a missing key asks the row's kind before raising KeyError -- a
Counter reads 0, a defaultdict builds its default (in the runtime for a
builtin type, by calling the factory for a class or function) and stores it.
Programs without the import keep the plain miss path unchanged. The kind also
decides the repr (`Counter({...})` in count order, `defaultdict(<class
'list'>, {...})`), `type()` and the methods the subclasses add. A factory
that captures variables is refused: the side column holding it is not traced
by the collector.

`type(v)` answers the same class identity `v.__class__` reads
(`pyib_instance_class`): a user class index, or one of the reserved built-in
identities in `src/ir/builtin_types.rs` (`int`, `str`, `list`, `dict`,
`NoneType`, `numpy.ndarray`, ...). Names like `list` and `dict` load as those
identities when used as values, so `type(x) is list` and
`type(self).__name__` work. Only `str`, `int`, `float`, `bool` and `tuple`
can be called through a class value. A NumPy scalar's class (`float64`) has no
identity yet, and `type()` on one stops with a message saying so.

`tests/fuzz_type_matrix.py` checks the protocol. It applies every operation to
every value kind twice, once with the kind settled and once untyped (taken out
of a mixed list), and compares the printed result or exception type with
CPython. Cells pyib refuses to compile count as honest gaps. A cell that prints
a different result, or raises a different exception, fails the run unless it is
listed in the harness's `KNOWN` table with a reason. When you add a value kind
or an operation, add it to the matrix first.

## Memory

The runtime combines three layers; it is neither region-only nor collector-only.

| Layer | Reclaims | Implementation |
| --- | --- | --- |
| 0: regions | allocations proved to die with a frame or iteration | `runtime/regions.c`, `src/ir/escape.rs` |
| 1: row reuse | released table rows and buffers | each table's release/free-list implementation |
| 2: precise non-moving mark/sweep | reachable graph and garbage beyond region proofs | `runtime/collect.c` |

For covered compiler-managed shapes the target is peak live data plus garbage
in the current region chain. Retained data, process-lifetime pools and native
library caches need separate accounting. RSS alone does not prove ownership.

### Memory invariants

1. Validate packed handles and generations before dereferencing rows. Bump the
   generation before publishing a recycled row. Do not reuse the old handle.
2. Charge allocations to `pyib_gc_allocated`, including buffers on recycled rows
   where the table's trigger policy requires it. A collector that is never
   triggered does not reclaim anything.
3. Enumerate every retained tagged reference as a root or a traversed edge;
   otherwise it must remain outside sweeping.
4. Region tracking is opt-in per allocation site. Unknown escape means no
   early release. An argument is non-escaping only when the callee cannot keep it.
5. Match the allocation size when calling `pyib_pool_free`.
6. If an emitted instruction allocates intermediates not named by its IR
   destination, that instruction must release them when its consumer has copied
   the data. An unnamed temporary cannot be reclaimed by a site-based proof.

### Regions, deep ownership and exception cleanup

`pyib_region_enter`, `pyib_region_track`, `pyib_region_track_deep` and
`pyib_region_exit` operate on ranges of an append-only log. Compiler-owned marks
bound each region; exit releases only allocations the analysis assigned to it.
An exception leaving a frame can defer/leak region cleanup rather than risk
unbalancing the region chain. The collector must not be enabled merely to hide
that ownership problem.

Ordinary region release frees a container and its buffers, not its elements.
Deep tracking is reserved for producers such as string `split`/`rsplit`/
`splitlines` that allocate every element themselves, whose result is read-only,
and whose elements cannot survive the region. Returned pieces, stored pieces,
mutation and unknown callees disqualify it. `tests/cases/split_ownership.py` and
`tests/cases/reclaimed_intermediates.py` cover these exclusions.

Array temporaries are region allocations too: arithmetic, negation and
comparisons with an array result, and the NumPy calls `effects::numpy_fresh`
names -- ufuncs, reductions, `matmul`, joins and constructors, each only when
no `out` buffer is named by keyword or position, since NumPy returns that
buffer. Those calls also keep no argument, so handing them an array lets
nothing escape. Subscripts and attributes of an array (`y[0]`, `.T`) are views
or fresh values, never another owner's, and are not seeded as owned elsewhere:
that seed, through the view edge, had marked any array an element was read
from as escaping. A view that really escapes still pins its base. This matters
because a function frame below the first never collects (see the next
section): before these were counted, every array temporary such a frame built
lived until the program ended -- GPT-2's prompt pass held 3.4 GB at 512 tokens,
now 1.3 GB, and `tests/memory_growth.py`'s `array_temps_deep` went from 1.5 KB
per iteration to flat. A value a function *returns* is still not freed by its
caller's region; that ownership transfer is the open part.

Handled exceptions have a separate conservative release proof. The args tuple
and exception row may be released at a proven handler end; borrowed messages
and causes must not be freed with them. Whole-program retention, reading args,
surviving carriers or re-raise disable this early release. Generated code and
the collector share exception columns: negative codes mark dead rows, links
thread the free list, and its head is biased by one. Keep both writers aligned.

### Handles and table resources

Packed double handles use 32 index bits and 21 generation bits, exactly within
the f64 integer payload. See `runtime/pyib_id.h` and each table's checked accessor.
Generation exhaustion/wrap policies must be checked per table; regex rows retire
exhausted generations. Never erase generation history merely to shrink tables.

Strings, lists/tuples, dicts, slots, objects, sets/frozensets, arrays, ranges,
complexes, exceptions, generators and regex private rows participate in the
applicable release/mark/sweep paths. Widget paths use a separate explicit
destruction table and are not ordinary swept Python objects. That table does
not establish general Tk resource or callback lifetime safety.

Array views trace their base descriptor, keeping shared buffers alive. Regex
patterns retain source strings; matches retain subjects and patterns. Their
private lifecycle hooks release compiled programs, group metadata and capture
buffers, then recycle checked rows. A future cache needs registered roots and
an explicit bound; reclamation alone is not a cache.

### Collector roots and safepoints

Globals, environment storage, exception columns and generator frames register
their roots. Transient roots use `pyib_gc_root_push`, mark/preserve/restore and
reset scopes. Native registrations can retain arbitrary tagged values with
`pyib_gc_pin`/`pyib_gc_unpin`; reusable slots keep space proportional to the
peak number of live pins. Tcl variable traces use these pins for callables and
active argument lists, including self-removal while a callback is running.

Collection is allowed only where suspended live state has a rooting proof.
Eligible allocating module loops collect. An eligible function loop can also
collect when it is the sole active function frame and its direct module caller
has preserved live SSA operands, successor arguments and locals. Callee locals
and header parameters join those roots. Returns and exception paths restore
the previous root scope and function depth.

Generator steps, deeper calls, unrooted callbacks, certain optimized
`enumerate`/`zip` loops and headers carrying hidden live SSA state defer
collection. An `enumerate`/`zip` index loop reads its sources from the call's
arguments rather than from block parameters, so in a function the loops that
contain or sit inside one have no safepoint; the function's other loops keep
theirs, since every other value live across a header is a block parameter.
Removing all of them had left a training loop after
`{c: i for i, c in enumerate(cs)}` uncollected (6.4 GB in
`examples/autograd_gpt`). Native i64 variants also count toward function depth because
equality can call user code. Remove an exclusion only with its missing proof.

The ordinary threshold is `min(INT32_MAX, max(4096, 2 * live))` allocation units.
Array descriptors and owned buffers contribute to the budget, at one unit per
4 KiB of storage; views charge the descriptor only. Kernels never collect
internally. `PYIB_GC_STRESS=1` collects at every eligible safepoint. Failed root
growth disables collection; failed scratch growth skips sweeping and retains
allocation debt for a later attempt.

Marking uses reusable per-table bitmaps. Numeric-only SIMD tag blocks skip
payload loads; reference lanes traverse the graph. Free/unset payloads can be
poisoned in sanitizer tests. Sweeps still depend on historical high-water table
sizes, so one live row after a large peak can cost more than one fresh row.

### Pool and adding a reclaimable table

`runtime/pool.h`/`pool.c` use 16-byte classes through 256 bytes, with 64 KiB
chunks and malloc above the small-block limit. Fast paths are inline for the
native-archive runtime. Pool chunks remain until process exit.

When adding a table:

1. Define liveness, generations, free-list links and a packed-id release entry.
2. Release buffers, invalidate the row, advance its generation, then publish it.
3. Charge allocations according to the trigger policy, including recycled buffers.
4. Add region release, mark traversal and sweep/lifecycle hooks as appropriate.
5. Describe retained/aliased values in the effects and escape contracts.
6. Add retained/discarded, stale-handle, reuse and allocation-failure cases, plus
   a memory-growth shape. Use `runtime/arrays.c` or the smaller range table as
   examples; module-owned exception/generator columns need both writers tested.

`tests/fuzz_gc.py` covers scan boundaries, cycles, tables, reuse and failures;
`tests/memory_growth.py` owns measured per-shape ceilings. Do not raise a ceiling
without new measurements at multiple iteration counts. Headless widget churn
measures pyib bookkeeping; real-display Tk growth needs a matching CPython/Tk
control and cannot be relabeled as a headless pass.

## Standard library

`src/compiler/stdlib.rs::build_registry` is the source of module/member names,
arity, keyword support, result tags, required tables, platform constraints and
emitter selection. A registered name alone does not prove Python semantics.
Keep byte scans and ordinary data processing in the C runtime and make the
Rust emitter an ABI adapter.

| Member kind | Example | Registration |
| --- | --- | --- |
| Constant | `os.sep`, `typing.TYPE_CHECKING` | `text`/`boolean` row |
| Runtime value | `os.environ` | value emitter |
| Function | `os.path.join` | call emitter and arity |

### Adding a member

1. Specify its accepted domain and CPython behavior, including errors and
   lifetime. Use a named refusal for unimplemented domains.
2. Implement or reuse a `StdlibCallEmitter` taking compiler state, unit state,
   source instruction and evaluated arguments, returning a tagged `RuntimeValue`.
3. Register arity and opt-in keywords. Unknown keywords must be rejected.
   Use `untagged_function` if results can have different tags, such as Match/None.
4. Declare `.with_lists()`/`.with_dicts()` when allocating or accessing those
   tables, and platform constraints where the implementation depends on them.
5. Add any C entry point to `src/runtime_api.rs` and its matching declaration in
   `runtime/pyib_rt.h`. Keep both sides' argument and return ABI identical.
6. Add constants before the string table freezes. Submodules need their parent
   module registered. Existing registry invariants check these relationships.
7. Add a CPython differential fixture, refusal cases and the relevant generated
   corpus. Compare stdout, stderr and exit status; exercise both backends and GC
   stress when the member retains or allocates values.

```rust
function("splitext", Arity::Exactly(1), TAG_TUPLE, emit_path_splitext)
    .posix()
    .with_lists(),
```

For mismatched older emitter signatures, add an adapter.
New value tags also need the runtime header, compiler constants/tag consistency
test, IR lattice variant, builtin methods, codegen tag/method dispatch and
`lattice_tag` registration mapping. Missing lattice mappings silently infer `Top`.

### Source map and helper conventions

| Area | Implementation |
| --- | --- |
| OS paths and process functions | `src/compiler/path_builtins.rs`, `os_builtins.rs` |
| Environment | `src/compiler/env_builtins.rs` |
| Pathlib/files | `src/compiler/pathlib_builtins.rs`, `runtime/files.c` |
| CSV | `src/compiler/csv_builtins.rs`, `runtime/csv.c` |
| JSON decoding | `src/compiler/json_builtins.rs`, `runtime/json.c` |
| Statistics | `src/compiler/stats_builtins.rs`, `runtime/stats.c` |
| Regular expressions | `src/compiler/re_builtins.rs`, `runtime/regex.c` |

Strings are handles into UTF-8 byte storage with explicit lengths; embedded
NULs are data. Character-based operations must use code-point bounds rather
than byte positions. Do not reuse an old ASCII-only assumption. Existing
helpers include `emit_string_index`/`emit_string_len`/`emit_string_ptr`,
`emit_byte_at`, `emit_substring`, `emit_runtime_concat`, `string_id`,
`allocate_list`, `emit_list_append_value`, `emit_register_string` and `tag_const`.

Live resources need an explicit owner/table and cleanup policy; returning a
numeric handle is not enough. Optional results need a runtime tag as well as
a payload. Dynamic method dispatch must avoid stealing ordinary class method
names merely because another module has a similarly named method.

Use existing catchable error support where available. A fatal syscall refusal
is not equivalent to raising a Python exception. Text-file newline behavior,
binary modes, UTF-8 handling, int/float tags and float representation must be
checked against current implementations rather than historical limitations.

Tests should observe deterministic behavior. Avoid differing working-directory
paths, timing, process ids and unspecified values. Normalize only behavior the
API leaves unspecified; never conceal an actual formatting discrepancy. Path
operations should join the appropriate generated corpus in `tests/fuzz_os_path.py`.

The registry's readers include `is_builtin_module`/`builtin_module_names` for
imports, `emit_builtin_member`/`emit_builtin_call` for access and calls,
`builtin_return_tag` for inference, `stdlib_member_needs` for table allocation,
`builtin_constant_texts` for interning and the pruning constant helpers. When
a row change does not take effect, check that reader before adding another
independent list of builtin names.

## C API compatibility

`runtime/capi/Python.h` is an opt-in **source** compatibility header, versioned
by `PYIB_CAPI_VERSION`. It uses pyib-owned, reference-counted C objects; it does
not promise CPython object layouts, the stable ABI, or compatibility with
prebuilt wheels. Unsupported APIs are absent from the header, and unsupported
argument formats and method conventions raise named errors.

The current header ABI is version 3. Object-protocol tables and comparison/hash
slots changed `PyTypeObject`; recompile extension objects built against earlier versions. Both
`PYIB_CAPI_VERSION` and `--capi-config` report the version. The materialized
include directory also ships `structmember.h`.

`runtime/capi.c` owns C objects, errors, module registration and call dispatch;
`runtime/capi_args.c` owns argument parsing and value construction;
`runtime/capi_buffer.c` owns direct buffers and memoryviews;
`runtime/capi_types.c` owns fixed-size custom types and descriptors;
`runtime/capi_unicode.c` owns character storage and UTF-8 caches;
`runtime/capi_unicode_writer.c`, `capi_format.c` and `capi_repr.c` own builders, formatting and object text;
`runtime/capi_bytes.c` owns byte construction, joining, concatenation and formatting;
`runtime/capi_dict.c` owns mapping and sequence-pair update protocols;
`runtime/capi_thread.c` owns native non-owner locks;
`runtime/capi_time.c` owns nanosecond conversions, saturating arithmetic and POSIX clocks;
`runtime/capi_bridge.c` owns translation to/from pyib's tagged values. The object,
argument, buffer and type files can be compiled independently for C embedding. All
ship in the runtime archive and bitcode through `build.rs`.

The current surface includes None/bools, bounded C integers, doubles,
Unicode strings with strict UTF-8 interchange, bytes, lists, tuples, hashable-key dictionaries, reference
ownership, thread-local exceptions, capsules, bytes buffers, direct strided
memoryviews and native array buffer interchange. Modules use single-phase
or a subset of multi-phase `PyModuleDef` initialization, optional module
state, and `METH_VARARGS`, `METH_NOARGS`, `METH_O` or
`METH_VARARGS | METH_KEYWORDS`, `METH_FASTCALL` and
`METH_FASTCALL | METH_KEYWORDS` methods. `PyObject_Call` dispatches keyword
methods through the corresponding C callback convention; `PyObject_CallObject` remains the
positional-call wrapper. Initialization is cached; recursive initialization and
invalid NULL/error return combinations are
rejected. `PyArg_ParseTuple`, `PyArg_ParseTupleAndKeywords` and their `va_list`
variants share a parser for flat `O/i/l/L/n/d/p/s/z/y` units, typed `O!` checks,
`O&` converters, `#` lengths for strings/bytes, optional `|` parameters and
`:name`/`;message` suffixes. Keyword parsing supports a leading prefix of empty
keyword names for positional-only arguments, and `$` after `|` for optional
keyword-only arguments. Duplicate bindings, unknown or non-string keyword keys,
missing required arguments and too many positional arguments raise `TypeError`.
Malformed format/name metadata raises `SystemError`; unsupported units are
refused before any output arguments are read.

`PyObject_CallFunction` and `PyObject_CallMethod` build positional arguments
using the supported `Py_BuildValue` grammar. NULL/empty formats call with no
arguments. A built tuple becomes the argument list; wrap a tuple with `(O)`
to pass it as one argument. `Py_VaBuildValue` exposes the same builder for
`va_list` callers, including `Py_ssize_t` string/bytes lengths for `#` units.
Unsupported format units remain refused.

`PyObject_CallFunctionObjArgs` and `PyObject_CallMethodObjArgs` accept borrowed
objects followed by a NULL terminator. `PyObject_CallNoArgs`,
`PyObject_CallOneArg`, `PyObject_CallMethodNoArgs` and
`PyObject_CallMethodOneArg` provide the fixed-arity forms; an argument that is
itself a tuple stays one argument in these forms. Object-name method helpers
take Unicode names, while CallMethod takes a C string. Method lookup and calls
use the existing C function/type dispatcher, including bound methods and
callable C instances. These APIs do not add compiled Python callback bridging
to ordinary Python functions. `PyObject_Vectorcall`, `PyObject_VectorcallDict`
and `PyObject_VectorcallMethod` accept borrowed flat argument arrays, including
`PY_VECTORCALL_ARGUMENTS_OFFSET`, and preserve keyword order through the same
dispatcher. This implements calls to supported C functions and callable types;
it does not expose arbitrary per-instance vectorcall offsets.

Formatted `N` arguments transfer ownership during argument construction.
CallMethod resolves and checks its method before building arguments, so a
missing or non-callable attribute has not consumed an `N` input. CallFunction
builds arguments before rejecting a non-callable non-NULL object. Temporary
argument and method references are released on success and failure. Shared
CPython tests cover tuple unpacking, NULL/empty formats, varargs building,
borrowed/owned arguments, bound methods and nested error propagation, including
C/C++ source, object and archive linking and native sanitizer checks.

Multi-phase initializers return `PyModuleDef_Init(&definition)`. The loader
creates a normal module using its registered name, installs methods and
attributes, allocates zeroed state for positive `m_size`, then runs each
`Py_mod_exec` callback in order. It caches only a successfully initialized
module. Failure breaks method/module cycles, frees state and invokes `m_free`
while preserving the initialization exception; a later import retries with a
fresh module. Negative multi-phase state sizes, custom `Py_mod_create`, unknown
slots and module GC callbacks are refused. Definitions and their tables must
have static storage duration. Recursive imports during initialization remain
unsupported. This subset does not supply an importlib module spec or its loader
attributes. `Py_mod_multiple_interpreters` declarations are accepted as metadata
in the single runtime; they do not provide subinterpreters or a GIL.
`PY_VERSION_HEX` and the major/minor/micro macros select Python 3.12 source
branches, without promising all APIs from that release.

`Python.h` and the separately shipped `pymem.h` expose the default RAW, MEM and
OBJ allocator families: `PyMem_RawMalloc/RawCalloc/RawRealloc/RawFree`,
`PyMem_Malloc/Calloc/Realloc/Free` and `PyObject_Malloc/Calloc/Realloc/Free`.
These use libc with CPython's size limits and zero-size behavior. Requests
above `PY_SSIZE_T_MAX`, including overflowing calloc products, return NULL
without setting or replacing a Python exception. Zero-size requests allocate
at least one byte when possible; calloc initializes it to zero. Realloc with
size zero retains an allocated block, and failed realloc leaves the original
block valid. Free accepts NULL. Callers must pair allocation/free functions
within a family. RAW can run with a detached thread; MEM and OBJ require an
attached thread and abort with the normal diagnostic on misuse.
`PyMem_New`, `PyMem_Resize` and their legacy aliases check element-count
multiplication. Like CPython, Resize assigns NULL to its pointer argument on
failure, so callers must save the original pointer for cleanup. Allocator
replacement hooks, debug allocators and tracemalloc are not supplied. Tests
compile the same allocation edge cases against CPython and pyib, including
C++ source linkage, detached RAW operations and preserved exception state.

C integer objects retain a sign and a magnitude of up to 64 bits. Signed and
unsigned long/long-long constructors preserve their C values; `PyLong_FromDouble`
truncates finite inputs within that magnitude bound. NaNs raise ValueError;
infinities and values at or beyond magnitude 2^64 raise OverflowError. This is
not arbitrary-precision Python integer storage. The copied native-value bridge
still accepts only its existing exactly representable signed integer values.

`PyLongObject.long_value` now contains real tagged sign/count metadata and
least-significant-first base-2^30 `digit` storage. Constructors and immortal
booleans populate that storage; consumers may inspect it directly, and
`_PyLong_New` allocates up to three zeroed digits for C construction.
`_PyLong_Sign` and checked `_PyLong_AsInt` support source-level helpers.
Raw builders must publish canonical values of at most 64 bits: a third digit
may use only its lowest four bits. Oversized counts, digit values and magnitudes
are rejected before numeric operations read or narrow them. This does not add
arbitrary-precision arithmetic or CPython's variable-size allocation ABI.

`PyLong_AsLongAndOverflow`/`PyLong_AsLongLongAndOverflow` report a directional
overflow flag without setting an exception. Ordinary signed/unsigned getters
raise OverflowError on out-of-range values; unsigned getters reject negatives.
`PyNumber_AsSsize_t` uses the index protocol and either clamps to ssize bounds
with a NULL exception argument or raises the supplied exception class.
`PyLong_AsSsize_t` and unsigned getters require actual integer objects.
Unsigned values retain correct truth, float conversion and equality/dictionary
key behavior, including values above the signed long-long maximum.

`PyIndex_Check` tests for integer/index support without calling a callback.
`PyNumber_Index` returns an owned exact integer. Custom fixed-size C types can
provide `tp_as_number->nb_index` or a heap `Py_nb_index` slot; tables are merged
for single inheritance and copied into owned type metadata. `PyType_GetSlot`
exposes the index callback. A wrong callback result raises TypeError, callback
errors propagate, and deprecated bool results are normalized after the warning
policy is applied. Signed long conversions, float conversion and argument
formats `i/l/L/n/d` accept index objects. Numeric table storage is declared for
source consumers; nb_index and nb_bool are supported, while other non-NULL
numeric slots are refused before type publication. Class-attribute replacement of `__index__`, other arithmetic
protocols and general builtin numeric subclassing remain unavailable.

Unicode objects own 1-, 2- or 4-byte native-endian character data, a character
count, capacity, cached hash and optional UTF-8 cache. `PyUnicodeObject` and
`PyASCIIObject` name that actual pyib layout; they are not CPython's compact or
inline representation. `Py_UCS1/2/4`, KIND/DATA/READ/WRITE, length and ASCII
metadata expose the stored characters. `PyUnicode_New`, FromKindAndData,
FromOrdinal and FromWideChar copy or initialize real character storage.
FromKindAndData narrows to the smallest kind that holds the input. Typed
constructors retain lone surrogates inside the C domain; strict UTF-8 export
raises UnicodeEncodeError for them. Invalid UTF-8 raises UnicodeDecodeError.
The copied native string bridge still accepts only strict UTF-8 values.

ReadChar, WriteChar, AsUCS4/AsUCS4Copy, Substring, Concat, Append/AppendAndDel,
Join and character-wise comparisons operate on that storage, including embedded
NULs and non-BMP characters. Latin-1 and ASCII encoding are strict; UTF-8
encoding/decoding supports only the strict error policy. The codec registry
and specialized encoding-error attributes are not supplied.
UCS4Copy results are released with PyMem_Free; AsUCS4 writes the supplied buffer.
UTF-8 export is cached and its borrowed pointer stays valid until object release.
WriteChar is for unique, unhashed construction objects; changing a string after
UTF-8 export is explicitly refused to preserve borrowed pointers. Unchecked
WRITE/DATA access is only for constructing unpublished strings, before caches or
hashes are observed. Unicode hashes use code points so different storage kinds
retain equal-value hash behavior. No Unicode builtin subclassing is enabled.

`_PyUnicodeWriter` owns a growable character buffer with position, capacity,
minimum allocation/character hints, and optional overallocation. Init, Prepare,
PrepareInternal, WriteChar/Str/Substring/ASCIIString/Latin1String, Finish and
Dealloc implement the Python 3.12 source surface used by NumPy's compatibility
wrappers. A readonly input is retained; further writes copy it before mutation.
Capacity and character-kind promotion preserve the existing prefix. Allocation
failure leaves the previous buffer intact, and Finish transfers or copies a
complete string and clears writer ownership. Buffer/data fields remain private
construction storage until Finish. Public Python 3.14 `PyUnicodeWriter_*`
wrappers are not declared by this Python 3.12 header; NumPy supplies its wrappers.

`PyObject_Str`, Repr and ASCII render None/bools, bounded integers, doubles,
Unicode, bytes, list/tuple/dict containers, exception instances and types.
Float text uses the existing shortest-round-trip formatter; quoting uses the
runtime's Unicode printability tables. Repr/str C slots are supported on static
and heap types, inherited and exposed through PyType_GetSlot. Invalid callback
results raise named errors. Generic custom instances use their C type name and
address. Native function/module/buffer-specific representations remain absent;
unsupported builtin C object types raise NotImplementedError. Python dunder
attribute replacement cannot rebuild slots and remains refused.

Containers retain the item being rendered across C callbacks. Recursive list,
tuple and dictionary representations use Py_ReprEnter/Leave and placeholders;
recursive conversion depth is limited to 128. Balanced guard calls retain and
release the tracked object. Dictionary resizing from a repr callback is refused
with RuntimeError; this does not implement every CPython mutation-during-repr
case. List callbacks may resize the list, and iteration uses its current length.

PyUnicode_FromFormat and FromFormatV handle literal ASCII, %% and d/i/u/x,
l/ll/z integer lengths, c/p, UTF-8 s, Unicode U, object S/R/A and Unicode-or-UTF8 V
conversions. Width, precision and integer zero padding follow the supported
CPython forms; string precision counts characters for object/Unicode inputs and
bytes for UTF-8 C inputs. UTF-8 formatting inputs use replacement for malformed
sequences, while typed Unicode decoding remains strict. Unknown conversions,
star widths, unsupported lengths and non-ASCII Unicode format literals are
explicitly refused. No object conversion reaches libc printf. PyErr_Format
uses the same object-aware parser after clearing the previous error indicator,
then installs the formatted Unicode error value. It retains the earlier plain-C
numeric length/conversion subset (including t/j/h and f/e/g) as an extension to
the Unicode format grammar. Formatting callback errors propagate instead of
being replaced with the requested exception class.

`PyBytes_FromObject` retains exact bytes, copies direct buffers in C order
(including strided memoryviews), or consumes an iterable of byte-valued integers
through `nb_index`. It refuses Unicode without an encoding and integer lengths;
this C API is distinct from the Python `bytes()` constructor. Iterator and index
errors propagate, and conversion holds each item across index callbacks.
`_PyBytes_Join` accepts contiguous buffer exporters, retains every item and its
buffer lease until copying completes, and releases earlier leases when a later
export fails. Empty and single-byte-string inputs follow CPython's value and
identity behavior. Resizing an input list during export raises RuntimeError.
Indirect buffers remain unsupported by the existing buffer implementation.

`_PyBytes_Resize` preserves the prefix and terminates construction storage with
NUL. No-op resizes and shared empty inputs are accepted; a size-changing resize
of nonempty bytes requires a unique reference. Failure clears the caller's
reference, including allocation failure. New growth bytes are unspecified until
the caller initializes them. `PyBytes_Concat` and ConcatAndDel copy contiguous
buffers, handle self-aliasing and shared left inputs, clear the left reference on
failure, and implement the latter API's stealing of the right operand.

`PyBytes_FromFormat` and FromFormatV implement the Python 3.12 byte grammar:
c/d/i/u/x/p/s/%, l/z lengths for d/u, ignored widths, and byte precision for s.
Numeric precision is ignored, zero string precision means unlimited, and an
unknown conversion copies the remaining format literally without consuming
further arguments. Literal and C-string bytes are preserved without decoding;
%c requires 0..255. Precision overflow and invalid NULL arguments are explicitly
refused. These APIs supply the bytes primitives used by NumPy's compatibility
writer; they do not expose a CPython PyBytesObject allocation layout, bytearray
objects or a codec registry.

Float layout and Unicode printability are shared pure helpers in
`runtime/format_number.c` and `runtime/unicode_printable.c`. They do not depend
on the tagged string table or generated-program globals. C-only embedding links
these object APIs from the runtime archive without section garbage collection;
the standalone protocol driver and upstream LAPACK native driver check that
boundary in addition to the compiled-Python comparisons.

`PyErr_NewException` creates owned heap exception classes with a default
`Exception` base or one supplied exception base. It copies class attributes,
supplies `__module__`, retains its base and supports construction with positional
arguments and an `args` tuple. The `args` property accepts supported iterables.
Builtin exception constructors are supported as well, including OSError/IOError,
EOFError, StopIteration, LookupError, ArithmeticError and RecursionError.
`PyErr_SetObject`, `PyErr_NormalizeException` and tuple-aware
`PyErr_GivenExceptionMatches` preserve instance/subclass identity and construct
owned exception arguments. Cause/context setters steal their incoming reference;
getters return a new reference. `__cause__`, `__context__`, `__traceback__` and
`__suppress_context__` expose the same state. Clearing a cause still suppresses
implicit context. Only None traceback assignment is supported: interpreter
frames and traceback creation are absent. Multiple inheritance, arbitrary
instance attributes, OSError's specialized errno/filename fields and namespace
protocol overrides remain unavailable. Exception cycles require explicit link
clearing because this refcounted C domain has no cycle collector. Unregistered native imports raise `ModuleNotFoundError`, a subclass of
`ImportError`. `PyCapsule_CheckExact`, pointer/hash typedefs and a minimal
`PyHeapTypeObject` containing `ht_type` support header-level consumers; CPython's
additional heap fields and inline protocol tables are not exposed.

`pycapsule.h` provides capsule pointer, name, context and destructor getters
and setters, plus `PyCapsule_Import`. Capsule names and context pointers are
borrowed; storing a Python object as context does not change its reference
count. NULL names, contexts and destructors are valid, and NULL getter results
for these fields do not set an error. Pointers must stay non-NULL: a failed
SetPointer leaves the old pointer intact. Mutating a capsule does not invoke
its destructor or free retired pointers. The destructor installed at final
release runs once and may read or update the capsule's current metadata.
Callers must keep borrowed names/data alive or release them in their destructor.

`PyCapsule_Import("module.attribute...", no_block)` imports the first component
through the registered native module loader, walks attributes and requires an
exact capsule name match against the whole requested path. Failed module
imports raise ImportError; missing attributes, non-capsule attributes and name
mismatches raise AttributeError. As in modern CPython, no_block is ignored.
The returned pointer is borrowed, so its exporting object's lifetime must
cover use of the data. This does not install NumPy's upstream `_ARRAY_API`
provider or add capsule values to the copied native-value bridge.
Tests compare mutation, borrowed references, destructor replacement/disablement,
error preservation and direct/nested imports with CPython, including C/C++
source linking and native sanitizer checks. NumPy allocator probes also check
capsule context and destructor lifetime while copied contexts retain policies.

`context.h` provides opaque Context, ContextVar and Token types with exact-type
checks. `PyContext_New`, `PyContext_Copy` and `PyContext_CopyCurrent` create
independent binding maps sharing references to their values. Enter/Exit switch
the calling OS thread's active context. Entering an already entered context,
or exiting a context other than the current one, raises RuntimeError.
`PyContextVar_New/Get/Set/Reset` support variable defaults, explicit lookup
defaults and owned lookup results. A missing binding without a default returns
success with a NULL output. Set returns a token retaining the previous binding;
Reset can restore an absent binding, works out of order, and consumes the token
once. Reused tokens raise RuntimeError; tokens from another variable or current
context raise ValueError. Context copies isolate binding changes while sharing
the referenced value objects, as in CPython.

Bindings are held strongly. Thread exit releases that thread's context stack;
ClearModules clears the caller's implicit context after all explicit contexts
have been exited. Calling ClearModules with an entered context raises an error
and leaves modules intact. External contexts and tokens retain their own
references. Object cycles still require explicit breaking. These C APIs do not
provide the Python `contextvars` module, context mapping/attribute protocols,
coroutine integration or a lock for concurrent C object access. Embedding hosts
must continue to serialize C API calls between threads.

`tracemalloc.h` exposes `PyTraceMalloc_Track` and `PyTraceMalloc_Untrack`. There
is no trace collector or start API: both return -2, CPython's documented
disabled-state result, without changing the error indicator. They can be called
while detached. No trace records, snapshots or successful tracking are claimed.
The Linux Python header selects `_GNU_SOURCE` before libc headers, matching
CPython's feature configuration and exposing `madvise` to NumPy's source.

The C source API provides the `Warning` hierarchy, including Runtime/User,
Deprecation/PendingDeprecation, Future/Import/Syntax/Unicode/Bytes/Resource and
Encoding warnings. `PyErr_WarnEx` emits a warning or returns -1 with the warning
as the error indicator. NULL category selects `RuntimeWarning`; categories
outside the Warning hierarchy are refused. Compiled calls have no interpreter
frames, so stack levels up to one use the synthetic `<pyib-capi>:1` location;
higher levels are refused. `PyErr_WarnExplicit` accepts a filename, line and
optional module, with a NULL registry. Non-NULL registries are refused.

Warnings use C stderr and support a single global `PYTHONWARNINGS` action:
`default`, `always`, `ignore` or `error`. Other filter specifications and Python
warning hooks are unavailable and refused. With no setting, the standard
ignored categories are suppressed, including DeprecationWarning outside
`__main__`. Default WarnEx emission is suppressed after the first occurrence
of a category/message pair at the synthetic location; ClearModules releases
this cache and its category references. Explicit warnings without a registry
do not retain suppression state. These APIs expect no pending error; a valid
warning request encountering one returns -1 and leaves it in place.

`PyErr_WriteUnraisable` reports a pending error with optional context, releases
the error references and clears the indicator so cleanup can continue. String
contexts are quoted; other contexts identify their type. Messages set through
`PyErr_SetString`, or custom exception instances with one string argument,
are displayed. Other exception values use an explicit unavailable-message
marker. No traceback, Python repr execution, redirected Python streams or
`sys.unraisablehook` is supplied. Tests compare warning categories/messages,
suppression, error actions and cleanup with CPython, accounting for the lack
of interpreter frames, and check native ownership under sanitizers.

`PyThreadState_Get`, `PyEval_SaveThread`/`PyEval_RestoreThread` and the
`Py_BEGIN_ALLOW_THREADS` macros track attachment to a thread-local state and
preserve its error indicator. Calling threads start attached for C embedding;
saved states cannot migrate to another thread. Restore without a preceding save,
double saves/restores and error/thread-state access while detached abort with a
diagnostic. Object/error APIs and pyib runtime calls require attachment; the
RAW allocation family and disabled tracing calls can run in a detached region.
This attachment bookkeeping does not supply a GIL or permit concurrent access
to C objects or tagged runtime tables.

`pythread.h` exposes native binary locks through PyThread_allocate/free_lock,
PyThread_acquire_lock and PyThread_release_lock. They use a pthread mutex and
condition variable to support blocking/nonblocking acquisition and release by a
different thread, matching the primitive non-owner semantics. Freeing a held
lock is allowed once all users/waiters have stopped. These functions work while
detached, preserve the Python error indicator and protect caller-owned C data;
they do not add a GIL or authorize concurrent access to C API objects. Timed
acquisition, Python thread creation and interpreter-managed thread APIs remain
absent. Allocation failure returns NULL without setting a Python exception.

`PyGILState_Ensure`/`PyGILState_Release` provide balanced callback attachment
scopes. They reattach the current thread's saved state, preserve its error
indicator, and restore its prior attachment when the scope ends. Nesting is
limited to 64 scopes; unbalanced releases, mismatched state tokens and releases
while detached abort with a diagnostic. `PyGILState_Check` reports attachment,
not possession of a lock. These APIs do not provide concurrent extension calls.
`PyOS_snprintf` and its `va_list` variant use C formatting, return the full
formatted length on truncation and terminate positive-size buffers. Invalid
NULL/zero-size arguments abort; sizes above `INT_MAX - 1` return a negative
result with an empty buffer.

`_PyTime_t` stores signed 64-bit nanoseconds. Seconds/milliseconds object
conversion accepts floats or the integer index protocol and checks range before
casting; NaN raises ValueError, and infinity/out-of-range values raise
OverflowError. NanosecondsObject requires an actual integer. Scalar nanosecond
round trips preserve the full signed range without routing through double.
Floor, ceiling, nearest/ties-to-even and away-from-zero rounding are implemented
for unit conversions. Add, microsecond scaling and MulDiv clamp on overflow;
MulDiv requires a nonnegative multiplier and positive divisor. Pure arithmetic
helpers do not inspect Python state and can run detached.

System, monotonic and performance-counter reads use POSIX clock_gettime;
performance-counter and monotonic reads share CLOCK_MONOTONIC. WithInfo variants
report the actual implementation, resolution, monotonicity and adjustability,
and raise on clock failure or range overflow. Unchecked reads work detached,
return zero on OS failure and clamp overflow. Successful reads preserve a
pending C API error. Deadlines use the monotonic clock; arithmetic additionally
saturates at signed limits outside ordinary timeout intervals. Wall-clock
values are Unix-epoch timestamps, while only differences between monotonic
readings carry meaning. These APIs supply NumPy's Python 3.12 compatibility
wrappers; newer public PyTime aliases are left to those wrappers. Timeval,
timespec and calendar conversion APIs, timed lock acquisition and signal
handling are not supplied by this subset.

An opt-in NumPy **source** API is shipped at `numpy_include_dir` from
`--capi-config`. Its `numpy/arrayobject.h` exposes only array type/data, dtype,
size, shape, strides, item/byte counts, contiguity and byte-order operations, source API initialization and thread
macros. Opaque objects in `runtime/capi_ndarray.c` own C-contiguous buffer
copies and export the buffer protocol. Five native dtypes, int32 C buffers and
complex128 C buffers are supported; structured, non-native-endian and read-only buffers
are refused. This header does not expose NumPy's `_ARRAY_API` capsule or
upstream object layouts. Unsupported source APIs remain absent declarations.
Metadata describes the owned C-contiguous copy after dtype conversion. Empty
copies have zero byte counts and zero strides. Shape and stride pointers are
borrowed until the array is destroyed and must not be modified by callers.

`pyib_capi.call_numpy(module, method, args_tuple[, kwargs_dict[, array_dtypes]])` converts native
array inputs to these objects and returns
`(result, positional_outputs, keyword_outputs_or_None)`. Mutated arguments are
copied into new native values. Original inputs and aliases are not shared;
each argument is copied independently. Ordinary `call` continues to use
memoryviews and returns only the method result. Extension C sources linked by
`PYIB_CAPI_MODULES` can include the shipped NumPy header; manually compiled
objects must select `numpy_include_dir` and the matching Python header together.
The optional dtype dictionary maps nonnegative positional indices or keyword
names to `"int32"` or `"complex128_pairs"`. Only array arguments may be annotated.
For `"int32"`, signed int64 input
is narrowed with per-element range checks; floats and overflow are refused
before calling the extension. Returned int32 buffers widen losslessly to native
int64 arrays. Native `np.int32` arrays are not introduced by this API.
For `"complex128_pairs"`, float64 arrays with a trailing axis of length two
carry real/imaginary pairs. That axis is removed when copying into a complex128
C buffer (PEP 3118 `Zd`, NumPy `NPY_CDOUBLE`). Complex buffer outputs become
float64 arrays with a trailing pair axis, including scalar and empty buffers.
This encoding does not add a native `np.complex128` dtype. Strided inputs are
gathered before interpreting pairs; wrong dtypes or pair shapes are refused.
`PyibArray_FromBufferType` exposes the checked conversion to C embedding hosts.
Dynamic array scalars from extension containers are unboxed before scalar
arithmetic, comparisons and `abs`; int64 scalars with magnitude above 2^53
are refused on that scalar path. Full arrays in these generic scalar paths
must use explicit native NumPy operations such as `np.add`.
Length and slicing of dynamically returned arrays dispatch to the array runtime
and retain array shapes and view semantics.

Omitted optional outputs retain their defaults, including when later parameters
arrive by keyword. Successful `O&` converters returning `Py_CLEANUP_SUPPORTED`
receive a cleanup call with a NULL object if a later conversion fails; cleanup
preserves the original exception. Successful parses transfer resource ownership
to the extension, as in CPython. Object outputs remain borrowed from the input
tuple or keyword dictionary.

Buffer argument formats `s*`, `z*`, `y*` and `w*` acquire contiguous buffer
leases. Text accepted by `s*`/`z*` is exposed as UTF-8; `z*` also accepts None.
`y*` accepts contiguous readable buffers, and `w*` requires writable storage.
The extension releases a successful lease with `PyBuffer_Release`; a later
argument-conversion failure releases earlier leases automatically.

`Py_BuildValue` supports `i/l/L/n/d/f/O/N/s/z/y`, string/bytes `#`
lengths, tuples, lists and dictionaries. `PyErr_Format` accepts plain C
scalar/string conversions; Python-specific `%R`, `%S` and `%U` are refused.

Executable mode statically links extension inputs declared through
`PYIB_CAPI_MODULES`, a JSON object mapping ASCII module identifiers to C/C++
source files, object files or static archives. It emits a registration unit for
`PyInit_<name>` and forces archive runtime linkage, preserving public C API
symbols that external objects reference. No extension code runs during
compilation (except when the user explicitly enables PGO training). Ordinary
package import discovery continues to reject extension binaries; scripts opt in
through the native `pyib_capi.call(module, method, args_tuple, kwargs_dict)`
entry point. The fourth argument is optional; omitting it or passing None
performs a positional call. Existing three-argument calls remain supported.

For example, build `tests/capi/extension.c` into a standalone executable:

```sh
cat > /tmp/capi_example.py <<'EOF'
from pyib_capi import call
print(call("capi_demo", "add", (12, 30)))
print(call("capi_demo", "summarize", ([1, 2, 3],), {"factor": 3.0, "label": "scaled"}))
EOF
PYIB_CAPI_MODULES='{"capi_demo":"tests/capi/extension.c"}' \
    ./target/release/pyib /tmp/capi_example.py /tmp/capi_example
/tmp/capi_example  # Prints 42, then the scaled summary
./target/release/pyib --capi-config
```

`--capi-config` prints JSON with `version`, `include_dir`, and
`runtime_archive`. The headers and archive are embedded and materialized on
demand, so external C builds need no original checkout or Python development
installation. Separately compile extension objects with `-I <include_dir>`;
objects must use this header rather than the installed CPython header.

The call boundary makes owned deep copies. Supported values are None, booleans,
integers, floats, text, bytes, lists, tuples and scalar-key dictionaries. Shared
identity and mutations do not propagate across the boundary. Native arrays also
cross as owned C-contiguous memoryview copies. Array shape and dtype are retained;
transposed and sliced inputs are gathered in logical C order. The five native
dtypes (float64, int64, bool, float16 and int8) are copied byte for byte, preserving
integer precision, signed zero and floating NaN bit patterns. NumPy scalar
buffers remain read-only; ndarray copies are writable. Returned typed
memoryviews become fresh native arrays; one-dimensional unsigned-byte `B` views
become native bytes. Unsupported formats, byte-swapped formats and incompatible
item sizes raise named errors. Compiled programs importing `pyib_capi` include
dynamic array dispatch even when they do not import `numpy`.

Recursion beyond 64 levels is rejected, including cycles. Scalar conversion
rejects integers that do
not fit signed 64 bits or cannot be represented exactly by pyib's double
payload. No pointers into pyib's collected tables escape into C objects. C API
errors can be handled inside an extension; an error escaping `pyib_capi.call`
prints its type/message and terminates with status 1, rather than entering
pyib's generated exception handlers.

The buffer surface includes `PyBuffer_FillInfo`, `PyBuffer_IsContiguous`,
`PyBuffer_GetPointer`, C/F/A-order contiguous copying, and
`PyMemoryView_FromObject`, `PyMemoryView_FromMemory` and
`PyMemoryView_FromBuffer`. Direct positive and negative strides, ranks up to 64,
scalar and empty shapes, read-only exports and contiguity flags are supported.
Memoryviews copy shape, stride and format metadata. `FromObject` retains its
exporter until the last view/export is released; `FromMemory` and `FromBuffer`
borrow raw storage, whose lifetime remains the caller's responsibility.
`PyibCAPI_MemoryViewFromCopy` instead owns its copied data. Buffer size, offset
and stride overflow are refused before pointer arithmetic. Suboffset-based
buffers remain unsupported.

Fixed-size custom types support static `PyTypeObject` declarations with
`PyType_Ready`, heap types from `PyType_FromSpec`/`PyType_FromSpecWithBases`,
single inheritance from object or a custom base marked `Py_TPFLAGS_BASETYPE`,
and `PyType_GetSlot`/`PyType_IsSubtype`. Construction dispatches `tp_new`,
`tp_alloc` and `tp_init`; instances can supply `tp_call`, attribute callbacks,
sequence/mapping/iterator/comparison/hash slots, and `PyBufferProcs` callbacks. Invalid layouts, inheritance cycles,
unsupported flags/slots and inconsistent callback results fail by name.

The abstract object APIs cover `PyObject_Get/Set/DelItem`, sequence indexing,
assignment, deletion and containment, sequence/list/tuple/fast conversion,
mapping string keys, dictionary copy/clear/delete/contains/key/value/item
snapshots, `PyObject_Type`, and instance/subclass checks against types or nested
tuples of types. Instance/subclass checks use the real C type hierarchy; unions,
virtual classes and Python metaclass hooks are outside this subset.
`PyObject_AsFileDescriptor` accepts a nonnegative C-int-sized integer or a C
object's `fileno()` result, with checked type/range/error propagation. It does
not add Python's file object implementation.

Custom types can provide `sq_length`, `sq_item`, `sq_ass_item`, `sq_contains`,
`mp_length`, `mp_subscript`, `mp_ass_subscript`, `nb_bool`, `tp_iter` and
`tp_iternext` through static tables or heap slots. Type readiness copies and
merges supported protocol tables, retaining bases for inherited callbacks.
Mapping subscripts take precedence for general indexing; sequence APIs dispatch
the sequence table. Truth uses nb_bool, then mapping length, then sequence
length. Sequence iterators own their source and become permanently exhausted
on IndexError or StopIteration. `PyIter_Next` clears StopIteration and preserves
other errors. Dictionary iteration detects size changes, but does not implement
CPython's complete same-size key-replacement detection. Changing protocol dunder
attributes on a ready heap type is refused because slots cannot be rebuilt yet.

`PySlice_New/Unpack/AdjustIndices/GetIndicesEx`, list slice APIs and generic
sequence slicing implement negative steps and clipped bounds. Builtin strings,
bytes, lists and tuples can be sliced; lists support replacement, extended
replacement and deletion. Replacement is snapshotted before mutation, including
self-assignment. A complete valid list is published before releasing removed
references, so reentrant destructors can inspect it. Index callbacks and
replacement iterators may resize the target; final bounds are adjusted after
those callbacks complete. Slices compare their components and are hashable when
all their components are hashable, matching the Python 3.12 source surface.

Rich comparison supports all six operations on bounded integers/floats, text,
bytes and list/tuple sequences, plus dictionary equality. Mixed integer/float
comparisons avoid rounding an integer before comparing it. Custom
`tp_richcompare` callbacks honor subtype priority, reversed operations and
NotImplemented fallback; the bool helper preserves identity shortcuts. Nested
container comparisons and tuple hashing are bounded. `tp_hash` and `PyObject_Hash` support
scalar, tuple and custom keys; dictionaries store the insertion hash and compare
only matching hashes. Overriding comparison without a hash makes a new custom
type unhashable. Integer and float hashes agree across equal numeric values.
Byte/text and tuple hashes are deterministic pyib algorithms, not CPython's
randomized hash values. Lists, dictionaries and source arrays are unhashable.
The copied native-value bridge retains its existing scalar-key restriction.

`PyDict_SetDefault` hashes once and returns a borrowed existing or inserted
value. `_PyDict_Pop` returns an owned stored value or fallback, removes the
entry before releasing its old key, and raises KeyError with the requested key
when no fallback was supplied. An empty dictionary does not hash its pop key.
Shared removal code updates the container before destructor callbacks run.
`PyErr_BadInternalCall`, its function-pointer form and the filename/line helper
raise SystemError for invalid internal arguments.

`PyDict_Merge` and Update accept a dictionary or an object with keys/getitem;
they do not accept a sequence of pairs through that interface. Dictionary
merges reuse stored hashes, and copying into an empty destination invokes no
hash/comparison callbacks. Mapping keys are materialized into a list before
applying updates; keep-existing mode skips getitem for keys already present.
`PyDict_MergeFromSeq2` consumes an iterable of two-element iterables, supports
first-value/last-value overwrite policies and retains entries applied before
a later iterator, pair-length, hashing or assignment failure. Update is the
replace-existing variant of Merge; any nonzero merge flag means replacement.

Insertion holds its key and value across callbacks, and pair updates retain
both operands while hashing. Dictionary key changes carry an internal version
counter. Mutation of an active exact-dictionary merge source from a callback
raises RuntimeError, including same-size clear/reinsert cases; this subset
does not reproduce every CPython merge-mutation scenario. Source value changes
and normal replacement of existing destination values remain supported. These
APIs use pyib's own opaque dictionary storage, with no CPython dict allocation
layout, split-key tables or public Python dict views.

`PyObject_New`, `PyObject_Init`, `PyType_GenericAlloc` and `PyType_GenericNew`
provide fixed-size allocation. Heap instances retain their type, and derived
types retain their base. A user-supplied heap-type destructor must free the
instance and release its type reference, following CPython's ownership rules.
The default destructor and inherited static-base destructor wrapper perform
this automatically. Static type metadata lives for the process.

`tp_methods` bind C functions to their receiver using `PyCFunction_NewEx`.
Bound methods retain the instance even after the creating reference is gone.
`tp_members` supports int, long, long long, Py_ssize_t, double, bool and owned
object fields, including read-only and `T_OBJECT_EX` semantics. Member offsets
are checked against the declared C layout. `tp_getset` supports C getters,
setters, deletion and closures. Instances have no arbitrary attribute dict;
heap types can store class constants but cannot replace the C descriptors.
Method, member and get/set tables and their closures must outlive their type;
heap types copy the specification's name and documentation strings.
The get/set attribute APIs dispatch these protocols without assuming the core
runtime's private object layout.

Custom buffer exporters participate in `PyObject_CheckBuffer`,
`PyObject_GetBuffer`, `PyBuffer_Release` and memoryview ownership. Release
callbacks run before dropping the exporter's reference. Returning a custom
buffer object through `pyib_capi.call` copies its supported dtype into a native
array or bytes value. Other custom objects remain inside the C extension and
are refused at the tagged-value boundary; opaque Python-level handles are not
implemented yet. Numeric/sequence protocols, variable-size layouts, builtin
subclassing, metaclasses, cyclic GC and multiple inheritance remain outside
this type subset.

Extension calls and the module registry are single-threaded; thread-local error
indicators do not make mutable objects or reference counts thread-safe. There
is no GIL, cyclic C-object collector, arbitrary Python
callback execution, dynamic extension loader,
the NumPy ndarray object/C API, or JIT extension linker. Release external
module/method references before calling `PyibCAPI_ClearModules` in an embedding
host; it breaks module/method cache cycles and clears registrations. Process
executables otherwise keep the cache until exit. Extension-created container
cycles must be broken explicitly.

The unchanged NumPy 2.5.4 `_dummy` build-configuration extension now compiles,
links and imports through this layer, matching CPython in both frontends. It
has no numerical methods. The unchanged LAPACK wrapper and its nine bundled
companion sources compile and statically link into standalone programs. A native
QR reconstruction/orthogonality check and the parameter-error callback match
the same sources built as a CPython extension. With NumPy's own headers, the
compiled Python entry point still refuses initialization because its ndarray
module and `_ARRAY_API` capsule are missing. Selecting pyib's NumPy source
header lets the same unchanged wrapper initialize and execute real QR
(`dgeqrf`/`dorgqr`), complex QR (`zgeqrf`/`zungqr`)
and real/complex least-squares solvers (`dgelsd`/`zgelsd`)
through `call_numpy`, returning mutated arrays as copied outputs. Tests compare
QR reconstruction, real/conjugate orthogonality, least-squares coefficients/ranks, workspace queries and errors with CPython in
both frontends. Complex least-squares combines complex128, float64 and int32
buffers in one call and uses the three query outputs to allocate its workspaces.
Tests include multiple right-hand sides, nonzero residuals, rank deficiency,
underdetermined minimum-norm solutions, zero rank and empty systems.
Core-array sources still fail compilation; full upstream
ndarray and NumPy C API support remain unavailable.
The unchanged `multiarray/alloc.c` translation unit now compiles against the
original NumPy headers. Selected raw/custom allocation and context-aware policy
paths also link and run through compiled Python in both frontends, matching
CPython. Section garbage collection removes unused ndarray-dependent helpers;
the complete object still references upstream `PyArray_Type`, and no ndarray
provider or `_ARRAY_API` capsule is supplied by this allocator probe.
See the [source build assessment](docs/numpy-capi-build.md) for exact blockers
and a reproducible probe using NumPy's own generated headers and compiler flags.
Native NumPy operations continue to use pyib's existing array backend.

```sh
cargo build --release
python3.12 tests/fuzz_capi.py
CC=clang PYIB_SANITIZE=1 python3.12 tests/fuzz_capi.py
```

The harness compiles the same extension source against CPython and this header,
compares executable output for C/C++ source, object and archive linkage, and
checks native
ownership, module state, error indicators across OS threads, buffers, integer
bounds, copied values, keyword binding, converter cleanup and explicit refusals.
It covers all optional-argument gaps, compares invalid-call exception types
against CPython, and checks source-only compilation and forced collection.
Array comparisons check all five dtypes, scalar/empty shapes, transposes, slices,
writable copies and retained buffers across collection. Native drivers check
exporter ownership, reverse/F-order traversal, metadata lifetime, parse failure
cleanup, exact int64/float16 bit preservation and unsupported-format refusals.
The comparisons require CPython development headers and NumPy. With sanitizers,
rebuild pyib using
`PYIB_SANITIZE=1 cargo build --release` first.

The custom-type fixture compiles as C and C++ against this header and as a
CPython extension. It compares static/heap construction, inherited methods,
member/property access, callable instances and custom buffer exports. Native
checks cover type/base ownership, bound-method and exporter lifetimes, heap
metadata copies, initialization failures and malformed layouts/slots. Failure
comparisons also assert that constructors and buffer exports release their
resources.

The multi-phase fixture compares ordered execution and persistent module state
against CPython. Native checks cover failed execution, destructor cleanup,
retry with fresh state, recursive initialization, invalid slots and inconsistent
return/error combinations. `tests/probe_numpy_capi.py` separately builds an
unchanged upstream NumPy module and records larger source compilation failures
only after their CPython control builds succeed.

## NumPy

pyib implements NumPy operations over its own array descriptors. The descriptor
owns dtype, shape, strides, buffer ownership and generation checks. Public names
should adapt to these operations rather than each implement an element loop.
The C API compatibility subset can import NumPy's empty `_dummy` configuration
extension, but does not support its numerical extensions; compiled NumPy
operations use the native interface below.

### Implement operation families

NumPy's [ufunc interface](https://numpy.org/doc/stable/reference/ufuncs.html)
separates elementwise operations from shape handling, casting and optional
outputs. That separation is useful for native implementation even when the
full NumPy interface is outside the supported subset.

| Family | Native interface | Where common behavior belongs |
| --- | --- | --- |
| Constructors | `pyib_numpy_array`, `pyib_numpy_full` | Scalar/sequence coercion, shape validation, dtype selection |
| Unary ufuncs | `pyib_numpy_unary`, `pyib_array_unary_into` | Coercion, broadcasting, masks, dtype policy, overlap, scalar kernel |
| Binary ufuncs | `pyib_numpy_binary`, `pyib_array_binary_into` | Scalar strength, promotion, broadcasting, masks, overlap and typed arithmetic |
| Reductions | `pyib_numpy_reduce`, `pyib_array_reduce` | Axis plan, retained dimensions, accumulation order/dtype, output and empty inputs |
| Array joins | `pyib_numpy_join`, `pyib_array_join` | Axis plan, shapes, promotion, casting, layout and sequential output writes |
| Matrix products | `pyib_numpy_matmul`, `pyib_array_matmul` | Core contraction, vector axes, batch broadcasting, calculation dtype and buffered output |
| Views | Slice, row, reshape and transpose descriptors | Strides, aliasing and keeping the owning buffer alive |

Unary operations now have one executable catalog:
[runtime/numpy_unary.def](runtime/numpy_unary.def). Each row declares a stable
opcode, public name, output dtype policy, floating kernel and integer kernel.
C expands the rows into its opcode enum, policy table and scalar dispatch.
`build.rs` generates Rust constants and registrations from those same rows.
Every public unary name uses one compiler emitter and the same runtime loop.
An alias adds a name without adding a kernel.

### Add a unary operation

1. Append one `NUMPY_UNARY_OP` row with the next opcode. Keep existing opcode
   numbers unchanged. Kernels receive one scalar named `value`.
2. Choose a policy: `SAME` preserves all five dtypes; `NUMERIC` preserves
   numeric dtypes and refuses bool; `REAL` promotes bool/int8 to float16 and
   int64 to float64, preserving floating inputs; `PREDICATE` returns bool.
   `SQUARE` preserves numeric dtypes and promotes bool to int8.
3. Supply an integer kernel that never rounds through double. Arithmetic that
   wraps must use unsigned operations, including negation of `INT64_MIN`.
4. Run the array fuzzer and add compiled examples or refusal cases when the
   operation has a special domain. The fuzzer reads the catalog's public name
   and invokes real NumPy independently; it does not copy native expressions.

For example, the `SIN` row supplies `sin(value)` and the `REAL` policy. Its
public registration, arity, array result tag, input coercion, strided traversal,
allocation and ownership are supplied by the shared implementation. A future
operation in this family does not need another Rust emitter or C element loop.

### Supported interface

Unary and binary calls accept Python numeric scalars, ndarrays, and rectangular
nested numeric lists or tuples. Kernels handle contiguous, strided and transposed
inputs with zero through 64 dimensions. The six stored dtypes are bool, int8,
int64, float16, float32 and float64. Python numeric sequences infer bool/int64/float64; sequences of NumPy scalar
values retain/promote their stored dtypes and integer bits. Ragged
and object sequences receive a named refusal.

`np.dtype`, `.dtype`, and callable `np.float16`, `np.float64`, `np.int8`,
`np.int64`, `np.bool_` values model native dtype metadata. Aliases include
`half`, `double`, `byte`, `int_`, and `bool`. Scalar constructors accept zero or
one argument, including supported numeric strings and arrays. Classes can be
aliased, stored in containers, and passed into functions. Dtype attributes are
`name`, `kind`, `char`, `num`, `str`, `itemsize`, `alignment`, `byteorder`,
`isnative`, `hasobject` and callable `type`; class attributes include `__name__`
and `__module__`. `array`, `zeros`, `ones`, `.astype`, and typed reductions
accept dtype instances, scalar classes, or supported names/codes such as `f2`.
Native byte-order prefixes are accepted; other byte orders are refused.

`np.load(path)` reads one `.npy` file (format 1.0, 2.0 or 3.0) whose dtype is
one of the six stored dtypes, in C or Fortran order, given a `str` or
`pathlib.Path`. The data is read straight into the array buffer; a Fortran file
loads as the transposed view of its C-ordered body, so shape and strides match
NumPy. An unreadable file raises `OSError` (NumPy's `FileNotFoundError` is a
subclass) and a malformed or non-`.npy` file raises `ValueError`, which is also
NumPy's answer for a pickle when `allow_pickle` is off. `.npz` archives,
structured, object or other dtypes and byte-swapped data stop with a message
naming them; keywords such as `mmap_mode` are not accepted.
`tests/fuzz_numpy_load.py` checks all of this against NumPy.

float32 stores four bytes and rounds every operation to single precision, as
NumPy's float32 loops do; float16 shares those single-precision kernels and
then rounds again into its buffer. Promotion is NumPy 2's: float32 with
float16, int8 or bool stays float32, with int64 or float64 becomes float64, and
a Python float or int scalar does not upcast it. Unary ufuncs call libm's
float functions, which NumPy's float32 loops match bit for bit on macOS arm64
for `exp`, `log`, `log10`, `tan`, `sqrt` and `power`; NumPy's own SIMD `sin`
and `cos` are within one ulp of libm's, and pyib keeps libm's. On x86 with
AVX2 or AVX-512, NumPy also takes `exp`, `log`, `log10` and `tan` (float32) and
`exp` and `power` (float64) to its own SIMD kernels, which differ from glibc's
by up to 3 ulp in float32 and 1 ulp in float64; glibc's are the closer ones.
`tests/fuzz_numpy_arrays.py` (`numpy_uses_simd_math`) therefore checks those
against the float64 result rounded to float32 -- within one ulp, two for
glibc's `log10f` -- and float64 `exp`/`power` within one ulp of NumPy, where
NumPy's kernels are in use; elsewhere they stay exact. Reductions are
single-precision pairwise sums; a reduction that casts (`dtype=np.float32` on
float64) sums each 8192-element iterator buffer pairwise and accumulates the
buffers, as NumPy's buffered iterator does. Printing measures shortest digits
in float32 and uses numpy's `10**min(8, finfo.precision)` cutoffs -- 1e6 for
float32 -- compared in float32. `np.load` reads `<f4`; safetensors F32 loads as
float32. `abs()` of any array is elementwise `np.absolute` (it used to return
the array unchanged). `tests/fuzz_numpy_arrays.py` covers float32 in every
dtype sweep plus 24,000 random float32 bit patterns for printing, and checks
`sin`/`cos` against the one-ulp bound; `tests/cases/numpy_float32.py` covers
the compiled surface.

Every ufunc is bit-identical to libm by default, and so to NumPy on the same
platform. Compiling with `PYIB_FAST_MATH=1` (read by the compiler, not the
built program) lets dense float64 `np.exp` use the platform's vector exp --
Accelerate's `vvexp` on macOS, loaded with `dlopen` beside the BLAS -- whose
results are within one ulp of libm rather than equal. Only inputs for which
libm raises none of the refused flags take that path (all at most 709, none
NaN), so the floating-point-warning refusal is unchanged; other inputs, other
layouts and platforms without a vector exp keep the libm loop.
`tests/fuzz_numpy_fast_math.py` checks both modes against NumPy.

Dense float32 `np.exp` keeps that bit-identity and still vectorizes
(`expf_dense` in `runtime/arrays.c`). glibc 2.27 and later compute `expf` in
double from a 32-entry table and a cubic; the runtime carries the same steps
and constants as a loop with no call in it. x86-64 glibc ships two builds of
the routine, one with fused multiply-adds (picked on CPUs with FMA and AVX2)
and one without, which round differently on two inputs, so both are written
out, and on first use the runtime keeps whichever reproduces this process's
`expf` on those two inputs and 256 more. If neither does, as under another
libm, the scalar loop runs. Both were compared with glibc 2.39's two builds
over all 2^32 floats, with no difference. Lanes outside |x| < 88 (overflow,
infinities, NaN, the subnormal band) take libm afterwards, except those below
glibc's underflow bound, which get the +0 glibc returns there. So the flags
pyib refuses (invalid, divide-by-zero, overflow) are raised exactly as
before; only underflow can be missing, and nothing reads it. It runs at 0.9-1.1x NumPy's time, against 4.6x for a call
per element. The other libm-backed float32 ufuncs are still that scalar loop.

`from safetensors.numpy import load_file` is native: `load_file(path)` returns a
dict of tensor name to array, keys in sorted order, reading the format's JSON
header and each tensor's bytes directly (`runtime/array_bridge.c`). F64, F32,
F16, I64, I8 and BOOL load as themselves. BF16, other integer widths and the F8 formats stop with a
message naming the dtype. Read failures raise `OSError`, malformed headers or
offsets `ValueError` (the package raises its own `SafetensorError`). The dict's
values are untyped to the compiler; see the next paragraph for how they are
used.

A value the compiler cannot type may still be an array at run time -- a
`load_file` dict value, or a list element returned through one of two helpers.
In a program that uses arrays, arithmetic operators and `@` on such a value
test the operands' runtime tags and send arrays to the same entry `np.add` uses;
array attributes (`.T`, `.shape`, `.dtype`, ...) and methods (`.reshape`,
`.sum`, `.copy`, ...) branch the same way, with other values keeping their own
path. So does a slice, `x[a:b]`: an array takes the array view, where before
it reached the list machinery and was sliced as a list row. A method name another builtin also has (`copy` is a set's too) checks the
tag before using that builtin, so a wrong type stops with a message instead of
reading another table. Comparisons branch too. The lattice types an
`==`/`!=`/ordering with an untyped operand `Top` rather than `Bool` in such a
program, since the answer may be an array of bools, and the emitter tests the
operand tags: an array goes to `pyib_value_array_compare`, which broadcasts a
number, list or tuple as `np.equal` would, answers all-False/all-True for `==`/`!=`
against anything else, and raises NumPy's TypeError for an ordering against a
string or `None`. The scalar side is the ordinary comparison, and the two join
after the instruction (`pending_compare_join`). An operand still `Bottom` at
the fixpoint -- a subscript of an untyped container claims nothing, so
`values[0][0] >= 3` stays there -- widens the result to `Top` the same way,
but only once the passes have converged, since during them `Bottom` also
means "not reached yet" and a loop comparison widened early could not narrow
again; the passes then run once more. A comparison still typed `Bool` that
meets an array at run time stops with a message asking for an
`np.array(...)` wrap. `tests/cases/untyped_arrays.py` and
`tests/cases/numpy_untyped_compare.py` cover each path. Iteration (`for v in x`, comprehensions, `list`, `sum`) and
`len` test the tag too in every program with arrays: an array walks its leading
axis, NumPy scalars or row views, and `sum` adds ndarray elements with `+`.
Before, the counted loop and `len` read the array id as a list id unless the
program imported `pyib_capi` (`tests/cases/untyped_array_iteration.py`).

`repr` of an array -- `repr(a)`, `!r`, an element of a printed container --
is `array([...])` as NumPy writes it: `, ` separators, continuation lines
hanging under the first element, `,` plus a newline per remaining axis between
rows, and `shape=`/`dtype=` extras for empty, summarised or non-default-dtype
arrays (`pyib_array_format_repr`, a port of `_formatArray`). It used to print
the `str` form. `tests/fuzz_numpy_array_repr.py` compares 16,000 lines against
NumPy.
`tests/fuzz_safetensors.py` checks it against a pure-Python reader.

Public names are `negative`, `positive`, `absolute`, `abs`, `sqrt`, `exp`,
`sin`, `cos`, `tan`, `tanh`, `log`, `log10`, `floor`, `ceil`, `square`,
`isfinite`, `isnan` and `isinf`. `tanh` computes in double for every dtype,
float32 included: glibc's `tanhf` is up to 2 ulp from the rounded double
result, and NumPy's own float32/float64 SIMD `tanh` on x86 is within one ulp
of it, so the fuzzer holds float32 `tanh` to that bound like `exp` and `tan`. Predicates produce bool. `floor`/`ceil` preserve integer and
bool dtypes. Real math on bool/int8 produces float16; `square(bool)` produces
int8. Bool negation/positive remain invalid operations in NumPy. Integer
arithmetic wraps in its stored width; int64 kernels retain all stored bits.
Half kernels compute in float32, then round into actual two-byte half buffers.
Printing uses NumPy 2.5's dtype-specific notation and shortest half decimals.

#### Scalars and zero dimensions

`np.array(1.0)`, `np.zeros(())`, `np.ones(())` and `.reshape(())` create 0-D
ndarrays with shape `()`, ndim 0 and size 1. Their `.T` and `.copy()` preserve
zero dimensions. Empty-tuple indexing (`a[()]`) extracts a NumPy scalar;
`a[()] = value` writes a 0-D ndarray. `.item()`, `float(...)` and `int(...)`
extract Python scalars. These extractions obey pyib's double-payload integer
limits; stored int64 values and NumPy scalar operations retain their bits.
`len` and ordinary integer indexing of 0-D inputs are
errors rather than accessing an absent axis.

A ufunc's 0-D result is a NumPy scalar unless an ndarray is supplied as
`out`. Scalars share typed 0-D descriptors internally, preserving dtype,
shape, numeric operations and scalar `str`/`repr`. Integer indexing returns
a typed scalar for a one-dimensional array and a view for higher ranks.
Indexing, slicing or assigning into a NumPy scalar raises what NumPy raises
(IndexError "invalid index to scalar variable.", or the item-assignment
TypeError) before the index is read (`tests/cases/numpy_scalar_index.py`). Tuple
integer indices may select a scalar or a partial view; element assignment accepts
Python or NumPy scalars. Row, fancy, and boolean-index assignment remain unsupported. Passing an output keeps its ndarray
identity, including a 0-D output.

`a op= b` with `a` an array writes into `a` through the ufunc's `out`
(`emit_array_inplace`, `pyib_numpy_binary` with `out=a`): aliases see the
change and NumPy's same-kind output casting applies (a violation stops
rather than raising UFuncTypeError). With only the right side an array,
`x += a` rebinds `x` to `x + a`. `a[rows, cols]` with an integer array (or
list, or int) for every axis gathers into a 1-D array (`advanced_tuple_index`).
`a.argmax()`/`a.argmin()` are `np.argmax`/`np.argmin` on the receiver. An int
operand that may be a bigint (`Tag::Integer`, `step + 1`) is an int to the
array arithmetic, with a bigint refused at run time
(`tests/cases/numpy_inplace_indexing.py`, `tests/cases/hf_training_loop.py`).

#### Output buffers and masks

Unary calls support a second positional output; binary calls support a third.
Both accept `out=`, including `None`,
`(array,)` and `(None,)`. `where=` accepts Python numeric scalars, numeric
sequences, or bool ndarrays. An existing non-bool ndarray mask is refused by
NumPy's safe-casting rule. Input, mask and output broadcast across trailing
axes; the output must have the full broadcast shape. Default `same_kind`
casting allows integer results in floating buffers and narrowing within a kind,
but forbids floating results in integer/bool buffers.

Masked-off cells never execute their kernel and supplied outputs retain those
cells' previous values. A temporary result and mask snapshot protect
input/output/mask overlap, including shifted slices and transposes. Newly
allocated masked-off cells have unspecified contents in NumPy; pyib initializes
those cells to zero. Observe only selected cells or supply an initialized out.

```python
x = np.array([0.0, 1.0, 0.0, 2.0])
out = np.ones(4)
result = np.log(x, out=out, where=[False, True, False, True])
# result is out; zero inputs are never passed to log.
small = np.square([True, False])       # int8
half = np.sin([True, False])          # float16
scalar = np.sin(np.array(1.0))        # shape (), float64
```

Ufunc dtype/casting overrides, first-class ufunc objects and ufunc methods such
as `.reduce` remain unsupported.
Floating warning/settings machinery is also outside the subset: invalid,
division-by-zero and overflow from an executed kernel or output conversion
produce a named refusal. Ordinary inexact/underflow flags are ignored and the
caller’s floating environment is restored. Quiet NaN/Inf predicates work.
NumPy 2.5's warning for `where` without explicit `out` is not emitted by pyib.

### Binary ufuncs, axes and views

Public binary names are `add`, `subtract`, `multiply`, `divide`, `true_divide`,
`floor_divide`, `power`, `equal`, `not_equal`, `less`, `less_equal`, `greater`,
`greater_equal`, `maximum`, `minimum`, and `remainder`/`mod` (also the `%`
operator and `%=`). `remainder` is NumPy's `npy_divmod` modulus, which is
Python's: `fmod` moved onto the divisor's side when the signs differ, a zero
result carrying the divisor's sign, NaN for a zero float divisor; an integer
zero divisor is refused as integer floor division is, and bool operands give
int8. `bitwise_and`/`bitwise_or`/`bitwise_xor` (`&`, `|`, `^` and their
in-place forms) take bool and integer arrays (bool stays bool) and refuse
floats with NumPy's message; `~`/`invert`/`bitwise_not` is logical negation on
bool and two's complement on integers. `logical_and`/`logical_or`/
`logical_xor`/`logical_not` combine each operand's truth and always give bool.
Python's `bool`, `int` and `float` are accepted as dtypes (bool, int64,
float64). `maximum`/`minimum` propagate NaN
with NumPy's `(a >= b || isnan(a)) ? a : b` rule, using the quiet comparison so
no floating-point flag is raised.

`argmax`/`argmin` (`axis`, `keepdims`), three-argument `where`, `tril` (`k`)
and `var` (`axis`, `ddof`, `keepdims`) are separate entries in
`runtime/array_bridge.c`. `where` applies the same weak-scalar promotion as the
binary ufuncs. `var` follows `numpy/_core/_methods.py::_var` step by step -- a
keepdims sum divided by the count, the deviations, their squares, a second sum,
a division by `count - ddof` -- in float64 for integer input and float32 for
float16, so it rounds exactly as NumPy does. `where(cond)` (nonzero),
`argmax(out=)` and `var(dtype=/out=/where=)` are refused by name.
`round`/`around` (and `ndarray.round`) are NumPy's `rint(a * 10**d) / 10**d`.
Indexing with an integer array or list gathers along axis 0, and a boolean mask
selects (`a[a > 0]`); both are copies, as in NumPy, with its IndexError
messages. `np.ndarray` is a class value for `isinstance`.
`triu` (`k`) is `tril`'s mirror. `full(shape, fill_value, dtype=None)` takes
its dtype from the fill value (bool, int64, float64) as NumPy does for a
scalar; `full_like`, `zeros_like` and `ones_like` keep the source's shape and,
unless one is given, its dtype. `std` is `sqrt` of `var`'s result, which is
NumPy's `_std`; `ndarray.var`/`.std` are the module functions. `transpose(a,
axes=None)` / `a.transpose(*axes)` and `swapaxes(a, i, j)` / `a.swapaxes` are
views with the axes permuted (negative axes, NumPy's repeated-axis and
out-of-bounds messages). `split(a, sections_or_indices, axis=0)` returns a list
of views along the axis: an integer must divide it evenly, a list of indices
cuts at each, clipped like a slice. A list operand's view is copied out, since
the temporary array it reads is released.
`expand_dims(a, axis)` and `squeeze(a, axis=None)` / `a.squeeze(axis=None)`
are views too, built by `pyib_array_strided_view`: an inserted axis has stride
0, as `None` indexing gives it, and `axis` may be an integer or a tuple, with
NumPy's repeated-axis, out-of-bounds and "size not equal to one" messages.
`broadcast_to(a, shape)` is the one that differs from NumPy: NumPy returns a
read-only view with stride-0 axes, and the runtime has no read-only arrays, so
it returns a copy. Reads agree; a write into the result, which NumPy refuses,
succeeds and leaves `a` alone. Its two failure messages are NumPy's.
`isclose(a, b, rtol=1e-05, atol=1e-08, equal_nan=False)` and `allclose` (a
Python bool) are NumPy's `|x - y| <= atol + rtol * |y| & isfinite(y) | x == y`,
computed in float32 when every array operand is float32 (a Python number is a
weak operand and doesn't widen it), float64 otherwise, with contraction off so
`atol + rtol * |y|` rounds twice as NumPy's does. float16 operands are compared
in float32, so a value right at the tolerance can differ.
`argsort` (`axis`, default -1, or `None` to flatten) is a stable merge sort
with NaN last. Every `kind` sorts stably: NumPy leaves the order of equal
elements unspecified for its default quicksort, so on ties the two can differ,
while `kind="stable"` matches exactly. `np.nan`, `np.inf`, `np.pi` and `np.e`
are float constants. A 0-d integer array used as an index (`a[np.argmax(a)]`)
is the int it holds. The shared ufunc traversal supplies `out`, `where`,
broadcasting and overlap protection. Python scalars follow weak promotion:
float16 arrays with Python numbers retain float16; Python integers outside
int8 bounds are refused. Strong int64/float16 operands promote to float64.
Integral comparisons retain all stored int64 bits.

Module functions and ndarray methods share `sum`, `mean`, `min`, `max`, `any`
and `all`; module aliases include `amin` and `amax`. `axis` accepts an integer,
negative integer, tuple, empty tuple, or `None`. `keepdims` retains reduced axes
as size one. Sum and mean support `dtype`. An `out` ndarray must have exactly
the result shape and keeps its identity, including overlapping input views.
Sum widens bool/int8 to int64 by default; integer/bool mean produces float64.
Float accumulation follows NumPy's contiguous inner chunks and pairwise order;
float16 sum rounds between chunks, and default float16 mean accumulates in
float32. Empty sums, any, and all use their identities. Empty min/max are
refused; empty mean's warning machinery remains unsupported.

A basic index may hold one Ellipsis (`x[..., :2]`, `x[1, ..., 2]`), which
stands for as many whole slices as the other parts leave axes, and `None`
(`np.newaxis`) in an integer position, which adds an axis of length one and
stride zero (`mask[:, None, None, :]`). The bridge hands `...` over tagged; it
loads as the string `"Ellipsis"`, which is what printing it shows, and the
lowering remembers which values it is: in an `IndexTuple` an Ellipsis axis is a
slice whose three parts are the same value, a shape no `BUILD_SLICE` produces.
A folded constant tuple (`x[..., None]` is one `LOAD_CONST`) is expanded by the
subscript. `x is Ellipsis` and `...` outside an index are not modelled.

Shapes and element strides cover 64 axes. `.shape`, `.strides` (in bytes),
`.ndim`, `.size` and `.itemsize` expose their metadata. `.T` reverses every axis
without copying. `.reshape` accepts a shape tuple/list or separate dimensions,
including one inferred `-1`. Compatible contiguous or strided blocks share
storage; incompatible views are gathered into a copy. Positive-step slicing selects the leading axis.
A tuple of integers and positive-step slices -- `w[:, a:b]`, `x[i, j:k, ::2]`
-- is NumPy basic indexing and returns a view: an integer drops its axis, a
slice keeps it clamped as Python clamps a sequence slice, and axes past the
tuple are kept whole (`pyib_array_basic_index`). It lowers to one
`Inst::IndexTuple`, three values per axis, and omitted bounds are recognised
by their runtime `None` tag, so a `None` held in a variable is omitted too.
Because the result is always a view or a stop, the container may be untyped
(a `load_file` value) and is checked at run time; escape analysis records the
view against its container. A negative step, a boolean or non-integer index,
too many indices, and assignment through such an index (`w[:, 0] = v`) are
refused by name. `tests/cases/numpy_multi_axis_slices.py` checks them against
NumPy.
All elementwise broadcasting aligns trailing axes, including singleton and
empty dimensions. Array text retains NumPy's spacing, row wrapping and corner
summaries at higher ranks.

Structured, complex, object, float32 and other stored dtypes, newaxis/ellipsis,
negative-step and assigning slices, fancy indexing, custom transpose
permutations, other linear algebra, and reductions with `initial`/`where`
remain future families.
Their shape or iterator behavior should get a dedicated shared operation rather
than be squeezed into elementwise kernels.

### Array joins

`np.concatenate` (alias `np.concat`) joins along an existing axis;
`np.stack` inserts a new axis. Both accept lists/tuples of array-like inputs or
an ndarray interpreted as a sequence along its leading axis. Stack accepts
scalar inputs. Concatenate accepts `axis=None` to flatten all inputs in logical
C order, including scalars. Ordinary axes may be negative; shapes must match
outside the join axis, and stack inputs must have identical shapes.

Both support a positional/keyword `axis` and `out`, plus keyword-only `dtype`
and `casting`. An output must have exactly the resulting shape and preserves
its identity and strides. `dtype` cannot be combined with `out`. All five
stored dtypes participate in strong promotion. Cast rules `no`, `equiv`,
`safe`, `same_kind` (default), and `unsafe` are checked against every input,
including empty inputs. Unsupported dtypes and casting warnings receive named
refusals. Stored integer bits never pass through double for integer copies.

Fresh results own a separate buffer. Their axis layout follows the input
strides with a C-order preference when inputs disagree; empty results have
zero strides. Joining into `out` follows NumPy's sequential operand writes:
each operand is gathered before its writes, while later operands can observe
earlier writes through aliases. This differs from the ufunc loop's complete
input/mask snapshot.

```python
x = np.arange(6).reshape(2, 3)
a = np.concatenate([x, x], axis=1)        # shape (2, 6)
b = np.stack([x, x], axis=-1)             # shape (2, 3, 2)
c = np.concatenate([x.T, [9]], axis=None) # logical flatten, shape (7,)
```

The common join plan is the place to adapt future `vstack`, `hstack` and
`column_stack` entry points; they should normalize operand shapes and axes
before calling it, rather than duplicate element-copy loops.

### Matrix products

`np.matmul(a, b, out=None, *, dtype=None, casting='same_kind')` and `a @ b`
share a contraction plan. Inputs may be ndarrays or rectangular numeric
lists/tuples. Both inputs need at least one dimension. Vector/vector returns a
typed NumPy scalar; matrix/vector and vector/matrix omit the corresponding
size-one result axis. Matrix batches broadcast along their preceding axes,
including singleton/empty dimensions and ranks up to 64. The contraction
dimensions must agree. Strided and transposed inputs use their logical values.

The calculation dtype follows strong promotion unless explicitly selected.
The six stored dtypes and all five casting rules are supported. float32
products go to `cblas_sgemm` -- or `cblas_sgemv` for a matrix-vector product --
when BLAS takes them and otherwise accumulate in single precision. Like
float64, a float32 right operand that is `.T` of a contiguous matrix is read in
place (`sgemm` with a transposed operand, `sgemv`, or a single-precision dot
per cell) and the OpenBLAS output check replaces the input scan; gathering it
went through the generic element accessor, 260 ms per GPT-2 vocabulary
product against 3.5 ms in place. Integer
products/sums wrap in their calculation dtype; bool uses AND products and OR
accumulation. Half products accumulate in float32 and round once to float16.
Float64 gathers strided inputs once, except a right operand that is `.T` of a
contiguous matrix, which is read in place as its transpose: a gather would
copy the whole matrix on every product (309 MB per call for GPT-2's
`h @ wte.T`). Sufficiently large products go to an optional LP64 CBLAS
backend -- `dgemm` (transposed right operand included) for matrices, `dgemv`
for matrix-vector products when the library has it. macOS uses Accelerate;
Linux probes OpenBLAS, then the system `libblas.so.3` only if it identifies as
OpenBLAS, BLIS or MKL. On Debian/Ubuntu without OpenBLAS that name is netlib's
reference BLAS, which measured slower than the native kernel at every size:
square products of 256/512/1024 took 4/32/260 ms against 1/15/189 ms native,
and GPT-2's (16, 768) @ (768, 64) head projections 84 ms against 25 ms per
forward pass (2026-11-24, WSL2, x86-64). Small matrices, unavailable libraries,
nonfinite inputs and potentially overflowing contractions use the tiled native
kernel. BLAS worker threads cannot report floating-point flags, so how a
nonfinite or overflowing product is kept off BLAS depends on the library. For
OpenBLAS the product runs first, and a NaN or inf anywhere in its output sends
it to the native kernel, which recomputes it and raises the usual refusal; the
call itself is made flag-neutral. This relies on the library carrying NaN and
inf through every term, `x * 0` included, which was verified for OpenBLAS
0.3.26 and which netlib's reference `dgemv` does not do. Every other library
has both inputs scanned for their largest magnitude before the call. That
scan is an extra full pass over the matrix: for GPT-2's (50257, 768) @ (768,)
vocabulary product it made pyib 1.9x NumPy's time, and checking the output
instead brought it to parity. `tests/numpy_support/check_backend.py` covers
both guards.
Both paths retain float64 precision; accumulation order can differ in
the last few bits between backends. Numerical differential tests use a tolerance
only for non-exact float64 contraction inputs; exactly representable, integer,
bool and half cases are compared exactly. Vector contractions -- a dot product,
each row of a matrix-vector product, each cell against a transposed operand --
use a native 16-lane reduction, with hardware FMA where available. This avoids
a separate input scan and keeps floating-point status on the calling thread.
A vector-matrix product walks the matrix by rows, each cell still accumulating
in increasing order.

`out` retains its identity, accepts a one-entry tuple, and may add broadcast
batch dimensions. Its core dimensions must match, and it cannot reduce batch
dimensions. The calculation dtype is resolved independently of `out`.
The full result is buffered before any output writes, protecting overlapping
inputs across batches. Fresh outputs own their buffer, keep core axes in
C-order and choose batch stride order from the inputs. Empty contractions
produce zeros. Scalar/0-D inputs, `@=`, `where`, alternate core axes/signatures,
explicit memory-order options and floating-point warning handling are refused.

### NumPy validation and kernels

Contiguous float64 arithmetic and unmasked ufuncs dispatch outside the element
loop. Binary broadcasting walks contiguous inner rows and advances outer
coordinates without integer division; independent contiguous
`out` buffers can be written directly, while overlapping inputs retain a
temporary snapshot. Contiguous float64 reduction chunks use direct buffer
access with the same pairwise summation order. One-dimensional float64 views
use their strides directly, avoiding temporary gathers for arithmetic and
unmasked ufuncs. Other dtypes, masks and layouts retain the general kernels.
Owned array buffers also contribute to the collector's allocation budget, so
large temporary results are reclaimed at existing safepoints sooner.

The compiler also fuses `(array * python_float) + array` when the intermediate
is used only by the addition and plain loads/constants separate the operations.
Calls, mutations, escaping intermediates, generators and exception-handler
blocks retain eager evaluation. Equal-shape float64 contiguous arrays and 1-D
views compute one output in one pass. Other dtypes/layouts use the ordinary
two-operation kernels, preserving weak scalar promotion and half rounding.
The fused loop retains separate multiplication/addition rounding, rather than
contracting into an FMA. `float(a[i])` and `int(a[i])`, where the element is
read by nothing else and the index is an integer, read the element straight out
of the buffer instead of building a NumPy scalar for the conversion to read
back; the bounds check, the refusal of a 2-D row and the int64 range check are
unchanged. A scan over GPT-2's 50,257 logits went from 14 ms to 0.2 ms.
`PYIB_DISABLE_NEW_OPTIMIZATIONS=1` disables both compiler rewrites for
comparisons.

The default `PYIB_NUMPY_BACKEND=auto` discovers BLAS once on the first eligible
matrix product and falls back to native kernels if none is available.
`PYIB_NUMPY_BACKEND=native` disables BLAS. Set `PYIB_BLAS_LIBRARY` to an explicit
shared-library path to use another LP64 implementation; a missing library,
missing `cblas_dgemm`, or an OpenBLAS ILP64 configuration is refused when an
eligible product first loads it. These settings apply when the generated
executable or JIT program runs. No NumPy/CPython dependency is introduced.
BLAS thread counts follow the library's own environment settings.

Measure computation separately from Python imports and process startup with:

```sh
cargo build --release
python3.12 benchmarks/numpy/bench.py
# Interleave an older compiler build to measure an optimization:
python3.12 benchmarks/numpy/bench.py --baseline /path/to/old/pyib
```

The benchmark uses identical float64 workloads for native pyib and installed
NumPy, checks result checksums, and saves repeated samples under
`tests/.bench_artifacts/numpy_compare/current`. Result allocation and loop
overhead are included; compilation, input setup and imports are excluded.

Dated NumPy performance results are in [historical measurements](#numpy-performance-record).

`tests/cases/numpy_ufuncs.py` checks public imports/aliases, sequence coercion, dtypes,
predicates, wide integers, views, independent outputs and repeated allocation.
`tests/cases/numpy_options.py` adds scalar/0-D extraction, output identity, masks,
broadcasting, dtype promotion and overlapping views. The new `numpy_dtypes.py`,
`numpy_binary.py`, `numpy_reductions.py`, and
`numpy_ndim.py` cover dtype, elementwise, reduction and dimensional support.
`numpy_join.py` covers joins, casts, layout, sequential aliases and output identity.
`numpy_matmul.py` covers vector/matrix/batch products, casts, empty dimensions,
wide integers and buffered output aliases. These run in the executable
and archive/bitcode JIT suite with GC stress.
`numpy_fusion.py` covers dtype/layout fallbacks, explicit multiply/add rounding,
observable intermediates, mutations and handler blocks. The JIT suite checks
that the runtime call appears only in eligible expressions and that disabling
the compiler rewrite restores eager emission.
`tests/fuzz_numpy_arrays.py` exercises every catalog row against NumPy 2.5.2,
including zero-length inputs, views, transposes and masked outputs. Random
three- through six-dimensional programs check every reduction, exact element
values, binary broadcasting and masked aliasing; fixed cases reach 64 axes and
summarized layouts. Random join and matrix-product programs compare layouts, casts, zero axes and
output buffers; fixed cases observe mutations through overlapping outputs. It checks
all 65,536 half bit patterns as single-element arrays and 0-D values, and checks
named refusals before a zero-trip loop can hide an invalid operation.

Run with a Python interpreter that has NumPy installed:

```sh
RUSTFLAGS='-D warnings' CFLAGS='-Werror' cargo test -- --test-threads=1
cargo build --release
python3.12 tests/fuzz_numpy_arrays.py
python3.12 tests/numpy_support/check_backend.py
python3.12 tests/run_jit.py
```

The standalone C fuzzer accepts `CC` and `CFLAGS` for compiler selection and
sanitizers. Make sanitizer findings fail the process; the harness compares
successful runs' output and checks nonzero exit codes:

```sh
CC=clang \
CFLAGS='-fsanitize=address,undefined -fno-omit-frame-pointer -fno-sanitize-recover=all' \
ASAN_OPTIONS=detect_leaks=0 \
python3.12 tests/fuzz_numpy_arrays.py
```

The standalone driver does not tear down its global descriptor tables on exit,
so this check disables exit-time leak reporting. The versioned-bytecode checks
can compile the same NumPy fixture
with CPython 3.12–3.15 and compare with a NumPy-enabled reference interpreter;
NumPy is not needed by the bytecode extraction subprocess.

## Tkinter

Tk is linked through its C ABI, rather than reimplemented or accessed through
CPython's `_tkinter` extension. `runtime/tcl.c` owns the interpreter and builds
commands as Tcl object lists; `src/compiler/tk_builtins.rs` marshals supported
Python calls. Tcl objects need explicit reference lifetimes across evaluation
and reentrant callbacks. Strings use their byte length, not `strlen`.

GUI programs require the Tcl/Tk shared libraries and script directories at
runtime. Build probing provides named no-Tcl stubs when headers/libraries are
unavailable. Ordinary generated programs must retain independent native links;
the Tcl differential harness checks this for archive and bitcode outputs.

`tkinter.Tcl()` with no arguments creates a real interpreter without
calling `Tk_Init`. Use an explicit master for variables in a Tcl-only program:

```python
import tkinter as tk
root = tk.Tcl()
value = tk.StringVar(master=root, value="initial")

def changed(name, index, operation):
    print(name, index, operation)

token = value.trace_add("write", changed)
value.set("updated")
print(value.trace_info())
value.trace_remove("write", token)
```

`trace_add` returns an opaque string. `trace_info` returns a list of
`(mode_tuple, callback_name)` tuples. Modes can be strings, lists or tuples;
trace add/remove also accept their Python keyword parameters. Callbacks receive
all three Tcl arguments. Functions, captured closures, variadic functions and
ordinary callable instances are retained as values, rooted for collection, and
released when their Tcl command is deleted. Removing an executing trace keeps
its captures alive until that invocation returns. Nested callbacks restore the
calling closure's context.

StringVar supports explicit master/value arguments, embedded NULs, Unicode and
Tcl scalar formatting. Numeric Variable classes still need their own defaults
and conversions. The bridge admits one interpreter per process; additional
interpreters, Tcl factory options and widget construction under Tcl-only mode
are refused. Trace callback exception reporting is also a named refusal until
Python's reporting behavior is implemented. Broader GUI behavior remains in
the [roadmap](#roadmap).

### GUI verification scope

`tests/tk_support/gui_windows.py` opens a root and child window. It checks
mapping/dimensions, Label/Entry/Button/Checkbutton/Radiobutton/Listbox/Scale/
Scrollbar classes, contents, button callback invocation, variable traces,
withdraw/deiconify, child destruction, root destruction and main-loop return.
Window dimensions are integers; querying existence after child destruction
returns false, and root slot zero remains reserved after destruction.

On 2026-10-15, all eight AOT/JIT × archive/bitcode × GC-stress modes matched a
real CPython 3.10/Tk 8.6.12 reference on macOS; pyib linked Tk 8.6.14. These
are smoke checks, not a matching-library memory comparison or proof of mouse,
keyboard, window-manager protocol or binding behavior. The separate visual
check showed widgets rendering; automated mouse/keyboard input was unverified.

The opt-in GUI harness fails when no working reference is available and times
out processes; it never replaces real window output with expected lines.
The older `tests/cases/tk_widgets.py` fallback is compile coverage and must not be
counted as evidence that a GUI window opened.

```sh
python3.12 tests/fuzz_tk_variables.py
CC=cc PYIB_SANITIZE=1 python3.12 tests/tk_support/check_runtime.py
PYIB_TEST_TK_GUI=1 python3.12 tests/fuzz_tk_gui.py
```

`PYIB_TK_REFERENCE_PYTHON` selects an installed CPython with working Tk. Tcl-only
checks require no display. The direct native driver checks callback retention,
active deletion, collection and root-slot reuse under ASan/UBSan. Widget/timer/
bind callbacks have a narrower lifetime contract than variable traces; see the
[roadmap](#roadmap) before extending them. The bridge is single-threaded;
direct `_tkinter`, `widget.tk.call`, `tkinter.tix` and Pillow integration are
outside the current surface.

## Enums

Enums use static compiler metadata and packed class/member identifiers, rather
than compiling `Lib/enum.py`. Aliases share a canonical identifier. Class
constants resolve through the MRO, with instance slots taking precedence.

| Verified area | Fixture |
| --- | --- |
| Class constants, inheritance and shadowing | `tests/cases/class_variables.py` |
| Plain Enum names, values, identity and equality | `tests/cases/enum_simple.py` |
| Canonical iteration, aliases, lookup, membership, formatting, members map | `tests/cases/enum_collect.py` |
| IntEnum, StrEnum and auto | `tests/cases/enum_kinds.py` |
| Flag/IntFlag combinations, inversion and iteration | `tests/cases/enum_flags.py` |
| Instance methods, builtin properties and enum.property | `tests/cases/enum_methods.py` |

These are the completed static stages 0–5. They do not implement enum's dynamic
metaclass machinery, pickling or CPython object integration. Extending an enum
that already has members must preserve Python's rejection. Dynamic hooks,
functional construction and decorators remain in the [roadmap](#roadmap).
Compare names, values, identity, order, aliases and representations against
CPython, and pin unsupported behavior in `tests/unguarded_errors.py`.

## Complex values

Boxed complex values use real/imaginary columns and a table handle. Integer
power computes parts in registers and allocates only its result; operand order
and the initial `1 * z` are preserved for nonfinite semantics.

Block-local arithmetic temporaries can remain two SSA doubles. Accepted readers
are arithmetic with settled operands, real/imag attributes and absolute value.
Division remains boxed for its branching Smith algorithm. Terminator uses or
unsettled coercions exclude the local proof. The consumers must check the parts
path before looking for a boxed value in the ordinary value map.

Whole-program complex-only globals can use separate real/imag slots when every
reader accepts parts. The decision joins all stores and readers, including
functions and aliases; dropping one candidate can invalidate another, so it
needs a fixpoint. Such slots are excluded from tagged GC roots because their
payloads are numbers, not table ids. Allocation reports use the same proof as
codegen. `Number` is a settled numeric coercion even if Int/Float are joined.

`abs(complex)` retains `hypot` behavior; replacing it with a squared-sum square
root changes extreme-value results. Remaining carriers include CFG block
parameters, materialization for isolated boxed readers and qualified module
loads. Historical observations about these paths need reprobes before being
classified as current correctness defects.

`tests/cases/complex_numbers.py` covers arithmetic; `tests/cases/complex_globals.py` covers
both accepted parts-only globals and readers that must keep boxing. Inspect
emitted allocation calls as well as output and timing. Never time a stale
compiler binary after a failed build; the former rustc diagnostic-rendering
workaround was toolchain-specific, not a universal build requirement.

## Performance

Measure launch, compilation and program execution separately. Use the same
workload/checksum, preserve a baseline compiler, clear or record inherited
options, warm up, interleave randomized fresh-process samples and save every
sample with machine, compiler/source and workload hashes. Build and run
correctness gates outside timed batches. A folded allocation benchmark measures
elimination, not allocator throughput. A kernel speedup is not a whole-program
speedup, and timings from different machines must not be merged.

`PYIB_TIMINGS=1` writes `pyib-timing ` JSON records to stderr for frontends,
fallback, IR/analysis iterations, LLVM optimization, runtime linking and ORC
materialization. Phases can nest; do not sum them as process wall time. A timer
wrapper can introduce imports that force source-to-bytecode fallback, so use
unchanged scripts when measuring native-source launch.

`PYIB_DISABLE_NEW_OPTIMIZATIONS=1` provides a same-binary control that keeps
correctness fixes. It is not a preserved pre-change compiler. Defaults remain
module O1/archive JIT unless workload measurements justify another setting.
O2/O3, whole-runtime bitcode and hand-written assembly have no general speed
advantage merely because they perform more optimization work.

### Optimization record

This catalog replaces the chronological performance diaries. Numbers retain
the old finding identifiers used in code comments. It records mechanisms and
their proof obligations; the historical section holds dated timings.

| Finding | Work and boundary |
| --- | --- |
| 1 | Omit safepoints in loops proved unable to allocate; assert on emitted IR. |
| 2 | Rewrite eligible enumerate/zip loops to indices without temporary tuple/list rows; preserve source roots. |
| 3 | Cache content hashes for strings without confusing equal content and handle identity. |
| 4 | Carry parameter/return element and mutation facts so hidden heap results can be typed and reclaimed. |
| 5 | Reserve sequence literals and publish buffers without a runtime append call for every element. |
| 6 | Shared substring search/filtering for membership and methods; preserve edge/bound semantics. |
| 7 | Keep numeric dictionary equality on the probe's fast path. |
| 8 | Test allocation debt before spilling roots for a collection that will not run. |
| 9 | Specialize eligible hot loops even when surrounding function operations need generic lowering. |
| 10 | Propagate tuple-position types across parameters with conservative mixed-input joins. |
| 11 | Follow callable-value targets only with a complete caller census. |
| 12 | Preserve numeric comparison tags; avoid needless dynamic comparison and magnitude computation. |
| 13 | Structure checked integer-domain exits so safe loops can optimize without deleting checks. |
| 15 | Use a numeric set-hash fast path with compatible equality. |
| 16 | Reuse stored dictionary hashes rather than crossing a runtime boundary to read them. |
| 17 | Infer method parameters from actual dispatch candidates, not a method name alone. |
| 18 | Shortest float formatting must preserve CPython rounding and extreme/subnormal behavior. |
| 19 | Improve runtime sorting by its actual comparison/movement costs; insertion-sort scripts are a separate workload. |
| 20–21 | Optimize measured instruction paths and propagate native target attributes to runtime functions. |
| 22–23 | Collect a nonempty PGO profile and measure pipeline/target interactions; higher levels are not automatic wins. |
| 24–25 | Avoid repeated string-id resolution in sorting and shorten measured content-hash dependencies. |
| 26 | Use ARM64 byte-lane scans/searches where they beat scalar or widened-character work. |
| 27–28 | Avoid recompiling the runtime and serializing in-memory backend inputs on every JIT launch. |
| 29 (GC) | SIMD tag scans skip numeric payloads; retain reference edges and allocation-failure behavior. |
| 29 (startup) | Prefer source for accepted JIT scripts and trim fixed Python-helper startup costs. |
| 30 | Bulk-copy known-length list operations; reserve, re-read moved pointers, preserve self-extension and tags. |
| 31 | Reuse a valid dict entry across a read/update only while effects prove it remains valid. |
| 32 | Divide two inline small integers for scalar `//`/`%` in i64 rather than through LibTomMath; heap and wider operands keep the native helper. |
| 33 | Type promoting integer results as `Integer` rather than `Top` so chained arithmetic stays on the checked scalar path; the empty per-iteration region exit is an inline compare. |
| 34 | Copy same-dtype contiguous `np.array`/`concatenate`/`stack` operands as bytes and scan contiguous f64 axis `max`/`min` chunks directly; element paths keep bool, casts and strided layouts. |
| 35 | `np.load` reads `.npy` data directly into the array buffer; the transformer example's `.npy` weights load in 4.0 ms against 190.9 ms for its text form (medium config). |
| 36 | Opt-in `PYIB_FAST_MATH=1`: dense float64 `np.exp` through the platform vector exp (macOS `vvexp`), within one ulp; default stays bit-identical. |
| 37 | Native `safetensors.numpy.load_file`: JSON header parsed in C, tensors read straight into arrays. |
| 38 | Untyped values that are arrays at run time: operators, `@`, array attributes and methods branch on the runtime tag; name-chosen builtin methods confirm the tag first. |
| 39 | float32 storage with dense single-precision kernels, `cblas_sgemm`, dense reductions and float32-aware printing. |
| 40 | Small-integer `+`/`-`/`*` on the f64 payloads when operands and result are within `±(2**53-1)`: exact there, and any larger true result rounds to at least 2**53, so one magnitude test replaces fptosi/checked-i64/sitofp on the loop-carried chain. |
| 41 | Untyped `+ - * / // %` test for two numbers before the array, bytes, string and sequence paths. |
| 42 | `==` on two values whose tags are only known at run time compares two inline numbers as doubles before calling `pyib_deep_equal` (which inlines to a compare only for constant tags). |
| 43 | Untyped attribute access in a program that sets function attributes builds the attribute-name str inside the function arm only; before, every instance attribute read and store allocated one. |
| 44 | A tuple literal reserves exactly its length (`pyib_tuple_new_reserved`) instead of a list's eight slots; a pair's storage went from 96 to 32 bytes of pool blocks. See [object-graph allocation](#object-graph-allocation-2026-12-12). |
| 45 | An instance's slot values and tags share one pool block, values first, so an attribute read touches one data line rather than two. |
| 46 | Native i64 loop regions admit `+`/`-`/`*` and `Integer` slots. Each entry from outside the loop is guarded (every seed a small int, else the tagged loop); arithmetic leaving ±(2**53-1) sets a flag, and the exit replays the loop on the tagged path, which nothing observable separates from the first run. A pre-header bound proof (seeds + trips × per-iteration growth < 2**52) selects a second copy of the region without the flag, which scalar evolution can close: `sum` no longer runs its loop. The region is the natural loop, so a `break` no longer disqualifies it. |
| 47 | `//` and `%` join the native i64 loop regions with Python's floor semantics (`srem`/`sdiv`, then adjust when the remainder's sign differs from the divisor's). A zero divisor divides by 1 and sets the replay flag, so the tagged replay raises `ZeroDivisionError` at the same iteration. The bound proof counts `a % b` as bounded by `b` and `a // b` by `a`, and pre-proves locals and globals the loop only reads: `primes` went from about 60 ms to 30 ms, level with Codon. |
| 48 | Tuple positions carry an element type of their own (`Position { tag, elem }`), and a constant-index read takes the position rather than the tuple's common element: `i, u = args` with `args = (i, u)` gives `u` its list element. `enumerate(xs)` and `zip(a, b)` seed their loop element as a tuple of `Int` and each argument's element, and `len`/`enumerate`/`zip`/`list`/`tuple` on a list no longer clear its element. `[x] * n` keeps `x`'s element. A `Float` on either side of `+`/`-`/`*` with a machine number on the other is `Float`, and `/` of numbers is `Float`; codegen emits plain `fadd`/`fsub`/`fmul` for those, and a local whose lattice tag is `Int`/`Float`/`Bool` reads its tag as a constant. |
| 49 | Two joins that read "no information" as `Bottom` now read it as `Top`. At a block edge, a local that holds a value but carries no element type on one side (an item store gave it up) makes the merged element `Top`: `[None] * n` filled with boxes in a loop read back `None` after it. And a subscript whose container and index have settled but whose result is still `Bottom` widens to `Top`, so `total += f(xs)[0]` no longer leaves `total` an `Int` (made visible by the constant tag reads of finding 48). `setattr`/`getattr`/`hasattr` arguments escape, since a user `__setattr__` can keep the name. |
| 50 | Unicode properties and case mappings come from one generated two-level table (`case_tables.h`, CPython's `unicodedata` layout): `index1[cp >> 8]` names a block, the block names one of 218 records, and a record holds twelve property bits, four "has an expansion" bits and the four simple case deltas. Every `str.is*()`, `repr()`'s printable test, final sigma and `upper`/`lower`/`title`/`casefold` was a binary search per character (and the case mappings first scanned all 102 expansions linearly). `upper()`/`lower()` also write in one pass into a buffer that starts at the input's size and doubles when expansions outgrow it, and `repr()` writes unescaped runs in one call. On a 16k-character mixed-script string: `upper()`+`lower()` 918 → 75 ms (CPython 49), `is*()` 160 → 42 ms, `repr()` 99 → 37 ms. |
| 51 | A step-1 slice of a list, tuple or bytes copies its range with `pyib_list_append_range` (two `memmove`s) instead of appending element by element: `xs[3:40]` 56 → 14 ms per 200k (CPython 33), and `benchmark_gc_scan`'s sliding window 103 → 63 ms. A slice bound that is `None` at run time is now omitted, not the number 0: `xs[a:b]` with `b = None` returned `[]`. |
| 52 | `str()` of a small int sizes its text first and writes two digits per step from a pair table straight into the string's buffer, with no reversal and no stack copy (that copy stalled on store forwarding: 27% of `pyib_str_of` sat on one load). |

LLVM/codegen tests should prove work was removed in accepted cases and retained
in invalidating controls. Timing alone can mistake noise, stale artifacts or a
wrong answer for optimization. Keep mixed types, aliases, mutation, exceptions,
identity and rounding in the regression cases.

```sh
python3.12 benchmarks/bench_jit.py --all-benchmarks --runs 7 --warmup 1 \
  --modes jit,jit-o2,jit-bitcode,jit-bitcode-o2,aot,codon
python3.12 benchmarks/bench_jit.py --compare-pyib /path/to/previous/pyib \
  --modes jit,jit-bitcode --compiler-timings
python3.12 benchmarks/bench_frontend.py
python3.12 benchmarks/bench_architecture.py --before /path/to/previous/pyib
python3.12 benchmarks/gc/bench.py
```

### Structural reuse and shared-dispatch measurement

`benchmarks/bench_architecture.py` checks CPython output before accepting each sample,
interleaves preserved/current compilers, and records binary/workload hashes and
phase timings. Its default batch is seven measured fresh-process samples after
one warmup, using source-only input, archive JIT and bitcode AOT. JIT measures
complete launch; AOT measures compilation, not execution of the resulting binary.
The allocation workload deliberately mutates its lists to prevent scalarization
from removing the allocation sites being measured.

Local macOS 26.1/arm64, Python 3.12.8 medians for this refactor:

| Workload | JIT before / after (ms) | AOT compile before / after (ms) |
| --- | ---: | ---: |
| hello | 31.04 / 30.16 | 368.59 / 387.44 |
| chain | 80.96 / 81.49 | 423.01 / 427.99 |
| nested_functions | 378.69 / 345.59 | 1492.71 / 1426.60 |
| allocation_sites | 78.91 / 76.51 | 571.35 / 559.27 |

These are workload-specific compile/launch improvements, not a universal runtime
speedup. The small AOT cases were slower in this batch; their emitted LLVM IR was
byte-identical before/after, and the full per-sample variation is retained rather
than hidden. In the allocation workload, alias construction fell from 53 calls to
5 per JIT launch (median alias time 2.454 ms to 0.176 ms). Separate deterministic
unit tests require one alias/loop/liveness preparation per relevant analysis
invocation, independent of candidate count.

Raw samples and the preserved baseline binary are under the ignored
`tests/.bench_artifacts/architecture/` directory (`results.json`, `pyib-before`).
Re-run the command above after preserving a fresh baseline when measuring later
changes; the recorded binary hashes, not HEAD alone, identify these results.

### Virtual mutable-list measurement

Measured 2026-10-21 on Apple M1, macOS 26.1/arm64, CPython 3.12.8. The
pre-edit release compiler was preserved before changing the pass; this is not
a comparison against disabling all optimizations. The workload applies a
modular recurrence so that scalarization does not simply expose a closed-form
loop sum. Each kernel runs 2,000,000 iterations. Medians use 15 fresh-process
samples per compiler after three warmups, interleaved with a deterministic
shuffle. Timing is inside the program, excluding compilation and process
startup. Tests/builds were finished before collecting these samples.

| Kernel | Frontend | Before (ms) | After (ms) | Speedup |
| --- | --- | ---: | ---: | ---: |
| Fixed-index updates | source-only | 30.906 | 21.244 | 1.455× |
| Fixed-index updates | bytecode | 30.776 | 9.713 | 3.169× |
| Updates through an alias | source-only | 30.787 | 21.065 | 1.462× |
| Updates through an alias | bytecode | 30.316 | 10.940 | 2.771× |
| Resizing control | source-only | 30.412 | 30.487 | 0.998× |
| Resizing control | bytecode | 30.346 | 30.551 | 0.993× |
| Arithmetic control | source-only | 21.074 | 21.161 | 0.996× |
| Arithmetic control | bytecode | 9.755 | 9.744 | 1.001× |

All 240 measured executions checked their checksums against CPython. Each of
the 16 compiled variants was also checked under GC stress. Eligible kernels
lose their single static list-allocation call site in both frontends; the
resizing control retains its call site. Both controls have byte-identical
before/after LLVM IR. Their timing differences are below 1%; these results
support a gain for the eligible kernels, not a general-program speedup or a
compile-time/JIT-launch improvement.

```sh
python3.12 benchmarks/scalarize/bench.py \
  --before tests/.bench_artifacts/scalarize/pyib-before \
  --after tests/.bench_artifacts/scalarize/pyib-after \
  --runs 15 --warmup 3 --iterations 2000000
```

The ignored `tests/.bench_artifacts/scalarize/` directory contains the preserved
compilers, generated workloads/executables/LLVM IR, and `results.json` with
compiler/workload hashes, every measured kernel and wall time, and single-build
compilation latencies kept separate from the runtime samples. The recorded compiler SHA-256 prefixes are
`f8311a97508d` (before) and `f43d6e4cf5ff` (after). `smoke/` is only a harness
functional check under concurrent test load, not the reported measurement.

Verification: all 248 Rust tests passed, including deterministic removal and
conservative-rejection contracts. `tests/cases/scalarize_mutation.py` matched CPython
in 12 combinations of frontend, AOT/archive-JIT/bitcode-JIT, and normal/stress
GC. Independent review found no soundness or security errors. The full
`make test` run was **not green**: 223/225 fixed-output programs passed, with
the existing dictionary-update mismatch and the pre-existing untracked
`core_suite.py` harness being treated as a program. The broader harnesses also
reported existing large-index writes, source package/string-subclass and
diagnostic/TTY failures, plus four C-only harnesses blocked by the local Clang
configuration's missing SDK path. Named semantic/diagnostic/TTY failures were
reproduced with the preserved baseline; their records and the full suite log
are saved as `baseline-failures.json`, `baseline-selected-tests.log`, and
`make-test.log`. Strict Clippy is blocked by two pre-existing style errors in
the unchanged `build.rs` (`clippy.log`). These failures are not silently
counted as passes or repaired as part of this optimization.

## Compatibility audit

Historical full-corpus audit, measured on 2026-10-11 against the official CPython **3.12.3** source distribution,
matching the WSL interpreter and pyib's bytecode frontend. The download is pinned
by SHA-256, includes the entire source tree and upstream LICENSE, and lives in
`tests/.pyib_artifacts/Python-3.12.3`. This cache is deliberately excluded from Git.

- [Official source archive](https://www.python.org/ftp/python/3.12.3/Python-3.12.3.tar.xz)
- [Upstream regression testing documentation](https://docs.python.org/3.12/library/test.html)
- Machine-readable results: [tests/cpython_compatibility_summary.json](tests/cpython_compatibility_summary.json)
- Minimal cases and both native outputs: [tests/cpython_audit/reproductions.json](tests/cpython_audit/reproductions.json)

### What was measured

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

### Fixes verified after the initial audit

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

### Defects confirmed at the audit checkpoint

At that checkpoint, these smaller cases were checked independently of the assertion adapter. Each
disagreed with CPython in both JIT and executable modes.

| Case | CPython | pyib | Priority |
| --- | --- | --- | --- |
| `re.match(b'a', 'a')` | Raises `TypeError` | Returns a value printed as `0.0` | Since refused by name: `re` stops on any bytes operand (`tests/unguarded_errors.py`) |
| `except 42` while handling `ValueError` | Raises `TypeError` | Propagates `ValueError` | Fixed: raises `TypeError` when reached (`tests/cases/exception_match_types.py`) |

These counts have not been recomputed for every later change. The stored audit records two crashing probes covering huge right shifts and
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

### Numeric edge support after the audit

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

The regression fixture is `tests/cases/numeric_edges.py`, included in native AOT/JIT,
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

CPython 3.15 is the reference version as of 2026-12: CI runs the full corpus
(`run_compare.py`), the sanitizer job and the benchmarks on 3.15, and
`tests/bytecode_versions.py` on 3.12–3.15. Moving the corpus off 3.12 found
these differences, each now handled in the bytecode bridge
(`src/python_bytecode.py`) or followed in the runtime:

* 3.13+ pushes NULL *after* the callable. A computed callee (`xs[0](...)`,
  `f(a)(b)`) and a non-method `super().f(*a, **k)` keep the marker after the
  expression; the bridge walks back by stack effect to the expression's start
  and moves the marker there, as 3.12 placed it.
* 3.14 folds constant index tuples (`a[:, 1]`) into one constant holding
  slices; the bridge rebuilds them with `BUILD_SLICE`/`BUILD_TUPLE`.
* 3.14's `with` prologue keeps `__exit__` and its receiver, one slot more
  than 3.12, so `WITH_EXCEPT_START` carries the manager's depth (5).
* 3.15's genexpr takes its iterator inside the generator, before
  `RETURN_GENERATOR`; the bridge takes it at the call site instead, so
  `(x for x in 5)` and `iter(5)` raise TypeError eagerly. Its yield-from
  `END_SEND` also drops the extra iterator slot.
* Messages follow 3.14+/3.15: every zero division is "division by zero",
  `0.0 ** -1` is "zero to a negative power", `list.index` misses say
  `list.index(x): x not in list`, a failed `in` is "is not a container or
  iterable", and a non-iterable `dict()` element is "object is not
  iterable". Unicode tables are regenerated from 3.15 (Unicode 17.0).

The C API harnesses (`tests/fuzz_capi*.py`) stay on 3.12, because pyib's
`Python.h` models CPython 3.12 and keeps private APIs that 3.13 removed
(`_PyTime_*`, `_PyLong_AsInt`, ...). Under any other interpreter
`tests/fuzz_capi.py` re-executes the harness with `PYIB_CAPI_PYTHON` when it is
set, or skips it; CI installs 3.12 next to 3.15 and sets that variable.

The warning cleanup removes unused compiler paths and metadata, updates LLVM
opaque pointer declarations, and limits test-only ABI helpers to test builds.
Release compilation succeeds with C `-Werror` and Rust `-D warnings`; CI enforces
both flags. All 216 Rust tests, 20 JIT integration tests and 23 named-error
checks pass after this cleanup.

### Loop variables over untracked iterators

A `for` loop's variable over an iterator whose element type the tag pass does
not track (an ndarray, a generator, an untyped value) used to stay `Bottom`
after the fixpoint. `Bottom` claims nothing, so a store built from it never
reached a module global's whole-program join: `m = 10; for v in arr: m = m - v`
left `m` typed `int`, and `m * 2` after the loop took the small-integer path
and stopped with "unsupported scalar operands" on the NumPy scalar. At the
fixpoint such an element is now widened to `Top` and the passes rerun, as the
elementwise comparisons already were. An iterator whose element type is only
pending (a global list whose join has not run yet) is left alone, so a later
round can still settle it. `tests/cases/untyped_module_globals.py` covers
arrays, floats, `-=`, a generator and 2-D rows.

### hasattr and getattr on builtin values

`runtime/protocol.c` answered `hasattr`/`getattr` with a run-time name from an
instance's slots and `$dict` only, so `hasattr(3, "real")` was False and
`getattr("s", "upper", None)` gave the default. A builtin value now answers from
its type's attribute table, `runtime/builtin_attrs.h`, which
`runtime/gen_builtin_attrs.py` generates from `dir()` of each type under the
reference CPython (keyed by `type(v).__name__`, binary-searched). A number's
data attributes (`real`, `imag`, `numerator`, `denominator`) have values; any
other attribute it has would be a bound method, so `getattr` stops by name
rather than answer the default. `hasattr` with a literal name a class defines
used to fold to `True` for every receiver; codegen now answers it by the
receiver's class id and sends everything else, a number included, to the
runtime. `tests/cases/builtin_hasattr.py` covers both.

### Dictionary iteration support after the audit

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

The regression fixture is `tests/cases/dict_iteration_edges.py`, included in the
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
inside the generator. Shared generator error propagation now closes the frame
on escaping errors; ordinary errors reach the caller, and escaping
`StopIteration` becomes `RuntimeError` with its
original cause. Loop stepping, `next`, and iterable materialization check for
these errors before consuming the generator's result.

### Pure-Python package compatibility

Third-party Python packages use ordinary source discovery and the shared
language lowering and runtime. Package names, versions, and source fingerprints
must not select substitute application implementations. Compatibility work
should implement the Python behavior a package needs, with reusable rules for
class decorators, method installation, function metadata, and other language
features. Unsupported behavior receives a diagnostic. Package-specific examples
belong in acceptance fixtures and compatibility worklists.

Class layouts remain static while class identities are native values.
`LOAD_BUILD_CLASS` lowers to the original layout's `ClassRef`; decorator calls
use ordinary `CallValue` dispatch. Decorated names have module-global storage
and resolve through that storage rather than directly to the original layout.
Definition lowering captures decorator expressions before class data/default
initialization and retains Python's final name store after application.
`CheckBound` exposes uninitialized binding reads as potentially raising IR,
preserving exception handlers and preventing pure-load optimizations from
dropping the check. The same instruction checks locals: the bytecode bridge
marks each `LOAD_FAST_CHECK` (CPython's own "may be unassigned" verdict), the
lowerer follows that load with `CheckBound` on `$local:name`, and codegen
starts exactly those locals' tags at `TAG_UNSET` and raises
`UnboundLocalError`, a builtin `NameError` subclass. Reads CPython proved
assigned carry no check and keep their zeroed slots. The source frontend has
no CPython to ask: its stack lowering runs the same forward "definitely
assigned" analysis over the instructions it emitted
(`ir::lower::mark_unbound_checks`), and its HIR path refuses a read it cannot
prove assigned, which sends the program to the stack lowering. A checked
local is never promoted to an i64 register by `int_loops`, whose write-back
would overwrite the unset tag when the loop body did not run. `del x` of a
local lowers to a checked read of `x` and a store of `UNSET_MARK`, a reserved
string constant codegen emits as TAG_UNSET (no new IR constant kind, so the
snapshot schema is unchanged); `except E as e` ends in one for `e`. A
module global some `del` names (`DELETE_NAME` in a module body, or
`DELETE_GLOBAL`; `ir::lower::deleted_globals`) gets the same treatment: its
tag starts at TAG_UNSET, every `LoadGlobal` of it is followed by `CheckBound`
(raising `NameError`), and the delete is a checked read and a store of
`UNSET_MARK`. Other globals keep unchecked reads. The source frontend emits
the same three delete opcodes and the implicit `e = None; del e` at the end
of a handler. A
generator's frame tags are zeroed when it is built, and its checked
non-parameter locals are set to TAG_UNSET in a block between the resume
dispatch and resume point 0, the only step that starts the body. Runtime class mutation and dynamic inheritance still need
their own semantics; they are not implied by decorator application.

Current priorities are consolidated in the [roadmap](#roadmap).

### Reproduce and extend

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

## Verification

Run checks appropriate to the changed contract; the commands below are the
central reference rather than a separate checklist in every feature plan.
Runtime unit tests share global tables and must run single-threaded.

```sh
cargo build --release
cargo test -- --test-threads=1
python3.12 tests/run_compare.py
python3.12 tests/run_jit.py
python3.12 tests/architecture_checks.py
python3.12 tests/fuzz_programs.py
python3.12 tests/memory_growth.py
python3.12 tests/codon_compare.py
```

The differential suite discovers its independent `fuzz_*` harnesses. Inspect
reported skips/refusals: an absent NumPy install, missing development headers
or an environmental limitation does not establish feature coverage. Preserve
those boundaries in results. Use WSL for Windows builds as in the README.

```sh
PYIB_SANITIZE=1 ASAN_OPTIONS=detect_leaks=0 python3.12 tests/run_compare.py
CC=cc PYIB_SANITIZE=1 python3.12 tests/fuzz_gc.py
make python-compat PYTHON=python3.14
make python-compat PYTHON=python3.15
```

Sanitized runtime builds use native archives and do not support JIT. They
instrument C runtime accesses, not all emitted LLVM. Process-lifetime pools and
standalone driver tables explain disabled exit-time leak reporting; targeted
retention/reclamation assertions still matter. Sanitizer findings must fail the
process. Never use sanitized timings as production performance measurements.

For NumPy aliases/views, include its [differential and sanitizer commands](#numpy).
For GUI changes, run the [opt-in real-window harness](#gui-verification-scope)
with desktop access. Headless Tcl checks and expected-output fallbacks do not
replace it. For upstream compatibility run the [explicit audit](#compatibility-audit),
which is separate from the normal non-downloading suite.

## Roadmap

This is the only project-wide open-work list. Workload-specific simulator
features remain with the LC-3 example. Start with a reproduction and establish
that the gap still exists; dated audits are evidence, not automatic current bugs.
Prioritize wrong answers and lifetime defects, then ordinary Python behavior,
then library breadth and measured performance.

### Correctness and lifetime

- Register roots for readline completer/startup/pre-input callables, including
  captured closures; test replacement and unregistration.
- Extend callable retention and argument/result preservation from Tcl variable
  traces to widget commands, timers and bindings. Test cancellation, replacement,
  destruction, nested calls, bound methods/partials and exceptions. Add safe
  event-loop collection only with all suspended callback state rooted.
- Investigate real-display Tk growth against matching CPython/Tcl/Tk versions.
  The recorded WSLg 75.6 B/widget is not explained by a passing headless ratchet.
- `getattr` of a builtin value's method by a run-time name stops with
  "not supported": a bound builtin method has no value form. `x.real`/`x.imag`
  by a literal name on an int or float is refused at compile time (only
  `complex` has them); the run-time-name path answers them.
- Narrow what the `__setattr__` protocol costs: a program with one override
  routes every attribute store through the class-id switch and gives up the
  store-site type facts of every name it stores, and one run-time-named store
  gives up all of them. Receiver class sets (`self` in a method of a class no
  subclass of which overrides it) would keep both for the plain classes.
- Resolve attribute/method dispatch when attribute types disagree between
  classes. Builtin/class name collisions must use receiver facts or runtime tags;
  see `tests/cases/attribute_types.py`.
- Reprobe the audit's comprehension/closure/view and escaping-generator
  exception findings, then retain minimal regressions for actual remaining
  defects. `re` refuses bytes rather than matching them: give it a bytes
  domain (a bytes pattern over a bytes subject, as CPython allows) and raise
  CPython's `TypeError` for a bytes/str mix instead of stopping.
- Investigate the statistics subnormal rounding example in the dated review
  before changing its exact summation/rounding implementation.
- Extend collector root proofs for nested/dynamic frames, hidden SSA and
  optimized iterator sources. Address exception-path region cleanup; do not
  simply remove the collection guards.

### Core Python and strings

- Resume guarded generators with exceptions in flight for `throw()`/`close()`,
  including handlers/finally. The current guarded-yield domain is refused.
- Preserve generator result tags through callable-instance dispatch, including
  driving `list(Counting()(4))`.
- Add `str.translate`/`str.maketrans` and accept `__index__` objects for search
  bounds, split/replacement limits and tab sizes.
- Expand source-only syntax and imports against the existing fallback control.
  Keep protocol/type/bytes/view/range support distinct from the f64 numeric ABI.
- An upstream suite execution path needs the real unittest/test.support setup,
  helper and assertion semantics. Adapter exclusions are unverified coverage.

### NumPy breadth

- Extend indexing as a shared family: newaxis/ellipsis, negative steps,
  fancy/boolean selection and row/slice/fancy/boolean assignment as requested.
  Reading tuples of integers and slices is done (`Inst::IndexTuple`).
- Add stored dtype families beyond bool/int8/int64/float16/float32/float64, with explicit
  casting, scalar extraction and representation behavior. Structured/object and
  complex arrays require their own ownership/arithmetic contracts.
- Extend transpose permutations, reduction `initial`/`where`, ufunc objects and
  methods, dtype/casting overrides and warning/settings behavior deliberately.
- Adapt `vstack`/`hstack`/`column_stack` to the shared join plan; add requested
  linear algebra, random, FFT and other submodules as separate operation families.
- Extend requested selection, sorting (beyond the stable `argsort`), cumulative/product,
  clipping, min/max elementwise, repetition/tiling, unique/diff and comparison
  helpers against the registry's actual coverage. General `dot` is a separate
  contract from the supported vector/matrix `matmul` plan.
- Seeded random generators must match the selected algorithm's sequence.
  Numerical submodules need a stated backend and justified tolerances, not
  an assumption of bitwise LAPACK/FFT equivalence.
- Expand expression fusion only with alias/escape and dtype/rounding proofs.
  General CPython ndarray/buffer/C-extension interoperability is outside this
  native descriptor implementation.

### Tk and enum breadth

- Give IntVar/DoubleVar/BooleanVar typed defaults/conversions, variable names
  and automatic Tcl variable/command cleanup. Add catchable TclError and Python
  callback exception reporting, interpreter options and multiple interpreters.
- Finish PhotoImage copy/zoom/subsample/get/put/write/transparency operations;
  verify images/variables stored in object attributes and Tcl-side destruction.
- Audit ttk.Style result types and dispatch, geometry info, nametowidget,
  register/deletecommand, class/global bindings, selection, grab, focus and
  complete Event fields. A generic widget subcommand cannot stand in for a
  different Tcl command structure. Add file-handler lifecycle and minimum-Tcl
  probing; validate bitmap/cursor/color options. Turtle is a separate workload.
- Support enum dynamic hooks (`_missing_`, `_generate_next_value_`, `__new__`),
  functional construction and unique/verify validation, or refuse them by name.
  Generate larger order/alias/member-map cases and preserve extension rejection.
- CSV blockers live beside the adapters in `src/compiler/csv_builtins.rs`.
  Requested ordinary stdlib dependencies should follow observed audit blockers,
  rather than registering broad names with incomplete semantics.

### Measured performance candidates

- Extend native i64 loop regions (findings 46 and 47) to nested loops and to
  subscripts of typed lists. Preserve checked indices, negative adjustment and
  generic fallbacks.
- `spectral_norm` is still about 4× Codon. Its `u` elements stay `Top`: the
  first interprocedural round knows no parameter, so the list comprehension
  collects `Top`s, which are published as `u`'s element type and feed back
  through `func`. Not publishing `Top` types it fully (about 20% faster) but
  would let a genuinely mixed list publish nothing; a sound fix needs the
  round's guesses kept apart from facts that a later round may only narrow.
- Scalarize suitable objects/fields across loop phis; extend complex block
  parameter carriers and controlled boxed materialization with ownership proofs.
- Propagate container facts before escape or through safe interprocedural
  summaries. Dataset maps returned from aggregation still constrain the existing
  closed dictionary specialization; probe reuse itself is already implemented.
- Measure selective runtime inlining, safe reusable code or dependency-driven
  analysis scheduling. Whole-runtime bitcode, blanket O2 and broad SCC rewrites
  have not established a general launch benefit.
- Prototype sum-only statistics scans, bounded/lazy regex pattern reuse,
  single-pass Unicode traversal, ordered hashed mode counting, collector
  occupancy metadata and direct set-slot iteration. Recheck the current code
  before treating a dated prototype as new work; account for retained roots,
  error timing, equality/tie rules and release/update overhead.
- Test SIMD lane-mask extraction only where sparse candidates make it useful.
  Prefer C/intrinsics before assembly; preserve pairwise order, half rounding,
  integer wrapping and floating status. Dense reduction fast paths and the
  initial NumPy expression fusion are already implemented.

### Profiling

`perf` works in the cloud containers even though `/usr/bin/perf` refuses the
kernel version: run the versioned binary directly, e.g.
`/usr/lib/linux-tools-6.8.0-155/perf record -g ./program` and `perf annotate
<symbol> --stdio`. The runtime is linked into each executable, so its
functions appear by name. valgrind does not run (AVX-512).

## Historical measurements

These records preserve useful evidence from the merged reviews without keeping
multiple current roadmaps. Local artifacts are not guaranteed to exist in a
fresh clone; rerun the recorded harness or use Git history for full trial logs.
Do not compare numbers across machines, builds or workload rewrites as if they
were one before/after experiment.

### Divisions in i64 loops and tuple positions, 2026-12-15

Same machine and harness as below; the machine was busier (CPython about 20%
slower), so the A/B pairs are the previous commit's build and this one, both
compiled from the cached adapted sources and run back to back (mean of 5).

| program | before | after | Codon (harness) |
| --- | ---: | ---: | ---: |
| primes | 60–65 ms | 30 ms | 31.5 ms |
| spectral_norm | 85–87 ms | 72–74 ms | 17.4 ms |
| mandelbrot | 20 ms | 18–19 ms | 20.7 ms |
| nbody, float | 3, 4–5 ms | 3, 4–5 ms | 11.9, 11.9 ms |

### Native i64 loops with replay, 2026-12-14

Intel Xeon @ 2.10 GHz (AVX-512, 4 cores), Linux, LLVM 22.1.8,
CPython 3.15, Codon 0.19.6. `tests/codon_compare.py`, median of 5 serial runs
of the AOT executables; every output matched CPython. Finding 46 changes `sum`
only: its loop ran on doubles with a safepoint each iteration (160 ms), then
in i64 with the overflow flag (about 30 ms), and with the bound proof LLVM
replaces it by its closed form.

| program | CPython | pyib | Codon |
| --- | ---: | ---: | ---: |
| sum | 2.87 s | 1.4 ms | 7.0 ms |
| spectral_norm | 481.0 ms | 72.6 ms | 15.3 ms |
| primes | 277.9 ms | 53.7 ms | 29.4 ms |
| mandelbrot | 200.2 ms | 16.1 ms | 18.8 ms |
| fannkuch | 29.0 ms | 4.3 ms | 8.0 ms |
| nbody | 18.9 ms | 2.5 ms | 8.9 ms |

Codon's times include roughly 7 ms of process startup. `spectral_norm` and
`primes` are the remaining gaps: parameters reached only through function
values are untyped, and `%` stays out of the i64 region.

### Inline small-integer division, 2026-11-24

Apple M1, macOS 26.1, LLVM 22.1.8, CPython 3.12.8. Both compilers were release
builds of `af03a58`, the second adding finding 32. The workloads are the
unchanged `tests/cases/benchmark_*.py` executables (bytecode frontend, bitcode
AOT), with hyperfine medians of 15 runs after 3 warmups (dataset and
string_keys: 5 runs after 1). Every output matched CPython. Before this change
every inline `//` and `%` called LibTomMath with fresh limb allocations.

| Workload | Before (ms) | After (ms) | Speedup |
| --- | ---: | ---: | ---: |
| dict | 263.05 | 22.52 | 11.68× |
| generators | 1409.45 | 70.07 | 20.12× |
| dataset | 23987.69 | 1745.86 | 13.74× |
| strings | 147.82 | 18.70 | 7.91× |
| objects | 208.55 | 30.71 | 6.79× |
| gc_scan | 981.40 | 156.73 | 6.26× |
| string_keys | 1787.19 | 525.66 | 3.40× |
| sort | 30.05 | 27.58 | 1.09× |
| alloc, float, knapsack, n_queens | — | — | within noise |

Workloads that never divide integers are unchanged; knapsack's single 6%
reading did not reproduce in a 40-run interleaved repeat (14.52 / 14.55 ms).
The remaining gap to pre-exact-integer builds on sort and knapsack is the
separate exclusion of all `Bin` instructions from whole-function i64 variants.

### Integer facts for promoting arithmetic, 2026-11-24

Same machine and method as the division record above; the baseline is the
compiler with finding 32. Medians of two interleaved 20-run batches (dataset
and string_keys: 6 runs after 1 warmup). Every output matched CPython.

| Workload | Before (ms) | After (ms) | Speedup |
| --- | ---: | ---: | ---: |
| alloc | 7.78 | 5.66 | 1.37× |
| n_queens | 39.73 | 30.55 | 1.30× |
| string_keys | 372.4 | 318.5 | 1.17× |
| sort | 18.70 | 16.22 | 1.15× |
| knapsack | 9.24 | 8.01 | 1.15× |
| dataset | 1095.9 | 991.8 | 1.10× |
| generators | 43.40 | 40.07 | 1.08× |
| objects | 19.26 | 18.02 | 1.07× |
| dict, float, gc_scan, strings | — | — | within noise |

The first build without the inline region-exit compare made dict about 5%
slower: once its loop results became possible BigInt allocations, the loop
gained a region whose exit was an out-of-line call every iteration. A
three-batch interleaved repeat found dict, gc_scan and strings within noise
after that change.

### Opt-in vector exp, 2026-11-24

Apple M1, NumPy 2.5.2; default and `PYIB_FAST_MATH=1` runs back to back in one
batch (absolute times in this batch ran about 50% above the earlier records on
the same machine, so compare within the table only). `vvexp` alone measured
4.7x libm's `exp` over a million doubles, with 26% of results one ulp away.

| Workload | NumPy | pyib default | pyib fast math | Fast vs default |
| --- | ---: | ---: | ---: | ---: |
| `exp_1m` (ms per op) | 3.934 | 4.041 | 2.415 | 1.67x |
| transformer small (ms per pass) | 4.419 | 4.325 | 3.280 | 1.32x |
| transformer medium (ms per pass) | 10.858 | 10.913 | 8.673 | 1.26x |

### float32 transformer forward pass, 2026-11-25

`benchmarks/transformer/bench.py --dtype float32` against the default float64,
same batch, Apple M1, NumPy 2.5.2, five interleaved samples. Milliseconds per
forward pass; this batch ran slower in absolute terms than the 2026-11-24
records for NumPy as well, so compare within the table. float32 checksums
agree with NumPy to 1e-4 (BLAS summation order); float64 to 1e-9.

| Config | NumPy f64 | pyib f64 | NumPy f32 | pyib f32 | pyib f32 vs f64 |
| --- | ---: | ---: | ---: | ---: | ---: |
| tiny | 0.388 | 0.156 | 0.371 | 0.222 | 0.70x |
| small | 4.525 | 4.298 | 2.305 | 2.192 | 1.96x |
| medium | 10.919 | 10.901 | 5.455 | 5.962 | 1.83x |

At the toy size float32 is slower than float64: the shapes are small enough
that paths without a dense float32 kernel dominate.

### Transformer weight loading, 2026-11-24

Same benchmark and machine as the forward-pass record below, after finding 35.
Medians in milliseconds of the weight-load step alone; forward times are
unchanged within noise.

| Config | Text: NumPy | Text: pyib | `.npy`: NumPy | `.npy`: pyib |
| --- | ---: | ---: | ---: | ---: |
| tiny | 5.0 | 2.2 | 4.8 | 2.1 |
| small | 223.6 | 93.8 | 10.5 | 4.6 |
| medium | 470.5 | 190.9 | 8.4 | 4.0 |

### Transformer forward pass, 2026-11-24

`benchmarks/transformer/bench.py` on Apple M1, NumPy 2.5.2, five interleaved
fresh-process samples per mode. Milliseconds per forward pass; "before" is the
compiler with finding 33, "after" adds finding 34. All checksums matched NumPy
within 1e-9.

| Config | NumPy | Before | After | Speedup |
| --- | ---: | ---: | ---: | ---: |
| tiny | 0.251 | 0.132 | 0.103 | 1.28× |
| small | 2.932 | 4.231 | 3.347 | 1.26× |
| medium | 7.314 | 10.019 | 8.070 | 1.24× |

The profile before the change attributed about 11% of the medium pass to
`pyib_array_cast` copying `np.array(...)` re-wraps one element at a time through
division-based index arithmetic, 8% to `max` reductions doing the same, and 5%
to element-wise joins. After it, scalar `exp` (on par with NumPy's own on this
platform), BLAS and dense elementwise kernels dominate. Collector safepoints
take about 6% of the pass, and a 256x256 float64 matmul measures 0.135 ms
against NumPy's 0.105 ms; neither is attributed further here.
NumPy's SIMD `max`/`min` order -0.0 below 0.0 on ties while pyib keeps the later
equal value; the fast path preserves pyib's existing result bit for bit.

### Number-first arithmetic, 2026-11-29

Linux x86-64 (AVX-512), LLVM 22, CPython 3.12. The adapted Codon benchmarks
(`tests/.codon/*_adapted.py`, bytecode frontend, AOT), best of 5 runs, before
and after findings 40-43. Every output is unchanged.

| Workload | Before (ms) | 40–41 (ms) | 40–43 (ms) | Speedup |
| --- | ---: | ---: | ---: | ---: |
| sum | 233.3 | 123.6 | 121.0 | 1.9× |
| spectral_norm | 175.9 | 56–62 | 58.6 | 3.0× |
| binary_trees | 26.1 | 27.3 | 11.4 | 2.3× |
| chaos | 20.0 | 18.8 | 7.9 | 2.5× |
| float | 12.8 | 12.5 | 5.4 | 2.4× |
| primes | 49.4 | 49.4 | 44.1 | 1.12× |
| nbody, fannkuch, mandelbrot, set_partition, word_count, taq | — | — | — | within noise |

Finding 40 keeps an int accumulator a double whose only per-iteration
dependency is one `fadd`; before, each step converted it to i64 and back.
In `spectral_norm`, `eval_A(i, j)` is reached through a function value, so its
parameters are untyped. Every `+` tested for an array, then bytes, then
strings and sequences, before the number path, which was about 388 instructions
per call, now about 150 (callgrind). The remainder is a tag test and merge per
operator, since an untyped result stays untyped; typing the parameters from
the call sites would remove it.

Finding 42: in `primes`, `n % i` is an `Integer` (a BigInt is possible), so
`== 0` called `pyib_deep_equal` 12.5 million times, a fifth of the program's
instructions. Finding 43 was a regression from function attributes: the name
of `self.left` was built as a str before the branch on the receiver's tag, so
`binary_trees` spent 36% of its instructions in `pyib_str_new` (273M
instructions before, 119M after). `architecture_checks.py` now checks that
those calls sit only in the function-attribute blocks.

The same work found float `//` and `%` computed as `floor(a / b)` and
`a - floor(a / b) * b`: `1.0 // 0.1` gave 10.0 and `0 % -1.5` gave 0.0 (CPython:
9.0 and -0.0). Both now follow CPython's `float_divmod` (fmod-based remainder,
then the quotient from it, with CPython's signed zeros).

### NumPy performance record

On macOS arm64 with NumPy 2.5.2, seven interleaved runs measured these medians
on 2026-10-14. The baseline includes the contiguous native kernels; the changes
measured here add BLAS, direct strided loops and the buffer allocation budget.
Times include result allocation and loop overhead, in milliseconds per operation.

| Workload | Native baseline | Current pyib | NumPy | Speedup |
| --- | ---: | ---: | ---: | ---: |
| Float64 256×256 matrix product | 1.6504 | 0.1393 | 0.1114 | 11.84× |
| Float64 million-element add | 0.9509 | 0.4829 | 0.4478 | 1.97× |
| Float64 million-element square root | 0.8622 | 0.3699 | 0.3480 | 2.33× |
| Float64 `a * 2.0 + b`, million elements | 1.8603 | 0.8920 | 0.8218 | 2.09× |
| Float64 strided add, 500,000 elements | 1.0484 | 0.4316 | 0.3440 | 2.43× |
| Float64 million-element dot | 0.9918 | 0.6484 | 0.2756 | 1.53× |

These figures precede compiler expression fusion and the native SIMD dot
reduction. Performance varies by hardware and BLAS implementation.

After expression fusion, division-free broadcast traversal and the SIMD dot
reduction, nine interleaved runs on the same machine measured:

| Workload | Previous pyib | Current pyib | NumPy | Current vs NumPy |
| --- | ---: | ---: | ---: | ---: |
| Float64 `a * 2.0 + b`, million elements | 0.8166 | 0.4920 | 0.7147 | 1.45× faster |
| Same expression over 500,000 strided elements | 0.5547 | 0.3734 | 0.5345 | 1.43× faster |
| Broadcast add, million elements | 0.5367 | 0.2306 | 0.4142 | 1.80× faster |
| Float64 million-element dot | 0.6365 | 0.2769 | 0.2764 | About equal |

Dot is 2.30× faster than the previous pyib implementation. Simple full-size
addition/multiplication remain near NumPy's memory-bandwidth limit; the largest
compiler advantage is removing passes and allocations across operations.
The 256×256 matrix product still takes 0.1387 ms versus NumPy's 0.1102 ms.

### JIT versus Codon, 2026-10-09

This batch predates subsequent source-startup and dictionary-update work. The
execution and launch measurements answer different questions. Later changes do
not retroactively update these tables or their compiler identity.

#### Method

- macOS 26.1 ARM64; LLVM 22.1.8; CPython 3.12.8; Codon 0.19.6.
- Unsanitized release build at commit `464bbf261f896ef408293d1f6468ea042c3503a1`; binary SHA-256 `a6f8f2fd5fba6ca373fbfb74d8c8b9bbb873fedfc435519e12e4b12990c0493a`.
- Fourteen workloads, six modes, one warmup and seven measured runs per mode: 588 measured samples. Fresh processes, serial execution, shuffled mode order within each repetition (seed 0). Runtime materialization caches are warmed; generated program code is never cached.
- Program execution is timed inside the script; wall time includes loading, frontend extraction, compilation and shutdown. Overhead is wall minus execution. These quantities are summarized independently, so their medians need not add exactly.
- Every timed sample and warmup must exit successfully and match CPython output. CPython runs once per workload as the reference; it is not a timed comparison mode in this batch.
- The floating-point loop is unchanged. Its final negative result is printed as three positive integer chunks: billions, remaining whole units, and fractional units scaled by 128. This avoids Codon's shorter default float formatting while preserving all significant bits at this result's magnitude. Every chunk fits pyib's current int conversion range. Other workload bodies are unchanged.
- One Codon dataset execution was a 1,477 ms outlier; its other samples were 824–853 ms. Use the repeated samples and medians, rather than a single run.

#### Execution only

All values are milliseconds. Ratio is default JIT / Codon; above 1 means JIT takes longer. Sub-millisecond ratios, especially the optimized-away allocation workload, should not be treated as stable speedup estimates.

| Workload | Default JIT | Bitcode JIT | pyib AOT | Codon | JIT / Codon |
|---|---:|---:|---:|---:|---:|
| function | 0.016 | 0.010 | 0.009 | 0.015 | startup / folded |
| fib | 450.712 | 450.958 | 492.316 | 492.194 | 0.92× |
| alloc | 10.223 | 9.702 | 9.417 | 0.017 | startup / folded |
| dataset | 1534.558 | 1349.628 | 1332.183 | 828.559 | 1.85× |
| dict | 16.616 | 16.141 | 16.149 | 2.081 | 7.99× |
| float | 75.924 | 75.861 | 75.997 | 75.302 | 1.01× |
| gc_scan | 169.770 | 150.394 | 146.466 | 79.917 | 2.12× |
| generators | 20.095 | 18.036 | 17.706 | 3.320 | 6.05× |
| knapsack | 6.539 | 6.269 | 4.604 | 1.651 | 3.96× |
| n_queens | 29.908 | 26.257 | 21.851 | 12.514 | 2.39× |
| objects | 13.225 | 11.493 | 11.403 | 1.284 | 10.30× |
| sort | 14.043 | 12.150 | 12.148 | 1.543 | 9.10× |
| string_keys | 523.833 | 502.435 | 488.261 | 705.261 | 0.74× |
| strings | 17.702 | 14.729 | 14.223 | 13.995 | 1.26× |

#### Launch-inclusive run time

Codon and pyib AOT executables are already built; JIT compiles the script on every invocation. Codon build measurements are separate single observations. All values are milliseconds.

| Workload | Default JIT | Codon run | JIT overhead | Codon build | Codon build + run |
|---|---:|---:|---:|---:|---:|
| function | 89.0 | 15.9 | 88.9 | 1967.4 | 1983.3 |
| fib | 543.4 | 510.2 | 92.7 | 2079.0 | 2589.2 |
| alloc | 110.8 | 15.8 | 100.6 | 2299.3 | 2315.1 |
| dataset | 1723.0 | 849.4 | 189.0 | 3153.1 | 4002.6 |
| dict | 131.3 | 18.4 | 114.7 | 2507.8 | 2526.2 |
| float | 178.4 | 91.5 | 102.5 | 1979.7 | 2071.2 |
| gc_scan | 297.1 | 96.8 | 127.3 | 2072.7 | 2169.4 |
| generators | 133.6 | 19.5 | 113.3 | 1986.8 | 2006.3 |
| knapsack | 115.5 | 18.0 | 109.0 | 2016.8 | 2034.7 |
| n_queens | 156.0 | 28.9 | 126.1 | 2030.0 | 2058.9 |
| objects | 121.9 | 17.4 | 108.5 | 1984.8 | 2002.1 |
| sort | 132.9 | 17.6 | 118.6 | 2026.6 | 2044.2 |
| string_keys | 635.0 | 724.4 | 110.0 | 2224.7 | 2949.0 |
| strings | 122.0 | 30.5 | 104.3 | 2020.7 | 2051.2 |

#### Optimization tradeoffs

O2 is the existing `PYIB_MODULE_OPT=2` option. Bitcode enables runtime inlining. These measurements do not justify changing either default.

| Workload | JIT O1 wall | JIT O2 wall | Bitcode O1 wall | Bitcode O2 wall | Bitcode execution gain over default |
|---|---:|---:|---:|---:|---:|
| function | 89.0 | 90.7 | 306.2 | 328.1 | 37.3% |
| fib | 543.4 | 608.4 | 778.5 | 857.7 | -0.1% |
| alloc | 110.8 | 111.4 | 368.1 | 394.4 | 5.1% |
| dataset | 1723.0 | 1753.6 | 2233.8 | 2367.3 | 12.1% |
| dict | 131.3 | 134.2 | 516.5 | 578.5 | 2.9% |
| float | 178.4 | 178.1 | 432.2 | 467.5 | 0.1% |
| gc_scan | 297.1 | 302.4 | 740.8 | 808.0 | 11.4% |
| generators | 133.6 | 133.0 | 389.5 | 404.2 | 10.2% |
| knapsack | 115.5 | 120.2 | 388.1 | 421.6 | 4.1% |
| n_queens | 156.0 | 155.4 | 413.0 | 440.8 | 12.2% |
| objects | 121.9 | 123.2 | 381.0 | 415.8 | 13.1% |
| sort | 132.9 | 137.1 | 415.9 | 453.7 | 13.5% |
| string_keys | 635.0 | 637.8 | 972.2 | 1027.1 | 4.1% |
| strings | 122.0 | 124.2 | 582.3 | 668.5 | 16.8% |

Bitcode O1 improves dataset execution by 185 ms but adds about 693 ms of overhead: total time rises from 1,723 to 2,234 ms. It loses on total time on all fourteen workloads. O2 offers small, inconsistent execution changes, raises most wall times and slows Fibonacci execution by approximately 13%.

#### Follow-up experiments

These probes ran after the main suite, with seven measured samples, one warmup, shuffled command order and checked output. Raw data is in [codon-diagnosis-2026-10-09.json](tests/.bench_artifacts/jit/codon-diagnosis-2026-10-09.json). The locally saved [probe driver](tests/.bench_artifacts/jit/codon_diagnose.py) reproduces them.

##### Startup: the Python helper is a measurable fixed cost

The original six-argument function script has no timer imports and is accepted by `PYIB_FRONTEND=source-only`. Its complete launch times are:

| Command | Median wall ms |
|---|---:|
| extract-bytecode | 49.365 |
| jit-bytecode | 89.453 |
| jit-source-only | 42.233 |
| codon | 15.962 |
| cpython | 32.352 |

The native source frontend saves **47.2 ms (2.12× faster launch)** on this supported script. Running the bytecode extraction helper alone takes **49.4 ms**. This establishes a substantial frontend cost; it does not attribute the remaining native launch time to individual LLVM stages. The timed corpus imports `time`, which the source frontend currently refuses, so it cannot use this path unchanged.

##### Dataset: aggregation dominates the gap

Only timers were added around the original aggregation and parsing calls; the final checksum still matches CPython. Values are milliseconds.

| Mode | Aggregation | Parsing | Complete wall |
|---|---:|---:|---:|
| jit | 1111.360 | 419.032 | 1719.169 |
| jit-bitcode | 1011.863 | 379.867 | 2212.505 |
| codon | 521.445 | 307.942 | 846.033 |

Aggregation is **2.13× slower** in the default JIT and accounts for approximately **84% of the execution difference**. Parsing is 1.36× slower. Even with bitcode, aggregation remains 1.94× behind Codon. Prioritize the grouped count/update path before string parsing.

##### Dict: one arithmetic rewrite does not explain the loss

The control replaces `(seed * 1103 + 12345) % 32768` with `(seed * 1103 + 12345) & 32767`. All seeds are nonnegative integers, so the output is unchanged. Both versions were interleaved in this batch. Execution medians are milliseconds.

| Mode | Original | Bit-mask control |
|---|---:|---:|
| jit | 16.462 | 15.856 |
| jit-bitcode | 15.988 | 15.888 |
| codon | 2.053 | 2.049 |

The default JIT saves only 3.7%; bitcode saves 0.6%, and Codon is essentially unchanged. The eightfold dict gap is not primarily this power-of-two modulo. This control does not isolate the second modulo or all integer arithmetic.

The full batch checked 588 measured samples and 84 warmups. Its raw samples,
source hashes and identities were stored under `tests/.bench_artifacts/jit/`.
The original comparison's recommendations have been reconciled with landed
work in the single roadmap above.

### Architecture checkpoints, 2026-10-09

At `d18bd5c3a861a7a25cc6205e1d4061f9b701581d`, seven checkpoints covered the
checked numeric contract, regex lifecycle, callback exception ABI, in-place
intent, verifier/effects/analysis contracts, dictionary specialization,
startup metadata and the first block-local sequence elimination. This was
incremental work; it did not migrate the value ABI or split the workspace.

#### Final seven-sample medians

Release SHA-256: `597bb3db58814e858a2a745568236212807f35f1ba6bfd1d5d79098e80a6fdc3`.
Compiler-source SHA-256: `d674357cdc1ddc6e6c3bef3f8b751cb17cccfc162d946068434177769cb1026d`.
All columns below are milliseconds; the execution timer excludes compilation.
Codon is a prebuilt release executable; its build seconds are saved separately.
The float control uses the harness's recorded integer-checksum rewrite with
Codon, preserving the arithmetic loop.

| Workload | Disabled execution | Enabled execution | Codon execution | Disabled launch | Enabled launch |
|---|---:|---:|---:|---:|---:|
| Integer dictionaries | 7.692 | 7.377 | 1.483 | 494.489 | 485.446 |
| Sequence allocation | 5.246 | 0.254 | 0.036 | 485.148 | 463.220 |
| Strings | 10.330 | 10.276 | 18.912 | 477.898 | 477.098 |
| Objects | 5.941 | 5.667 | 0.516 | 488.783 | 481.246 |
| Generators | 10.561 | 9.699 | 2.181 | 482.367 | 481.930 |
| Dataset | 578.395 | 566.063 | 986.743 | 1092.236 | 1085.427 |
| Fresh string keys | 483.585 | 484.169 | 743.041 | 955.979 | 983.799 |
| Sorting | 6.537 | 6.841 | 0.912 | 480.693 | 482.460 |

Sequence elimination removes the allocation calls in emitted IR and cuts this
accepted shape's execution about 20.7x. Codon's loop is also an elimination
case, so this is not an allocator throughput comparison. Fresh-key and sorting
controls show no improvement (sorting execution is about 4.7% slower in this
batch). No broader optimization was attempted to turn those controls into wins.
An eleven-sample sorting repeat measured 6.949 ms disabled versus 6.684 ms
enabled (launch 515.195 versus 507.080 ms). The direction reversed, so no
reliable sorting improvement or regression is established; both batches remain
in the artifacts.

Unchanged source launch differs from the timer wrapper. Dataset launch was
1088.811 ms disabled versus 1095.480 ms enabled; the two dataset batches disagree
on the sign of a small launch change. There is no overall dataset launch-speedup
claim. Integer-dictionary unchanged launch was 475.376 versus 484.165 ms;
unchanged sequence-allocation launch was 212.142 versus 206.585 ms.

The newly accepted unchanged dictionary-literal fixture measured 214.813 ms
source-only versus 455.556 ms forced bytecode, on the same binary: a 52.8% launch
reduction for that small frontend slice. This does not show a speedup from moving
declaration scans alone, and the full dataset still selects bytecode fallback.
`dictionary-startup.json` saves all samples and compiler records.

Compilation is reported separately. In the unchanged dataset, enabled medians
were: frontend 316.504 ms, IR plus analyses 7.242 ms, LLVM emission 6.562 ms,
LLVM optimization 34.592 ms, ORC runtime linking 25.029 ms and materialization
29.651 ms. Dictionary-value analysis itself was 0.029 ms. The remaining wall
time includes execution, uninstrumented driver work, loading and shutdown.
No residual is labeled as an analysis or compiler phase.

`paired.json`, `unchanged.json`, `string-keys.json`, `sorting.json`, `sorting-repeat.json` and
`dictionary-startup.json` under `tests/.bench_artifacts/architecture-review/`
preserve validated raw samples, flags, hashes and build times. Keep these negative
controls and the conservative invalidations. Selective bitcode and broader
dictionary escape proofs have not been justified by this experiment.

### Function collection and native sorting, 2026-10-11

The audit's WSL2 x86-64 machine used a Ryzen 5 9600X, Clang 22.1.8, Python
3.12.3 and Codon 0.19.6. Seven interleaved fresh-process samples followed
correctness/warmup; compilation was outside timing. The implemented collector
comparison preserved the unchanged function-scoped benchmark body:

| Unchanged GC benchmark | Median wall time | Median peak RSS |
|---|---:|---:|
| Original compiler | 122.58 ms | 467.93 MiB |
| New compiler | 54.23 ms | 3.05 MiB |
| New compiler, new optimizations disabled | 119.12 ms | 468.31 MiB |

The implemented change is **2.26x faster with 153x lower peak RSS** on this
machine. All modes print `512 940009 2021734400`. Unlike the earlier diagnostic,
this comparison preserves the original function-scoped benchmark body.

The subsequent native list/numeric function extension retained bounds checks,
negative-index handling and the supported integer-domain guards. It is broader
whole-function specialization, not general mixed SSA lowering. The 21-sample
execution diagnostic includes construction/printing and excludes startup;
unchanged-script wall time is a separate measurement:

| Sorting configuration | Median execution diagnostic | Median unchanged-script wall time |
|---|---:|---:|
| Item 1 compiler | 7.54 ms | 12.13 ms |
| Updated compiler | 2.12 ms | 7.07 ms |
| Updated compiler, new optimizations disabled | 3.23 ms | 8.35 ms |
| Codon release | 0.90 ms | Not measured in this unchanged-script run |

The combined change is **3.55x faster in the execution diagnostic** and
**1.71x faster in unchanged-script wall time**. All print `0 4505 9993`.
The disabled control retains the better element facts, so it also improves;
it is not an exact reconstruction of the old compiler. Native specialization
reduces execution further from 3.23 to 2.12 ms. The timed wrapper's own wall
samples are recorded separately and are not mixed into the table above.
Codon remains about 2.37x faster in execution. Checked accesses and double
element storage remain candidates for a later, separately proved improvement.

The other workload controls had small changes of both signs; no general
speedup/regression or default O2/O3 improvement was established. Artifacts were
stored under `tests/.bench_artifacts/audit-implementation/` and `audit-item2/`.

### Comment-survey prototypes, 2026-10-08

At `bab8bffed6bd52cd789ba7f41bc9ac86235f661c`, a survey examined comments in
317 tracked code files, then measured selected runtime operations on WSL
x86-64/Clang 21 with `-O2 -flto -fuse-ld=lld`, five shuffled fresh-process
samples and a warmup. These were prototypes, not whole-program/compiler gains.
Bulk list operations and representative-based alias unions subsequently landed;
regex private-row reclamation also landed, independently of caching.

| Order | Current path | Evidence | Proposed change |
| --- | --- | --- | --- |
| 1 | List copying, extension, concatenation | 100k-element shallow copy: 285.83 us; reserved bulk-copy prototype: 18.78 us, **15.2x** | Reserve once, copy value/tag columns in bulk, publish length last |
| 2 | `statistics.mean` / `fmean` | Mean over 20k floats: 1832.80 us; sum-only scanner prototype: 618.06 us, **2.97x** | Skip exact square accumulation for operations that only consume the total |
| 3 | String-pattern regex calls | Compile + no-match search: 0.364 us; reuse compiled pattern + same search: 0.104 us, **3.5x** | Cache literal patterns lazily by pattern and flags; investigate bounded reuse for dynamic patterns |
| 4 | Unicode slicing and sequential character access | Full Unicode slice: 4.53 / 18.10 / 72.50 ms at 4096 / 8192 / 16384 characters | Walk UTF-8 once; use contiguous copying for step 1, a cursor for stepped traversal |
| 5 | `statistics.mode` | 1.09 / 4.32 / 17.54 ms at 1000 / 2000 / 4000 unique integers | Count with hashing instead of all-pairs equality |
| 6 | Collector after a historical allocation peak | One live empty list: 0.011 us; after releasing 10k / 100k other lists: 1.97 / 19.60 us | Skip free rows with occupancy metadata; compare update overhead with sweep savings |
| 7 | Compiler alias construction | Source contains a store-by-load Cartesian product per local; no compiler timing collected | Use a star of unions to form the same equivalence class |

The sum-only scanner preserved the existing runtime's bits across 102 results,
which exposed rather than repaired an existing CPython discrepancy:

```python
xs = [5.212969493731562e-308, 5.712788207809987e-309, 5.19722887e-315]
# CPython mean: 1.9280829447451493e-308
# Runtime/prototype mean at that checkpoint: 1.928082944745149e-308
```

Artifacts were under `target/perf-review/`, including validation and source
hashes. That WSL setup lacked the required LLVM 22, so the review did not
rebuild/time the full compiler or claim application-wide gains.

### Assembly investigation, 2026-10-12

The baseline was `f52b62731cdd60772f1928e61dd0475bc7d3c474`, macOS ARM64,
LLVM/Clang 22, reported CPU apple-m1. Isolated contiguous-f64 reductions used
the same recursive split and addition order, no fast-math/LTO, seven randomized
fresh-process samples plus warmup, mutated inputs and a consumed volatile result.
Allocation/setup were excluded. Dense C already emitted NEON instructions:

| Elements | Current runtime, ns/element | Dense C | Dense NEON | Current / dense C |
| ---: | ---: | ---: | ---: | ---: |
| 128 | 1.3851 | 0.1280 | 0.1195 | 10.83× |
| 65,536 | 1.4196 | 0.1761 | 0.1761 | 8.06× |
| 1,048,576 | 1.5653 | 0.1871 | 0.1929 | 8.37× |

The dense C disassembly already contains `fadd.2d` and vector loads. The generic reduction retains per-element branches, scalar accumulation through a stack array, and a 2-D path containing `sdiv`. The division is not executed for the measured 1-D input; dtype/dimension checks and scalar handling remain relevant there.

Explicit NEON improves the 128-element case by about 7% over dense C, ties at 65,536 and is about 3% slower at 1,048,576. These small differences need a tighter follow-up before choosing intrinsics. None measures hand-written assembly.

Both prototypes were bitwise identical to the baseline on 1,550 finite-data cases: lengths 0–300 and larger boundary cases, repeated 0.1, signed zeros, random signed values, cancellation-heavy values, and tiny magnitudes. This is an investigative prototype, not production validation: NaN payload behavior, floating-point exception flags, views, dtype conversion, and dispatch guards still need validation. The prototypes only accept contiguous f64 data. The existing generic path must remain for other layouts and dtypes.

These are **kernel speedups**, not whole-JIT or dataset speedups. The dataset benchmark does not use NumPy reductions. Production integration would add dispatch and handle validation, which the dense kernels omit.

Hash CRC, UTF-8 byte counting, reverse-search and collector tag filtering
already used ARM instructions; inline pool fast paths avoided extra calls.
These observations did not justify assembly. The later dense reduction C path
is described in the current NumPy section rather than remaining an open plan.

The separate dataset/JIT experiment had three samples, one warmup, checked
CPython output and timer imports that forced bytecode fallback:

| Mode | Execution | Complete launch and run |
| --- | ---: | ---: |
| Default archive JIT, O1 | 1238.647 | 1505.008 |
| Bitcode JIT, O1 | 1050.796 | 2101.953 |
| Archive JIT, O2 | 1245.489 | 1538.111 |

Bitcode reduces execution time by about 15%, but increases total time by about 40%. Its LLVM optimization/materialization medians are approximately 403/399 ms, versus 53/62 ms for default JIT. These measurements support testing selective inlining or cached compilation, not enabling whole-runtime bitcode by default. They do not isolate which helper accounts for the execution gain.

The timer wrapper imports `time`, causing the current source frontend to fall back to bytecode; frontend median is about 111 ms in this run. These launch numbers are not representative of source-only scripts. Phase timers can overlap/nest and must not be summed indiscriminately.

Kernel prototypes/disassembly were saved under `target/assembly-investigation/`
against a baseline source snapshot; dataset phase samples were in
`target/assembly-dataset.json`. Concurrent runtime edits were excluded from the
prototype checks. Reproduce with the original revision, not today's kernels.

### Complex carriers and memory ratchets

The earlier Mandelbrot experiment used N=64/MAX=1000 and hyperfine with 15
samples after three warmups on one machine: boxed 41.9 ms, power in registers
22.0 ms, unboxed temporaries 15.9 ms, hand-written parts 5.1 ms, Codon 27.3 ms.
These are historical source-shape/implementation comparisons. On a second
machine, three 25-run medians measured unboxed temporaries at 33.0 ms versus
two-slot globals at 17.4 ms. The hand-written squared-magnitude variant took
11.3 ms; it is not a semantics-equivalent substitute for `hypot` at extremes.

Memory ratchets historically measured module-level string/list/dict churn at
1.6/5.3/14.5 bytes per iteration against 5/10/30-byte ceilings, while many
function-region shapes measured flat. Later regex churn was approximately
0.1 B/iteration through 1.6 million iterations. These figures describe the
recorded test runs; `tests/memory_growth.py` is the source of current ceilings.

Tk command refcounting reduced one real-display run from about 605 to 109
B/widget, versus 70 for CPython on that machine. Later WSLg measured 75.6 and
failed a 30-byte headless ceiling; the matching headless bookkeeping run was
about 12.4. These are different environments and scopes, not contradictory
measurements or evidence of a fully resolved real-display lifecycle.

### Rejected value-representation experiment

The older design implemented and reverted NaN boxing after checking correctness
and performance. A return-ABI-only change added about 18% to one Fibonacci
measurement because callers/locals still used pairs. A complete boxed Int/Float
version passed its 89-program corpus but slowed N queens about 77% and knapsack
about 125% in that experiment. Runtime-dispatched container operands expanded
boxing/unboxing work; this was not evidence for changing today's defaults.

Two correctness lessons survive the rejected representation. Floating operations
can create NaN bit patterns that collide with a boxing signature, so a future
encoding must canonicalize them. Optimistic inferred return tags cannot decode
a tagged boxed result: the actual runtime bits determine its representation.
The landed Int/Float distinction retains the f64/i32 pair, and the public
`RuntimeValue` seam allows later representation experiments without making one
an assumed roadmap commitment.

### Object-graph allocation, 2026-12-12

`examples/autograd_gpt` builds and drops an autograd graph of tens of thousands
of `Value` instances per training step, each holding two small tuples. It ran
at about twice CPython's speed, and a `perf` profile put 40% of its time in
creating and releasing list rows. Every tuple literal reserved a list's eight
slots: a pair took a 64-byte value block and a 32-byte tag block to hold 24
bytes. Measured in one cloud container, 200 steps:

| Build | Time | Peak RSS |
|---|---:|---:|
| CPython 3.12 | 29.3 s | 38 MB |
| Before, source frontend | 14.7 s | 112 MB |
| Exact-length tuples (record 44) | 4.2 s | 76 MB |
| And one block per instance's slots (record 45) | 3.7-3.8 s | 76 MB |

Record 45 measured 0.947 s against 1.015 s of CPU time, the means of twelve
alternating 40-step runs; outputs were identical throughout. The thirteen
`tests/cases/benchmark_*` programs were unchanged within noise at 25 to 41
rounds each.

Rejected: keeping each pool class's free blocks on a pointer array instead of
threading the link through the blocks. The profile blamed the intrusive list's
dependent cache misses, but eight alternating runs measured 1.040 s against
0.977 s, slower if anything, and it was reverted. Prefetching the next free
block, tried earlier, also made no measurable difference. What remains in the
profile is mostly attribute and tuple reads through the per-table columns
(generation, pointers, length) on cold rows.
