# Remaining work

Keep this list limited to open work. Prioritize wrong answers and lifetime bugs,
then unsupported ordinary Python, then library breadth. Follow
[STDLIB.md](STDLIB.md): never fabricate a value; refuse unsupported behavior by name.

## Correctness and lifetime

- Register roots for readline completer, startup and pre-input callback values.
  Test replacement and unregistration, including captured closures.
- Retain Tcl callback environments explicitly instead of reducing closures to a
  function index. Cover registration, replacement, cancellation and destruction.
  Details are in [TKINTER_TODO.md](TKINTER_TODO.md).
- Investigate real-display Tk memory growth against matching CPython and Tcl/Tk
  versions. The WSLg measurement was 75.6 B/widget; the passing headless ratchet
  clears `DISPLAY` and cannot establish real-window behavior.
- Resolve builtin/class method-name collisions when attribute types disagree
  across classes. `AttrTags` joins these to `Top`, so calls such as
  `self.items.update(xs)` need receiver-tag dispatch. See
  `tests/attribute_types.py` for the remaining coverage limitation.

## Language and string support

- Resume guarded generators with an exception in flight for `throw()` and
  `close()`, including handlers and `finally`. These calls currently refuse
  guarded-yield bodies program-wide because receivers are runtime generator ids.
- Preserve a generator result tag through instance `__call__` dispatch so
  `list(Counting()(4))` can drive a generator returned by a callable instance.
- Add `str.translate` and `str.maketrans`.
- Accept objects implementing `__index__` for string/list search bounds,
  split/replacement limits and tab sizes.

## Library work

- [TKINTER_TODO.md](TKINTER_TODO.md): remaining Tk API and lifecycle gaps.
- [NUMPY.md](NUMPY.md): indexing, reductions, dtypes, dimensions and fusion.
- [ENUM.md](ENUM.md): remaining dynamic enum features and constraints.
- CSV blockers are listed at the top of `src/compiler/csv_builtins.rs`.
- Performance candidates and measurements are in [PERF.md](PERF.md) and
  [PERFORMANCE_REVIEW.md](PERFORMANCE_REVIEW.md). Extend optimizations only
  when measurements and conservative proofs support them.

## Verification

```bash
cargo build --release
cargo test -- --test-threads=1
python3.12 tests/run_compare.py
python3.12 tests/memory_growth.py
python3.12 tests/architecture_checks.py
python3.12 tests/fuzz_programs.py
python3.12 tests/codon_compare.py
```

Use WSL on Windows as described in [README.md](README.md). NumPy must be
importable by the harness's Python 3.12 interpreter; its fuzz harnesses otherwise
skip coverage. Runtime unit tests share tables and must run single-threaded.
Codon comparison reports unsupported programs separately; inspect its results
instead of relying on historical pass counts.

Design and completed implementation records live in [DESIGN.md](DESIGN.md),
[MEMORY.md](MEMORY.md), [ARCHITECTURE_REVIEW.md](ARCHITECTURE_REVIEW.md) and Git history.
