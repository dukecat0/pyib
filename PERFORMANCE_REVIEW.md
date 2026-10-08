# Performance review of source comments

Reviewed 2026-10-08, at commit `bab8bffed6bd52cd789ba7f41bc9ac86235f661c`.

The best first changes are bulk list copying, removing unused square accumulation
from means, and reusing compiled regex patterns. Unicode slicing and mode have
larger scaling problems when their inputs grow. The original review did not edit
production code. Bulk list copying, extension and concatenation have since been
implemented; final measurements and validation are recorded in
[PERF.md, finding 30](PERF.md#finding-30--known-length-list-operations-grew-and-checked-per-element).

## Coverage and evidence

The inventory scanned all 317 Git-tracked `.rs`, `.c`, `.h`, and `.py` files,
including compiler, frontend, runtime, generated tables, tests, examples, and build
scripts. It extracted 19,620 comment/docstring records from 280 files; consecutive
Rust line comments are separate records. There were 866 records matching
performance terms. These were screened by area, and promising paths were traced
against current code using CodeGraph and targeted source reads. This is a comment
survey with focused code review, not a profile of every function. Strings that
contain code, untracked files, and dependencies are outside the inventory.

`PERF.md`, `TODO.md`, `MEMORY.md`, `NUMPY.md`, and the build documentation supplied
context. Many comments describe fixes already implemented, rather than new work.

Measurements below use the current C runtime directly on WSL x86-64 with Clang
21, `-O2 -flto -fuse-ld=lld`. Each case had one warmup and five measured fresh
processes; case order was shuffled within each repetition. Values are medians per
operation, excluding setup, compilation, and process startup. Temporary results
were released in the copy/slice workloads. These are operation measurements,
not whole-program speedups or measurements of the default archive JIT.

The harness, isolated prototypes, source hashes, raw samples, and comment
inventory are under `target/perf-review/`, which is ignored by Git:

```bash
python3 target/perf-review/scan_comments.py
python3 target/perf-review/run_bench.py
python3 target/perf-review/validate_prototypes.py
```

## Recommended first changes

| Order | Current path | Evidence | Proposed change |
| --- | --- | --- | --- |
| 1 | List copying, extension, concatenation | 100k-element shallow copy: 285.83 us; reserved bulk-copy prototype: 18.78 us, **15.2x** | Reserve once, copy value/tag columns in bulk, publish length last |
| 2 | `statistics.mean` / `fmean` | Mean over 20k floats: 1832.80 us; sum-only scanner prototype: 618.06 us, **2.97x** | Skip exact square accumulation for operations that only consume the total |
| 3 | String-pattern regex calls | Compile + no-match search: 0.364 us; reuse compiled pattern + same search: 0.104 us, **3.5x** | Cache literal patterns lazily by pattern and flags; investigate bounded reuse for dynamic patterns |
| 4 | Unicode slicing and sequential character access | Full Unicode slice: 4.53 / 18.10 / 72.50 ms at 4096 / 8192 / 16384 characters | Walk UTF-8 once; use contiguous copying for step 1, a cursor for stepped traversal |
| 5 | `statistics.mode` | 1.09 / 4.32 / 17.54 ms at 1000 / 2000 / 4000 unique integers | Count with hashing instead of all-pairs equality |
| 6 | Collector after a historical allocation peak | One live empty list: 0.011 us; after releasing 10k / 100k other lists: 1.97 / 19.60 us | Skip free rows with occupancy metadata; compare update overhead with sweep savings |
| 7 | Compiler alias construction | Source contains a store-by-load Cartesian product per local; no compiler timing collected | Use a star of unions to form the same equivalence class |

### 1. Bulk list operations

Locations: `runtime/containers.c:1145` (`pyib_list_copy`), `:1164`
(`pyib_list_extend`), `:1179` (`pyib_list_concat`).

Copying currently creates an initially small list and calls `pyib_list_append`
per element. Every append validates the handle, checks capacity, and publishes
length. Growing the buffers also moves earlier elements. Concatenation repeats
this through two extensions. The final length is known for all three operations.

The runtime already has `pyib_list_new_reserved` at line 171 and
`pyib_list_reserve` at line 196. A prototype using the existing reservation API
and two `memcpy` calls produced the measured 15.2x improvement for forward copy.
Extension and concatenation have not been separately prototyped or measured.

Keep copies shallow, preserve tags, check length overflow, and re-read table
pointers after allocation or reservation. Self-extension must copy the original
contents once, even if reservation moves the buffers. Reverse copies still need
an element-order loop. Validate row reuse and GC stress as well as ordinary
numeric copies. This also improves the copy stage of `sorted(xs)`.

### 2. Means calculate squares they never use

Locations: `runtime/stats.c:301` (`stats_scan`), `:348` (square work),
`:476` (`pyib_stats_mean`), `:484` (`pyib_stats_fmean`).

The scanner always accumulates exact `total` and `squares`. Mean and fmean only
read `total`; variance and standard deviation need the squares. The comment at
line 329 describes both computations as shared work, but the square work is
unnecessary for two callers.

The isolated prototype adds a constant `need_squares` argument, false for mean
and fmean and true for variance. It retains validation, exponent alignment,
exact summation, result tags, and the distinct rounding rules for mean and fmean.
It gave bitwise-identical mean/fmean results and matching mean tags across the
51 datasets from `tests/fuzz_statistics.py`. A naive floating-point sum would
change behavior and is not the proposed optimization.

### 3. Regex comments promise reuse that is absent

Locations: `src/compiler/re_builtins.rs:8` (comment), `:80` (`pattern_of`),
`:158` (`emit_re_find`), `runtime/regex.c:1075` (`pyib_re_compile`).

The comment claims literal patterns are compiled at module entry and refers to
`pattern_row`. That helper is absent. `pattern_of` emits `pyib_re_compile` for
string operands, including literal strings, before the search/match call.
The runtime parses, compiles, and appends a new program row each time. There is
no runtime cache lookup. Already-compiled pattern operands do pass through.

The measurement uses `[a-z]+[0-9]+` against `zzz`, with 20k calls per process.
No successful match rows are created, so it isolates compilation reuse from
match-result retention. Long subjects may spend most of their time matching
and see a smaller relative benefit.

Start with a lazy per-call-site cache for a literal pattern and constant flags.
First-use compilation preserves the timing of errors: an invalid pattern in a
branch that never runs must not fail merely because it was hoisted to startup.
Dynamic caching must key by content and flags, retain source strings correctly,
and preserve the lifetime of compiled patterns still visible to user code.
The private program/match tables currently also lack reclamation; that is a
separate ownership issue a bounded lookup cache alone will not solve.

### 4. Unicode slicing repeatedly starts from byte zero

Locations: `runtime/strings.c:430` (character-access comment), `:439`
(`pyib_str_char_at`), `:463` (slice comment), `:476` (`pyib_str_slice`),
`:567` (per-character restart), `runtime/builtins.c:311` (string materialization).

The slice loop finds each selected character by walking from the beginning
again. The input-size experiment uses repeated two-byte `é` characters and a
full step-1 slice. Doubling the character count approximately quadruples time,
confirming quadratic behavior. Character indexing and string-to-list
materialization have the same repeated-prefix problem.

A full-slice copy prototype took 0.292 us at 16384 characters versus 72.50 ms
for the current slice. This is a deliberately narrow fast-path demonstration,
not a general stepped-slice implementation or a universal speedup estimate.
Both results were fresh strings with the same bytes.

For step 1, locate the two endpoints once and copy the byte interval. For
positive steps, retain a forward byte cursor. For reverse steps, find a starting
boundary and walk backwards over complete code points. An iterator-local cursor
also avoids rescanning during sequential access without imposing a large offset
table on every string. Preserve omitted-bound semantics, embedded NULs,
multibyte characters, negative steps, and generation checks.

### 5. Mode does n squared equality calls

Locations: `runtime/stats.c:612` (explicit quadratic comment), `:619`
(`pyib_stats_mode`), `:642` (nested counting loops).

The comment assumes callers pass short data. The implementation compares every
candidate with every element, even candidates equal to one already counted.
The scaling measurements confirm the cost on unique integers.

An insertion-ordered frequency table can reduce ordinary workloads to expected
linear time. Reuse the runtime's consistent hashing/equality rules and preserve
the earliest input representative when final counts tie. Choosing the winner
only when an increment first exceeds the current maximum can give the wrong
tie result; select among final counts in input order. Test equal bool/int/float
keys, equal strings in distinct rows, signed zero, NaNs, unhashable inputs,
empty input, and ties. Retaining the small scan below a measured cutoff may
avoid paying table allocation for tiny data. No replacement was timed here.

### 6. GC sweep cost follows historical rows

Locations: `runtime/collect.c:722` (`sweep`), `:724` (list pass),
`:832` (scratch-storage comment), `:873` (bitmap clearing).

The recent numeric mark-filter and scratch-buffer improvements are already
present. Sweeping still tests every row below each table's high-water ID,
including rows released long before the current collection. Mark bitmaps also
cover and clear that historical extent. The benchmark holds the same one live
empty list after different allocation peaks; collections remain proportional
to the peak rather than to the current number of live rows.

Consider an active-row list or an occupancy bitmap that skips empty chunks.
A bitmap still costs a scan of its words; it does not make the whole collector
strictly proportional to live rows. Measure the added allocation/release work
before changing all eleven tables. Preserve generation history and stable
handles. Simply renumbering or forgetting generations when trimming tables can
make a stale handle valid again.

### 7. Alias construction can use fewer unions

Location: `src/ir/escape.rs:876`, in `Aliases::of`.

For each local, the current implementation unions every stored value with every
loaded value: S times L unions. If both sets are nonempty, they all end up in
one equivalence class. Unioning one stored anchor with every other stored value
and every load yields the same connectivity in S plus L work. If either set is
empty, preserve the current behavior and do no such unions.

This is a promising compile-time change for large generated functions with
heavily reused locals. It does not accelerate the generated program itself.
No compilation-speed claim is established by this review.

## Further candidates that need workload evidence

- `runtime/strings.c:622`: forward search still has O(n*m) worst-case behavior
  for repetitive subjects and needles. Keep the efficient short-needle path;
  investigate a two-way search above a measured threshold. Existing comments
  explicitly acknowledge this tradeoff. No new search timing was collected.
- `runtime/sets.c:437`: iteration materializes members into a list before the
  compiler walks them. A slot cursor could eliminate the temporary, provided
  iteration order, source lifetime, mutation handling, and generator state are
  preserved. Membership probes are already optimized.
- `src/ir/program.rs:416`, `:520`: interprocedural inference recomputes whole
  program analyses over several rounds, then computes final per-unit tags
  again. Dependency-driven invalidation or safe result reuse could reduce JIT
  startup. The comments explain why fresh seeds and recomputation are required;
  replacing that with an unconditional join would freeze incorrect `Top` facts.
  Profile before attempting this more invasive change.
- `NUMPY.md`, Stage 8: array-expression fusion remains a larger opportunity.
  It needs dtype/broadcast checks, alias and escape proofs, and preservation of
  intermediate rounding and integer wrapping. Do not introduce FMA or fast-math
  behavior accidentally. This is broader than the first three changes.

## Comments to correct

- `src/compiler/re_builtins.rs:8`: literal-pattern reuse and `pattern_row` are
  described but absent in the current emitter.
- `runtime/collect.c:255`: says mark bitmaps are allocated/freed per collection;
  they now use the persistent scratch buffer at line 832.
- `runtime/strings.c:323`: suggests cached character counts make string iteration
  linear; count caching does not eliminate the prefix walks in character access.
- `runtime/pool.h:58`: says generated programs never free allocations; regions,
  row reuse, and collection now release them.
- `tests/benchmark_gc_scan.py:1`: says its loop is at module level, but the loop
  is inside `main()`, where collection safepoints are not emitted. Use the direct
  `tests/gc/bench.py` harness to measure collector work.
- `tests/benchmark_alloc.py:5`: the allocate-and-keep description predates the
  current region and collector implementation.

## Validation limits and a correctness finding

The copy prototype matched both columns and lengths for six sizes, including
empty input and 100k elements. The full-slice prototype matched every output byte
for six ASCII/Unicode/embedded-NUL cases. The sum-only prototype matched the
unmodified runtime bit-for-bit across 102 mean/fmean results, including output
tags for means. These checks are exploratory validation, not the full production
regression suite.

The CPython comparison also exposed an existing one-ULP discrepancy in the
standalone unmodified runtime, reproduced unchanged by the sum-only prototype:

```python
xs = [5.212969493731562e-308, 5.712788207809987e-309, 5.19722887e-315]
# statistics.mean(xs)
# CPython:     1.9280829447451493e-308
# C runtime:   1.928082944745149e-308
```

This is `gen_tiny_3_16` in the existing statistics corpus. Investigate it before
shipping statistics changes, following TODO.md's correctness-first ordering.
Results are recorded in `target/perf-review/validation.json`.

The current Cargo configuration requires LLVM 22; this WSL installation exposes
LLVM 18 via `llvm-config`. The full compiler was not rebuilt or timed, and the
existing release binary was not used as evidence for current generated code.
No claimed compiler or application-wide speedup depends on that binary.
