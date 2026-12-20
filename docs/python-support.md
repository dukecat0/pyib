# Python language and package support

This page owns the detailed language surface and limits. Build/run commands
stay in the [root README](../README.md); compiler/runtime contracts and the
shared roadmap stay in [DESIGN.md](../DESIGN.md). Run commands from the
repository root.

## Native language surface

NumPy's native subset and the shared ufunc implementation are described in
[the NumPy reference](../DESIGN.md#numpy).
Large `float64` matrix products can use standalone OpenBLAS kernels in AOT and
JIT modes, with automatic scalar fallback. No Python runtime is needed by the
generated executable. See [docs/numpy-benchmarks.md](numpy-benchmarks.md) for measurements
and [backend setup](../DESIGN.md#numpy).

- **Values**: integers, floats (CPython-matching repr), strings, lists, dicts,
  sets, tuples, ranges, `None`, booleans; structural equality for containers,
  and `repr()`/`str()` with recursion markers for cyclic lists, tuples and dicts.
- **Strings**: f-strings, `str()`, concatenation, comparison, common methods
  (`lower`, `upper`, `strip`, `split`, `join`, `replace`, ...), Unicode case
  mapping (including `casefold`), `isidentifier`, `expandtabs`, and exact
  `removeprefix`/`removesuffix`. `find`/`rfind`, `index`/`rindex` and `count`
  accept optional start/end bounds measured in Unicode code points.
  `split`/`rsplit` accept `sep` and `maxsplit` (including keywords), recognize
  Unicode whitespace, and preserve the unsplit remainder. `replace` accepts a
  count and supports empty-pattern insertion between characters.
- **Control flow**: `if`/`elif`/`else`, `while`, `for` over lists/dicts/sets/
  strings, comprehensions, unpacking (`a, *rest, b = seq`). Direct dict loops
  detect size changes; iterable builtins consume insertion-ordered dict keys.
- **Functions**: nested defs, closures with `nonlocal`, functions as values,
  positional-only and keyword-only parameters, native runtime defaults,
  keyword calls through function values, decorators. Default-scope limitations
  are listed in [docs/python-support.md](#implemented-prerequisites).
  Proven `typing.overload` groups compile their final implementation natively,
  retaining stub-default evaluation and a shared dummy that raises `NotImplementedError`.
- **Generators**: `yield` and `yield from`, driven by iteration only.
- **Classes**: `__init__`, attributes, methods with `self`, single/multiple
  inheritance, `@property` with direct same-class setters and deleters,
  `super()`, `@staticmethod`/`@classmethod`, and base calls through the class
  (`Base.__init__(self, x)`, `Base.method(obj, ...)`), which find the method
  along the named class's MRO; reading such a method as a value
  (`f = Base.method`) is still refused.
  Classes with lowered method defaults capture straight-line class data and
  defaults in source order, including reads of earlier class-local values.
  Custom method decorators can return native functions or closures, with
  retained captures, inheritance, `super()`, and outer static/class binding.
  Statically described mutable dataclasses generate native constructors,
  inherited fields and per-instance default factories, display methods, and field equality;
  supported forms and remaining gaps are
  listed in [docs/python-support.md](#implemented-prerequisites).
  String marker subclasses with a single base and no custom members retain
  native string behavior and class identity.
  Native `tuple` type values support aliases, `isinstance`, callable factories,
  exact-tuple constructor identity, and shared empty constructor/literal results.
  Module-level class decorators receive native class values and bind their
  returned values at runtime. Dynamic bases and runtime class mutation remain unfinished.
  `__setattr__` overrides run for every attribute store and `setattr()`, with
  `object.__setattr__` and `super().__setattr__` as the raw store; `__getattr__`
  answers misses, including method calls and run-time-named `getattr`/`hasattr`.
  Instances whose class defines `__call__` are callable from attributes
  (`self.fc(x)`). `__getattribute__` and `__delattr__` are refused
  ([design](../DESIGN.md#attribute-protocol-__setattr__-and-__getattr__)).
  Plain `typing.NamedTuple` declarations use immutable native tuple storage,
  with named fields, constructor defaults, tuple equality/hashing, and class identity.
  Ordinary methods, generator methods, static/class methods, and read-only
  properties use native dispatch. `__repr__` and `__bool__` overrides also run
  natively, including nested rendering and `any`/`all`. Operators dispatch to
  `__neg__`, `__invert__`, `__abs__`, `__lt__`/`__le__`/`__gt__`/`__ge__` (any
  return value), `__matmul__` and the bitwise dunders as well as the arithmetic
  ones ([design](../DESIGN.md#operator-protocol-unary-orderings--bitwise-and-abs)).
  `__getitem__` receives slice objects and tuples (`t[1:, 0]`), and a key held
  in a variable indexes a list, a string or an ndarray as the same index
  written in place would. The `slice()` builtin builds the same objects, with
  `start`/`stop`/`step` and `isinstance(k, slice)`, and `id()` is an int that
  is equal exactly when `is` holds; Ellipsis keys on instances remain
  unfinished ([design](../DESIGN.md#slice-objects-and-run-time-keys)).
  A class wrapping an ndarray may reuse its names (`shape`, `sum`, `T`), and
  `__eq__`/`__ne__` may return a non-bool such as an elementwise mask
  ([design](../DESIGN.md#wrapper-classes-over-ndarrays));
  [`examples/torch_subset`](../examples/torch_subset/README.md) is a PyTorch
  subset built this way.
  Other special methods, class decorators,
  runtime metadata APIs, and named-tuple subclasses remain unfinished.
  Single-inheritance `threading.local` subclasses use per-thread native storage
  and retain constructor arguments. Native thread creation and locks remain
  unfinished; see [Rich status](#implemented-prerequisites).
- **Built-in type values & callables**: `str`, `int`, `float`, `bool`, `tuple`,
  and `object` (`object()` sentinels, `isinstance(x, object)`, `issubclass(C, object)`,
  `type(object()) is object`) can be stored, passed, used as keys or callbacks, and
  called using native conversions. Common builtins (`len`, `abs`, `repr`, `ord`,
  `chr`, `hex`, `sorted`, `reversed`, `sum`, `any`, `all`, `min`, `max`, `round`,
  `iter`, `hash`, `id`, `next`) and bound builtin methods (e.g.
  `frozenset(kwlist).__contains__`, `xs.append`, `d.get`) can be passed and called
  as first-class values in both frontends. `min`/`max` support 3+ positional
  arguments as well as `key=` and `default=`; `zip()` drains generators bounded by
  earlier finite iterables. `isinstance` supports these types, user and exception
  classes, and nested tuples. Broader type-object support remains incomplete; see
  [docs/python-support.md](#implemented-prerequisites).
- **Exceptions**: full `try`/`except`/`else`/`finally`, typed and bare clauses,
  user subclasses of `Exception`, `raise X from Y`, `assert`, and bare re-raise
  with nested handler state restored on exit. A read of a local that no
  assignment reached raises `UnboundLocalError` (a `NameError`) where CPython
  checks it, in both frontends and in generators. `del` of a local unbinds it,
  so a later read or a second `del` raises the same way. `del` of a module
  global (or of a `global` name in a function) unbinds it too: every read of a
  name some `del` names is checked and raises `NameError`. A global that is
  never deleted still reads unchecked, so reading one before any assignment
  ran does not raise. `except E as e` unbinds `e` when the handler ends.
  `BaseException` is the root above `Exception`, so `issubclass(BaseException,
  Exception)` is False and a class deriving from `BaseException` directly is
  not caught by `except Exception`. `issubclass` accepts exception classes,
  including `type(e)` of a caught exception.
- **Imports**: local modules, installed pure-Python packages, and non-native
  pure-Python standard-library modules compiled into one binary, with aliases,
  star imports (`from mod import *` honoring `__all__`), transitive imports, and
  namespace packages. Resolution order is: local script
  directory, exact-name native builtin modules (allowing unregistered submodules
  of partially native packages to resolve from pure-Python source without loading
  their native parent), `PYIB_PACKAGE_PATH` / `PYTHONPATH`, pure-Python stdlib
  (`PYIB_STDLIB_PATH`, optional cached pinned CPython 3.12.3 pack via
  `make stdlib-pack` / `PYIB_OFFLINE=1`, or the host `PYIB_PYTHON` `Lib/`
  directory), and installed `site-packages`. Optional C-accelerator guards
  (`try/except ImportError` or `ModuleNotFoundError`) statically fold to their
  pure-Python fallback branch in both frontends; unguarded binary-extension
  imports remain hard compile errors. Unmodified pure-Python stdlib modules such
  as `colorsys`, `heapq`, `keyword`, `bisect`, and `stat` compile directly across
  both frontends and AOT/JIT. Pre-LLVM reachability tree-shaking prunes
  unreachable functions/generators before codegen (`PYIB_NO_TREE_SHAKE=1`
  disables it), and `source-only` caches parsed stdlib units on disk
  (`PYIB_CACHE_DIR`, `PYIB_NO_CACHE=1`).
  Packages and pure-Python stdlib modules must stay within the supported Python
  subset; see [Rich status](#implemented-prerequisites).
- **Standard library** ([extension guide](../DESIGN.md#standard-library)): selected `os`/`os.path`/
  `sys` (including `sys.platform`, `sys.argv`, standard streams, and
  `sys.implementation` with `name == "pyib"`, `cache_tag == None`,
  `version == (3, 12, 3, 'final', 0)`, `hexversion == 0x030c03f0`)/`string` members, `os.environ`, `pathlib.Path` (construction, `/`,
  `.name`, `.parent`, `mkdir`, `exists`, `open`), `readline` behind `input()`,
  `statistics` (exact rational arithmetic, matching CPython to the last
  digit), `re` (a Thompson NFA over code points, with Unicode `\w`/`\d`/`\s`
  and `re.ASCII`; lookahead is supported, while backreferences and
  lookbehind are refused by name rather than approximated), and
  `json.loads`/`json.load` (CPython 3.12's decoder: the same values, numbers
  and error messages, raised as ValueError) and `json.dumps` (`indent`,
  `sort_keys`, `ensure_ascii`, `separators`), and
  `collections.defaultdict`/`Counter`/`OrderedDict` (misses, reprs, `type()`,
  `most_common`/`update`/`subtract`/`total`/`elements`, `move_to_end`,
  `popitem(last=)`; a defaultdict factory may be a builtin type, a class or
  a function that captures nothing; no Counter arithmetic or `deque` yet).
- **Bytes**: `str.encode`, `bytes()`/`bytes(n)`/`bytes(ints)` and
  `bytes.decode` with UTF-8's `strict`, `replace` and `ignore` handling,
  matching CPython's error text. Bytes literals (`b"..."`) are bytes, with
  `+`, `*`, indexing, slicing and `in`.
- **Context managers**: `with` over files opened via `Path.open()` and over
  instances of classes defining `__enter__`/`__exit__`, which run on every exit
  path; a true `__exit__` answer swallows the exception
  ([design](../DESIGN.md#context-managers-__enter__-and-__exit__)).
- **Terminal output**: `sys.stdout`/`sys.stderr` and their original-stream
  aliases, with `write`, `writelines`, `flush`, `fileno`, and `isatty` on POSIX.
  `time.monotonic()` and `time.perf_counter()` use the OS monotonic clock.

Unsupported constructs are rejected with an error naming them, or lowered to a
stub that writes a line to stderr and exits if called (`PYIB_STRICT=1` makes
them fail the compile instead). See DESIGN.md for details on each area.

### Staged arbitrary-precision integers

Integer literals have exact decimal transport in both frontends, including
values larger than i64. An inline value uses the existing f64 payload only
when its original i64 survives conversion exactly; other values use a
GC-traced, generation-checked BigInt handle with a separate internal tag.
Both representations are Python `int`, not different public numeric types.
Decimal printing, `str`/`repr`, truth testing, Python `int` class identity and
`isinstance` checks, plus storage in supported containers, instance attributes
and suspended generators retain the original integer value.

Integer `+`, `-`, `*`, `//` and `%` use exact integer operations, never float-first
arithmetic. Each operation promotes independently on overflow or when its
result leaves `[-(2**53-1), 2**53-1]`; a result back in that interval demotes.
Promotion uses the already-evaluated operands without repeating calls or
other side effects. Negation, numeric equality and integer-only `sum`
accumulation also understand heap integers. Existing exactly representable
wide inline literals remain accepted for compatibility with the older subset.

Integer division floors toward negative infinity; a nonzero remainder has the
divisor's sign. `divmod(a, b)` computes both results together, with independent
promotion/demotion tags, and preserves `a == b*q + r`. Integer zero divisors
raise catchable `ZeroDivisionError`. Discarded pairs release their freshly
created heap elements when the existing escape analysis proves none outlive
the region; returning or retaining an element disables that deep release.

Heap integers also support ordering (`<`, `<=`, `>`, `>=`, including `NaN`,
sorting, and `min`/`max`), bitwise operations (`&`, `|`, `^`, `~`, `<<`, `>>`
with exact infinite two's complement and arithmetic right shift), powers
(`**`, 2-arg and 3-arg `pow(a, b, mod)` including modular inverses and negative
moduli), true division (`/`), mixed `BigInt`/`float` arithmetic, `abs`, `hex`,
`int(str[, base])` (bases 0 and 2..36), `float(bigint)`, `int(float)`,
`hash(bigint)`, and dict/set keys. Indexing/range bounds, `round`/`chr`/
`complex`, and `__int__` conversion hooks remain unsupported on heap integers
and receive named refusals.

See [BigInt verification](../tests/README.md#staged-bigint-support) for the
production AOT/JIT, linkage, GC and sanitizer checks.

Inline integer shifts handle counts beyond the machine word width; negative counts
raise `ValueError`, and left-shift results retain the arithmetic domain limit.
The source frontend also supports `<<`, `>>`, `<<=`, and `>>=` through the same
checked IR path.
Its native subset also includes list/set/dict comprehensions, `{**d}`
dictionary unpacking, `from mod import *` star imports, f-strings with
literal format specs, generators and `yield from`, generator expressions with
captured locals, nested functions and lambdas, `nonlocal`, function decorators,
class body annotations and computed attributes, module-level class decorators,
custom method decorators, `@prop.setter`/`@prop.deleter`,
variadic parameters, starred unpacking, file context
managers, exception cleanup and chaining, ordinary slice assignment, assignment
expressions outside comprehensions, constant tuple repetition, and `global` declarations.
For measured source-only coverage and remaining gaps, see [the frontend worklist](../DESIGN.md#frontends) for remaining gaps.
`round()` raises the appropriate numeric errors for non-finite integer results
and decimal rounding overflow, and preserves non-finite floats and signed zero
when `ndigits` is supplied. See `tests/cases/numeric_edges.py` for the covered cases.

## Sequence, Unicode and terminal limits

`list.index(value[, start[, stop]])` and `tuple.index` accept negative
bounds and return original sequence positions. A missing item raises
`ValueError`; the scan stops at the first match and supports user equality
methods, including exceptions and list mutation during comparison.

String Unicode tables follow CPython 3.15 / Unicode 17.0. `isidentifier()`
checks XID rules, including underscore; Python keywords also return true, as
in CPython. String search bounds accept integers, booleans and `None`.
Sequence index bounds and split/replacement limits accept integers and
booleans; custom `__index__` objects remain unsupported. `expandtabs()` accepts an integer or
boolean tab size (also as `tabsize=`), within the signed 32-bit C integer
range. Results must fit the runtime’s 32-bit string buffers; oversized
results stop with a named size error.

Tk support includes display-free `tkinter.Tcl()`, explicit StringVar masters,
and Variable trace registration, inspection and removal. Traces retain captured
callbacks across collection and deliver the Tcl name/index/operation arguments.
See [the Tkinter reference](../DESIGN.md#tkinter) for tested call forms and remaining boundaries.

## Rich package compatibility

Full Rich support is **not implemented**. The target is the real Rich package
compiled into standalone native programs, without a CPython execution fallback.
The package can now be discovered, but its runtime semantics exceed the compiler's
current subset. A successful terminal primitive test does not establish Rich
compatibility.

## Implemented prerequisites

- Pure-Python source discovery across both the bytecode frontend and the Rust
  `source-only` frontend from the script directory, `PYIB_PACKAGE_PATH`,
  `PYTHONPATH`, pure-Python stdlib (`PYIB_STDLIB_PATH` or the host `PYIB_PYTHON`
  stdlib directory, enforcing the CPython 3.12–3.15 version fence whenever
  `PYIB_PYTHON` is consulted), user packages, and the build interpreter's
  site-package paths. When `PYIB_STDLIB_PATH` is explicitly set, `source-only`
  needs no host Python lookup.
  The extractor runs with `-S`; package initializers, site startup hooks, and
  executable `.pth` lines are not executed during compilation. Declarative `.pth`
  paths are read. Virtual environments honor `pyvenv.cfg`, including isolation
  from system and user packages when the selected Python runs with `-S`.
  Native registry modules such as NumPy and native stdlib modules retain their
  native implementation per exact module name instead of loading an installed or
  `Lib/` copy, while unregistered submodules of partially native packages can
  still resolve from pure-Python source. Optional C-accelerator imports guarded
  by `try/except (ImportError, ModuleNotFoundError)` statically fold to their
  pure-Python branch during import discovery.
- Regular and namespace packages, relative imports, source encoding cookies, and
  `from package import submodule`, including retaining that submodule's native
  initializer and dependencies. Binary extension modules and sourceless bytecode
  receive explicit diagnostics. Rebuilt C extensions can opt into static linkage
  and copied-value calls through the separate
  [C API compatibility interface](../DESIGN.md#c-api-compatibility). Arbitrary import hooks and zip packages are not
  supported by this source loader.
- Statically false `typing.TYPE_CHECKING` branches removed before import discovery.
  Conflicting bindings disable this transformation; runtime typing expressions
  remain subject to normal compiler checks. Unshadowed `__name__` comparisons
  are also folded, so imported modules' `__main__` demos do not add imports or
  replace their actual API bindings.
- Native property getters, direct same-class `@name.setter` / `@name.deleter`
  definitions, and ordinary instance-attribute deletion. Inherited accessors,
  overriding read-only getters, class-namespace rebinding, catchable missing
  accessor errors, and exceptions raised inside accessors are supported.
  Accessor dispatch is explicit in IR so effect, escape, and GC analyses see
  the calls, including ordinary attributes sharing a descriptor's name.
  Runtime property objects, inherited descriptor copying (`@Base.x.setter`),
  arbitrary descriptor protocols, and dynamic class mutation remain unfinished.
- Native `sys.stdout`, `sys.stderr`, `sys.__stdout__`, and `sys.__stderr__` on
  POSIX. They borrow the actual process streams, preserve repeated-read identity,
  and support `write`, `writelines`, `flush`, `fileno`, and `isatty`.
  Closing borrowed standard streams is explicitly refused: generated print fast
  paths still use libc streams directly. This is not a complete `TextIOWrapper`
  implementation; input streams, stream replacement, encoding attributes, and
  catchable stream I/O errors remain unfinished.
- Native `time.monotonic()` and `time.perf_counter()` from `CLOCK_MONOTONIC`.
  No timestamps or terminal attachment results are fabricated at compile time.
- First-class native `str`, `int`, `float`, `bool`, and `tuple` values: aliases, function
  arguments and defaults, container elements, dictionary keys, identity and
  equality, representation, and `__name__` / `__qualname__` / `__module__`.
  Their zero- and one-positional-argument constructors use native conversions,
  including calls through mixed user-function/user-class/builtin collections,
  `map`, and sorting keys. No Python callable is retained in the executable.
  `isinstance` accepts these types, user and exception classes, and nested tuples;
  it preserves short-circuit behavior and raises TypeError for invalid class
  arguments. Native enum subtype checks and NumPy float64 scalars' Python float
  inheritance are preserved.
  Tuple construction preserves an exact tuple's identity and copies named-tuple
  elements into a plain tuple while retaining their identities. Native iterable
  inputs include generators, Unicode strings, containers, ranges, and enum
  classes. Zero-argument constructors, empty tuple literals, and empty results
  materialized from other iterables share one native tuple, rooted through
  collection and reset during runtime teardown. Existing tuple inputs retain
  their identity; empty-tuple identity from slicing, concatenation, and other
  native APIs remains unfinished.
  Zero-field named tuples retain distinct instance and class identities.
  Ordinary tuples expose the native `tuple` value through `__class__`.
  Other builtin type values, `type()` / `issubclass()`, runtime generic aliases,
  general builtin inheritance, extended constructor signatures, and conversion hooks
  outside the existing native conversion subset remain unfinished.
  Direct scalar builtin bases receive an explicit diagnostic rather than being
  compiled as ordinary user objects without their builtin storage, except for
  the supported string marker layout below.
- Native marker subclasses declared with a single `str` base, and subclasses
  of those markers. Their string data and class identity live together in the
  native string table, preserving `isinstance`, `__class__`, equality, hashing,
  supported string operations, and garbage collection. Constructors accept zero or one
  positional argument, including calls through class values. `str(marker)`
  produces a plain string; nonempty formatting that leaves text unchanged
  preserves the marker and its identity, matching CPython. Tests include the
  actual `pygments.lexer.include` class definition from installed Pygments.
  Custom members, instance attributes, mixins, aliased or rebound builtin bases,
  encoding constructors, and general builtin subclass layouts remain unsupported.
- Native keyword-only parameters and defaults, including required keywords,
  mixed positional defaults, positional-only restrictions, `*args`, `**kwargs`,
  calls through function/closure/class values, and keyword calls through `super`.
  Functions and generators retain evaluated defaults in native GC roots, so
  expressions run once at definition time and mutable defaults preserve identity.
  Methods with keyword-only signatures in straight-line module-level classes
  evaluate defaults during native module initialization; inherited, static and
  class methods share the same binding rules. Participating classes capture
  all method defaults and simple class data assignments in source order,
  including calls and reads of previously assigned class-local names. Captures
  preserve mutable identity, rebinding snapshots, private-name mangling, and GC
  roots. Class and instance reads share captured data through C3 inheritance;
  instance stores and deletion preserve the class fallback. Computed data
  capture currently requires a class with lowered method defaults, method
  decorators, class decorators, or dataclass definition preludes. Scalar constants retain their existing static path.
  Constant tuple defaults (`children=()`) bind in both frontends. A function
  hands back the tuple its `def` stored, so identity holds as in CPython; a
  method's default is an equal tuple built at each call that omits it, so
  `Node().children is Node().children` is `False` there.
  Runtime descriptors/function binding in captured assignments is explicitly
  refused. Nested classes, class control flow, scope-producing
  expressions, namespace introspection, computed special members/bases, and defaults on nested or loop-defined
  functions remain explicitly unsupported. Captured closures can take
  required keyword-only parameters; closure defaults need per-function storage.
  The source frontend lowers the same keyword-only signatures and starred or
  `**mapping` calls, so torch-style `def zeros(*size, dtype=None)` APIs need
  no CPython for compilation. A call bound through `*sequence` or `**mapping`
  raises CPython's TypeError at run time for a missing or doubly supplied
  argument. So does a call with plain positional and keyword arguments that
  cannot bind -- too many or too few, an unknown, duplicate or positional-only
  keyword, or arguments to a class without `__init__` -- with CPython's
  message, raised when the call runs rather than refused at compile time.

- Native application of class decorators on single, straight-line module-level
  declarations with static native layouts, including supported named tuples.
  Decorator expressions evaluate from top to bottom before class data and
  method defaults; applications run from the innermost to the outermost
  decorator. Decorators receive the actual native class value. The final
  returned value is kept in a rooted module binding, so later construction and
  imports use that result, including replacement classes and native callables.
  The previous binding remains visible until all applications finish; an
  unbound read uses an explicit IR check that raises `NameError`.
  Source extraction does not execute decorator code. This path uses the
  ordinary native callable dispatch and contains no package-name recognition.
  Runtime bases, metaclasses, repeated/nested declarations, class-creation
  hooks, exception-class decorators, runtime method installation, and function
  metadata remain unsupported. Stacked decorators on statically lowered
  dataclasses still require further lowering support.

- Native custom method decorators in straight-line module-level classes.
  Decorator expressions evaluate before defaults, in source order, and apply
  from the innermost to the outermost decorator. Returned native functions and
  closures remain GC roots and receive ordinary method binding, including C3
  inheritance, overrides, `super()`, and explicit class calls. Outer
  `@staticmethod` and `@classmethod` decorators retain their binding behavior,
  including class values forwarded through unknown-typed wrapper parameters.
  Raw method bodies retain their lexical class scope; nested decorator closures
  correctly forward free cells through multiple enclosing functions. Analysis
  does not assume a decorated method's original signature, return type,
  generator result, allocation ownership, or receiver retention.
  Decorated generator functions can be passed to the decorator and native calls
  still create suspended frames; general generator-function values and iteration
  of generators through unknown-typed results remain unfinished.
  Private method names, special-method decorators, decorated properties, async
  methods, repeated method definitions in decorated namespaces, and decorators
  returning other descriptor layouts receive explicit refusals. Function metadata,
  `functools.wraps`, general `*args`/`**kwargs` forwarding, and closure defaults
  remain prerequisites for the actual Rich `group()` wrapper.

- Native initialization for statically described, mutable, module-level
  dataclasses with statically known native bases. The source pass reads annotations before
  erasure and generates native methods without executing Python decorators.
  Supported forms include imported decorator aliases, scalar field defaults,
  positional and keyword-only fields, `field(init=..., repr=..., compare=...,
  kw_only=..., default=...)`, `__post_init__`, and custom initializers and display
  methods. Generated display handles recursive references and clears its guard
  when a field's display raises. Ordinary subclasses inherit the constructor
  and display their own class name. Same-class equality compares selected
  fields; instances with `__hash__ = None` raise TypeError in dictionaries and
  sets, including tuple keys. Instance slots correctly override class defaults
  when the receiver's type is unknown to the compiler.
  `field(default_factory=...)` captures the factory during native class
  initialization and invokes it only for omitted arguments. Functions, classes,
  lambdas, closures, scalar type values, and unshadowed `list`, `dict`, and `set`
  factories use native calls. Builtin container factories produce fresh storage
  per instance; custom factories preserve their returned objects. Explicit
  values, including `None`, bypass the factory. Keyword-only and `init=False`
  fields preserve field order, factory exceptions stop subsequent initialization,
  and disabled or custom initializers do not run factories automatically.
  Factory expressions and method defaults, including positional method defaults,
  evaluate in source order without executing source code at build time.
  Single, multiple, and diamond inheritance merge fields in reverse C3 order,
  retaining overridden fields' positions, keyword-only settings, scalar defaults,
  and captured factories. Inherited factories retain their original callable
  across source modules and package re-exports; child constructors use their
  own omission sentinels. Ordinary intermediate classes, inherited
  `__post_init__`, and disabled/custom initializers preserve native dispatch.
  Class layouts, ordinary method/property lookup, and class constants share C3
  order; inconsistent native hierarchies receive explicit diagnostics.
  Frozen, ordered, slotted, dynamically based, nested/repeated declarations,
  computed field defaults, `ClassVar`, `InitVar`, `KW_ONLY`, custom hashing,
  and runtime dataclasses APIs/introspection remain unsupported. Equality uses
  the existing native object protocol; general reflected comparison and
  `NotImplemented` dispatch remain unfinished. Factories reading class-local
  names and rebound builtin container names are explicitly refused. Builtin
  `tuple` factories, including aliases, now share the canonical empty tuple;
  explicit field values bypass the factory as with other native callables.
  Base recipes reject custom allocation, attribute and subclass hooks,
  descriptors used as field defaults, rebound bases, and computed namespaces.
  Thread-local bases use the native storage and initialization described below.
  Cooperative `super()` across multiple inheritance
  still needs receiver-dependent dispatch.

- Native lowering of proven `typing.overload` declarations, including imported
  aliases and `typing` module aliases. Contiguous declarations followed by an
  implementation work for module functions and methods in supported module-level
  classes, including special methods, static/class methods, and dataclass bases.
  Stub defaults evaluate in source order during native initialization; exceptions
  stop the definition, and unreachable stub bodies add no imports. Intermediate
  bindings use one native dummy callable shared across source modules, preserving
  identity and raising `NotImplementedError`, including its `RuntimeError` parent.
  The final implementation retains its body, defaults, and supported decorators.
  Recognition preserves ownership of local `typing` modules and gives up when
  aliases or structural decorators can be rebound. Orphan/noncontiguous groups,
  nested or loop-defined declarations, extra stub decorators, and reads of an
  intermediate static/class descriptor receive explicit refusals. Async execution,
  runtime annotations/function metadata, `get_overloads`, and `clear_overloads`
  remain unsupported.

- Module-level `typing.NamedTuple` class declarations, including proven
  imported aliases and `typing` module aliases. Instances use native tuple
  storage with a class-id column: indexing, slicing, iteration, unpacking,
  equality with ordinary tuples, and dictionary/set hashing retain the existing
  tuple behavior. Constructor calls support positional and keyword fields,
  trailing defaults evaluated once during native initialization, and calls
  through native class values. Field reads preserve their value/tag and mutable
  identity; field assignment/deletion raises `AttributeError`. Default representation
  includes the type name and field labels, and `__class__` / `isinstance` retain
  the record's identity. Class metadata owns its bytes, GC traces tuple elements,
  and recycled rows reset their class identity. Ordinary methods, native
  generator methods, static/class methods, and read-only properties dispatch
  using that tuple class identity, including mixed ordinary-object receivers.
  Methods retain native exception propagation and keyword/default binding.
  Field and method defaults evaluate in class-body order, once per definition;
  method defaults can capture earlier field defaults and share their mutable
  identity. Tuple method lookup only inherits `count`/`index`, so custom names
  such as `extend` cannot reach mutating list operations.
  Native `__repr__` and `__bool__` overrides use tuple callbacks shared by
  direct calls and runtime operations: nested containers, `repr`, `str`,
  f-strings, branches, `not`, and `any`/`all`. Return values must be strings
  and booleans respectively; invalid types raise `TypeError`. Exceptions stop
  rendering/truth tests and preserve short-circuit behavior. Custom representation
  results preserve string identity and are not assumed to be fresh allocations.
  A failed container
  representation does not write partial text; `print` preserves preceding
  arguments and stops before its remaining arguments/end. Truth tests become
  explicit calls in the common IR before analysis; escape handling accounts for
  protocol methods retaining their receiver. Callback registration resets on
  tuple-table teardown, and existing GC restrictions still prevent collection
  inside unenumerated C callback frames.
  List/dictionary rendering rereads container storage after callbacks and
  captures dictionary pairs before invoking either representation method, so
  clearing or growing the rendered container does not invalidate buffer reads.
  Standalone differential tests use the complete installed
  `rich.color_triplet.ColorTriplet` class, including its three properties, and
  the complete unmodified `rich.text.Span` class, including representation,
  truthiness, and ordinary methods. This does not establish that the Rich modules import.
  Other special methods, method decorators beyond the supported builtin
  descriptors, writable properties, generic or multiple bases, subclasses,
  nested/repeated declarations, defaults reading class-local fields, functional
  named-tuple factories, annotations and runtime metadata APIs remain unfinished.
  Bound method values, calls through field attributes, shadowed tuple methods,
  and explicit calls to tuple initializers remain unsupported until their
  binding behavior is implemented.
  Special-method overrides currently require undecorated non-generator methods
  taking exactly one receiver, with no defaults or additional parameters.
  Application-defined methods, including double-underscore names that are not
  Python runtime hooks, use ordinary native method binding. Isolated
  differential tests use the installed `rich.segment.Segment` and
  `rich.color.Color` field recipes and unchanged `__rich_repr__` bodies,
  consuming their arguments with native `isinstance(argument, tuple)` checks.
  Those recipes exclude class decorators and unrelated methods.
  Native tuple repetition supports `tuple * int`, `int * tuple`, and rebinding
  `*=` with native integer/boolean counts, including dynamic operands. A count
  of one preserves exact tuple identity; NamedTuple repetition produces plain
  tuples. Zero/negative counts use the canonical empty tuple, and repetition
  shares child references. Ownership analysis retains borrowed tuple sources
  and copied children. Invalid scalar counts raise TypeError; sizes beyond the
  native 32-bit sequence limit raise OverflowError. General `__index__` hooks,
  enum counts, and NumPy scalar counts remain explicitly unsupported.
  A differential probe runs the installed `rich.live_render.LiveRender`
  `position_cursor` and `restore_cursor` bodies unchanged, using the installed
  ControlType declaration and a local argument-capture function in place of
  Control. This checks their repeated command tuples, not terminal rendering.
  `tests/fuzz_namedtuples.py` verifies metadata ownership, GC, row reuse and
  repeated teardown; `PYIB_SANITIZE=1` enables ASan/UBSan.

- Native class-name lookup: `Class.__name__` and `self.__class__.__name__` read
  the class name independently of an instance field named `__name__`.
  Escaping generator exceptions propagate to their caller and close the frame;
  an escaping `StopIteration` becomes `RuntimeError` with the original cause.
  These features use the shared runtime and compiler paths for all packages.

These operations are tested against CPython under pipes and pseudo-terminals,
including output flushed before process exit. Source-package executables are
also run after hiding their script and libraries, with Python removed from PATH.
Both archive and bitcode runtime linkage are exercised in AOT and JIT modes.
Descriptor, scalar type-value, string-subclass, keyword-default, overload, and dataclass
cases run with optimization disabled and GC stress enabled.

## Native thread-local subclasses

`runtime/thread_local.c` provides native storage for a local object's attributes
on each OS thread. The object retains one class and identity, while threads get
separate slot rows and a lazy initializer callback. Reentrant accesses during
initialization see the same partial row. A failed lazy initializer discards that
row and allows a later access to retry with fresh storage. A failed constructor
retains partial attributes when the object escapes, matching CPython. Allocation
and construction's first initialization are separate ABI operations.

Single-inheritance subclasses of `threading.local` and `_thread._local` compile
to this layout, including mutable native dataclasses, inherited initializers,
properties, field factories, and keyword constructor arguments. Constructor
arguments are bound and saved in a native tuple; GC traces that capture through
the owning object. Native callbacks use those saved values for each thread's
initialization and propagate exceptions before attribute storage is indexed.

GC traces every thread's slots when their owning object is reachable. Only
active initializers root their receiver; idle registry entries and cycles through
local attributes do not keep an otherwise unreachable object alive. Collection
unlinks entries from all affected threads. OS thread exit releases that thread's
slots, and recycled thread/object IDs cannot inherit old attributes.

The backend has a recursive execution guard for foreign threads accessing the
shared runtime tables. Callers must hold it around all runtime access and release
it before waiting on another runtime thread. It does not yet suspend and restore
generated frames, root stacks, or exception state across thread execution.
Generated programs enter the guard during setup and clear the current thread's
local entries at normal exit. Python's `threading.Thread`, locks, and general
threaded execution remain unfinished. Direct `local()` instances, dynamic
attribute names, runtime local-type introspection, multiple local inheritance,
`__slots__`, and custom allocation/attribute hooks remain explicitly unsupported.

`python3 tests/fuzz_thread_local.py` exercises the ABI with real POSIX threads,
including GC while threads are parked, initializer failure/retry and collection,
thread exit, repeated thread creation, stale cleanup, and runtime teardown.
`PYIB_SANITIZE=1` enables ASan/UBSan. The harness is discovered by `make test`.

## Remaining compiler work

The isolated Rich 13.7.1 console import graph now passes the `pygments.lexer.include`
string marker declaration, keyword-only defaults, and the native dataclass
field recipe used by `rich.console.ConsoleOptions`. A differential test uses
that installed class's actual fields and `ascii_only` property independently
of its other dependencies. Another differential test uses the installed
`rich.table.Column` field recipe, including its list factory and scalar property.
The console import passes the `rich.console.ConsoleThreadLocals` field recipe
and the class data/default captures in `Console.__init__`. A differential test
uses the installed Console constructor signature, default expressions, and
`_environ = os.environ` assignment, with rendering dependencies isolated.
The class-definition pass now accepts the ordinary `@group()` method decorator
shape in `Traceback`. This does not establish that Rich's wrapper can execute:
its function metadata and dynamic argument forwarding are still unfinished.
The isolated import now passes the repeated `@overload` declarations in
`rich.containers.Lines`. A differential test isolates its actual constructor,
representation, and indexing methods and runs both native execution modes and
runtime linkages with optimization enabled/disabled and GC stress.
Named-tuple storage, ordinary methods, read-only properties, and native
representation/truthiness callbacks are implemented. The complete `rich.text.Span`
class now passes standalone differential tests without removing its special
methods. Class-decorator application now uses native class values and runtime
bindings. The `@rich_repr()` decorator on `rich.segment.Segment` still requires
method installation on class objects, function metadata, and
the decorator implementation's other Python dependencies. The earlier
package-specific source replacement has been removed. The fixture in
`tests/native_rich/representations.py` remains an unsupported acceptance target.
After decorators, `Segment._split_cells` also needs cached class methods.
The `Color` class likewise needs its class decorator, cached methods, and
further special methods beyond the supported subset.
General runtime class namespaces remain unfinished.

The tuple type-value prerequisite for Rich's representation argument handling is
implemented, including constructor identity and dataclass tuple factories.
Runtime method installation and function metadata are the next class-decorator
prerequisites for the console import.
Package names and source fingerprints must not select substitute application
implementations in the compiler. Isolated representation-generator tests do
not establish that either complete Rich class or module imports.

The earlier first-class `str` failure is resolved for scalar type values.
Exception subclasses with members also remain
unsupported, including `attr.exceptions.FrozenError` from an optional dependency
reached by Rich's pretty-printer. No CPython execution fallback is used.

Further prerequisites include remaining dataclass and named-tuple layouts/APIs,
runtime typing constructs and the remaining built-in type objects, the remaining
default scopes, general descriptors, context
managers, runtime module and stream objects, locks and threading, dynamic
attribute access and introspection, and Rich's required standard-library and
dependency behavior. Rich's formatting, Unicode widths, control sequences,
live refresh, logging, tracebacks, Markdown, syntax highlighting, and exports
then need differential and upstream validation.

## Validation

Run from Linux/macOS, or from WSL on Windows:

```sh
cargo build --release
python3 -m unittest discover -s tests/native_packages -v
cargo test -- --test-threads=1
python3 tests/run_jit.py
python3 tests/bytecode_versions.py
```

The passing package and terminal regression harnesses are included in `make test`.
The tuple-repetition change passes its differential AOT/JIT probes with both
runtime linkages, optimization on/off, and GC stress. The native tuple lifecycle
harness also passes ASan/UBSan, including count bounds and storage reuse.
The complete installed Rich package remains an unfinished acceptance target.

With Rich installed in that build-time interpreter, run the separate acceptance
audit:

```sh
python3 tests/native_rich/audit.py
```

This exercises 23 public API examples against CPython in AOT and JIT modes. It
exits nonzero for any native failure or failed reference and writes full
diagnostics to `tests/.pyib_artifacts/rich_native/results.json`. It is an
unfinished-compatibility audit and is expected to fail today. It is not part of
the passing regression suite and does not replace Rich's upstream tests.

The refreshed Rich 13.7.1 audit passed all 23 CPython references in both the
system and isolated dependency environments, but passed **0 of 46 native checks**
in each. Both now stop at the explicit refusal of cached class-method descriptors
on `rich.segment.Segment._split_cells`. These reports use the current compiler,
without a package-specific decorator replacement. The system report is at the
path above; the isolated report is saved as
`tests/.pyib_artifacts/rich_native/results-core.json`. This extraction blocker
precedes execution of Rich's representation class decorator; passing the isolated
cursor-method probes does not establish that Rich's console or live renderer works.
Other blockers include the optional attrs dependency's
`attr._make._CacheHashWrapper` (`int` inheritance), generic inheritance in
`markdown_it.ruler.Rule`, members on `rich.prompt.InvalidResponse`, and the
missing native/source implementation of `logging`.
