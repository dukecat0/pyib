# Supporting numpy in pyib

`numpy` is not linked. It is **rebuilt** — `runtime/arrays.c` is numpy's array
implemented again on pyib's own table, the way `runtime/sets.c` is CPython's
`setobject.c` implemented again. DESIGN.md's *Arrays* section has the argument
for that; this file is the road from where it is to full support, and how to
know each step worked.

Read [`STDLIB.md`](STDLIB.md) first. Its rule governs everything here:

> **Never fabricate a value.** If you cannot match numpy, leave it out. An error
> naming the member is a better outcome than a subtly different one.

That rule is why the stages below are ordered the way they are. A wrong refusal
costs a user a workaround; a wrong *answer* costs them a day, and they may never
find out. So defects come before features, always.

---

## Where it is now

Measured by compiling each line and diffing against numpy 2.5.2, not read off
the source. **Working, end to end:**

| | |
|---|---|
| construction | `array`, `zeros`, `ones`, `arange`, `linspace` |
| dtypes | `float64`, `int64`, `bool` — inferred from static argument tags |
| printing | notation, precision, column width, wrapping, 2-D layout, `...` summarisation past 1,000 |
| arithmetic | `+ - * / // **`, unary `-`, scalar broadcast |
| comparison | `== != < <= > >=`, giving a bool *array* |
| ufuncs | `sqrt`, `exp`, `abs` |
| reductions | `.sum()`, `.mean()`, `.min()`, `.max()`, `.any()`, `.all()` |
| attributes | `.shape`, `.ndim`, `.size`, `.dtype`, `.T` |
| indexing | `a[i]`, `a[i] = v`, `a[start:stop]`, `a[start:stop:step]` with a positive step |
| views | slices, rows, `reshape`, `.T` — all aliasing, with the collector marking base-through-view |
| truthiness | `if a == b:` raises numpy's `ValueError`, word for word |

Three harnesses guard it. `tests/numpy_arrays.py` goes through the compiler and
is diffed against CPython by `run_compare.py`; `tests/fuzz_numpy_arrays.py`
drives the array table directly over generated programs; `tests/fuzz_numpy_repr.py`
drives the formatter over a corpus including random bit patterns.

---

## Stage 1 — the two defects

**Do these before anything else.** Both were found by probing, not by a failing
test, which is the shape every P0 this project has had. See TODO.md.

### 1a. `for v in a` yields nothing and exits 0

```python
for v in np.array([1.0, 2.0]):
    print(v)
```

CPython prints `1.0` and `2.0`. pyib prints **nothing** and exits 0. This is the
worst class of bug this repo recognises: a silent wrong answer that no test
covers because no test iterated an array.

Iteration dispatches on the tag at runtime (`iteration.rs`), and `TAG_ARRAY` is
not a case, so the loop runs zero times instead of refusing. Two acceptable
fixes, in order of preference:

1. Implement it: yield each element as a pyib number, which is what
   `pyib_array_get` already returns.
2. Refuse it by name, if 1 cannot be done in the same change. **A refusal is
   acceptable; silence is not.**

Whichever is chosen, add the `TAG_ARRAY` arm so no future tag can fall through
the same hole — a `_ =>` that silently yields nothing is the bug, not the
missing case.

### 1b. `(2, 3) + (3,)` is refused, and numpy allows it

```python
g = np.arange(6.0).reshape(2, 3)
print(g + np.array([1.0, 2.0, 3.0]))     # numpy: [[1. 3. 5.] [4. 6. 8.]]
```

pyib exits 1 with *operands could not be broadcast together with shapes (2, 3)
(3,)* — numpy's exact wording, for a case numpy broadcasts happily.
`broadcast_shape` in `arrays.c` only admits equal shapes and size-1 operands.

The general rule is small and worth transcribing rather than approximating:
align shapes from the trailing axis, and each pair of extents must be equal or
one of them 1. Implement that, and the size-1 special case falls out of it.

**Verify (both):**
```bash
cargo build --release
python3.12 tests/run_compare.py                # numpy_arrays.py is in the corpus
python3.12 tests/fuzz_numpy_arrays.py          # add broadcasting pairs to the generator
```
Add the iteration case and the mixed-rank broadcast to `tests/numpy_arrays.py`.
For 1b, extend `random_programs` in `tests/fuzz_numpy_arrays.py` to pair a 2-D
operand with a 1-D one — the generator currently skips unequal shapes, and that
skip is why the gap survived.

---

## Stage 2 — the rest of indexing

Everything here is refused loudly today, so none of it is urgent by the rule
above. It is next because indexing is what array code is *made of*.

| what | today |
|---|---|
| `a[a > 1.5]` (boolean mask) | `a boolean mask or an array index is not supported` |
| `a[[0, 2]]` (fancy index) | same |
| `a[::-1]` (negative step) | `array: a negative slice step is not supported` |
| `g[1, 2]` (2-D scalar index) | `fancy indexing is not supported` |
| `g[:, 1]` (column) | `a slice that is not consumed by the subscript after it` |

`g[1]` — a whole row of a 2-D array — already works and returns a view, so the
row path is the one to generalise: a tuple subscript is a row index followed by
a second index, and a column is a slice per axis over the same machinery.

A mask and a fancy index both **copy** — the result is not a view — which is
numpy's rule and simplifies the collector's job: no `base` link to mark. Say so
in the code, because the reflex from the slice path is to make everything a view.

A negative step *is* a view, with a negative stride and an offset at the far
end. `array_element_offset` already multiplies by a stride, so this is a
constructor change rather than an access-path change.

**Verify:**
```bash
python3.12 tests/run_compare.py
CFLAGS="-fsanitize=address,undefined" python3.12 tests/fuzz_numpy_arrays.py
```
The sanitized run matters for the negative step specifically: an offset computed
at the wrong end reads one element off the front of the buffer, which returns a
plausible number and corrupts nothing a differential test would notice.

---

## Stage 3 — `axis=` on the reductions

```python
g.sum(axis=0)     # 'sum' is a builtin method with keywords
```

The refusal is not in the array code at all — it is the general rule that
builtin methods take no keywords. So this stage is **two changes**: let the
method dispatcher carry declared keywords (which `csv.reader`, `csv.writer` and
`Path.open` already do for functions), then add `axis` to the five reductions.

`axis=None` is the whole-array reduction that already works; `axis=0` and
`axis=1` on a 2-D array produce a 1-D array. `keepdims=` is a separate argument
and can wait.

**Verify:**
```bash
cargo test -- --test-threads=1     # the registry's keyword invariants
python3.12 tests/run_compare.py
```
Print the reduced arrays rather than comparing them — an axis reduction returns
an array, so the formatter is the check and the scalar-printing rule does not
apply.

---

## Stage 4 — the dtypes past three

Today: `float64`, `int64`, `bool`. numpy has fourteen. The ones that matter, in
the order real code asks for them: `float32`, `int32`, `int8`/`uint8`, then the
rest.

Three things gate this, and the third is the one that bites:

1. **`dtype=` as an argument.** `np.zeros(3, dtype=np.float32)` — needs Stage 3's
   keyword work, and needs `np.float32` to *be* something. A dtype is a value in
   numpy, so this is a new tag or a string.
2. **`.astype(t)`**, which is a copy with a conversion.
3. **The promotion table stops being three lines.** `promote` in `arrays.c`
   currently encodes "bool loses to int64 loses to float64". Real numpy
   promotion has value-based rules, unsigned/signed interaction, and a
   `float32 + int64 -> float64` case that surprises people. **Transcribe
   `np.result_type`; do not derive it.** This is the single most likely place in
   the whole plan to produce a quietly wrong answer.

Item 3 also means every arithmetic loop gains a dtype dimension. The loops are
already written per dtype; adding six more dtypes multiplies that table. Consider
generating it rather than writing it.

**Verify:**
```bash
python3.12 tests/fuzz_numpy_arrays.py
```
Extend the generator to pick dtypes at random and assert `.dtype` after every
operation, not just the values. A promotion bug shows up as the *right numbers
with the wrong dtype*, which prints differently and is exactly what the fuzz
corpus is for. Add a direct check of the promotion table against
`np.result_type` over every dtype pair — that is 196 comparisons and it is cheap.

---

## Stage 5 — more than two dimensions

`PYIB_ARRAY_MAX_NDIM` is 2, and shape and stride are inline pairs on the row.
Going past two means they become pointers, which is the change — the constant is
not.

Everything downstream that assumes two: `array_element_offset`, the reshape
contiguity walk, the transpose, `pyib_array_shape_text`, and the 2-D branch of
`emit_cells` in `array_format.c`. Printing an N-d array is a recursive nesting of
the 2-D layout, and numpy inserts a blank line between the sub-blocks of a 3-D
array — a detail no reasoning produces and only a diff finds.

**Verify:**
```bash
python3.12 tests/fuzz_numpy_repr.py
python3.12 tests/run_compare.py
```
`tests/numpy_support/repr_model.py` is the readable copy of the format rules;
extend the model *first*, check it against numpy, and only then write the C. That
ordering is what made the 1-D formatter come out right in one pass, and it is
recorded in DESIGN.md as the reason.

---

## Stage 6 — the function surface

A registry row and an emitter each, per `STDLIB.md`. In rough order of how often
real code reaches for them:

`where`, `concatenate`, `stack`/`vstack`/`hstack`, `dot`, `matmul` (and the `@`
operator, which is *not lowered at all* today — `binary operator '@' is not
lowered yet`), `sort`, `argsort`, `argmin`/`argmax`, `cumsum`, `prod`, `clip`,
`round`, `floor`, `ceil`, `maximum`/`minimum`, `sin`/`cos`/`tan`/`log`, `full`,
`empty`, `eye`, `identity`, `repeat`, `tile`, `unique`, `diff`, `isnan`/`isinf`,
`allclose`.

This is the longest stage and the least interesting: each item is bounded, and
none of them changes any decision. It is also the one to **stop partway through
on purpose** — pick what the target programs actually import rather than working
the list to the end.

**Verify (per item, not per stage):**
```bash
python3.12 tests/run_compare.py
```
One line in `tests/numpy_arrays.py` per function. A function with no test is a
function nobody has compared to numpy.

---

## Stage 7 — the submodules

`np.linalg`, `np.random`, `np.fft`. Each is a different kind of problem:

- **`linalg`** is real numerical code — `solve`, `inv`, `det`, `eig`. Matching
  numpy bit for bit means matching LAPACK, which is not something to reimplement.
  Either link a BLAS/LAPACK (which reintroduces a dependency the whole design
  avoids) or accept and **document** that results differ in the last bits. Decide
  before writing, and write the decision down.
- **`random`** cannot be approximated at all: reproducing a seeded sequence means
  reproducing the Mersenne Twister and PCG64 exactly. That is mechanical and
  entirely doable, and it is the only honest option — a differential test with a
  seed is worthless otherwise.
- **`fft`** is the same shape as `linalg`, one layer harder.

**Verify:** a seeded sequence, element for element, against numpy. For `random`
that is the whole test. For `linalg` it is `allclose` with a stated tolerance,
and the tolerance is part of the deliverable.

---

## Stage 8 — the payoff

Only after correctness. This is the argument for having done any of it:

```python
a * b + c
```

numpy allocates two arrays — one for `a * b`, one for the sum. An AOT compiler
sees the whole expression and can fuse it into **one loop with no temporaries**.
The subset can be *faster than the library it imitates*, which is something a
wrapper around numpy could never be.

The IR is where this happens: a chain of `pyib_array_binop` calls whose
intermediates are used once and never escape is a fusion candidate, and
`escape.rs` already computes the "used once, does not escape" property for other
reasons.

The first implemented rewrite is `(array * python_float) + array`:
`src/ir/numpy_fusion.rs` proves single use within a block and excludes calls,
mutations and externally observed intermediates. Float64 contiguous arrays and
one-dimensional views use one output allocation and one loop, retaining separate
multiply/add rounding. Other dtypes and layouts keep the eager kernels.
General array DAG fusion, array-array products and fused reductions remain
extensions of this proof rather than current capabilities. See NUMPY_API.md.

**Verify:**
```bash
make compare-mem       # the temporaries are visible as peak RSS, not just time
make bench
```
Both numbers matter, and the memory one is the honest headline: fusion removes
allocations, and a timing that improved for another reason will not also drop
RSS.

---

## What "fully" cannot mean

Worth stating so the goal stays honest.

- **`dtype=object` is out of reach.** It holds arbitrary Python objects, which
  means the CPython object model — the thing pyib does not have and the reason
  numpy is rebuilt rather than linked.
- **Anything that hands out a real `numpy.ndarray`** is out of reach for the same
  reason. `scipy`, `pandas` and every other C extension that consumes an array
  through the buffer protocol will not work against this, because what pyib has
  is a look-alike, not the type.
- **`np.float64` scalars are their own type in numpy 2**, with `repr` showing
  `np.float64(1.0)`. pyib extracts a plain number. A scalar printed *inside a
  container* therefore differs, which is why `tests/numpy_arrays.py` compares
  scalars and never prints them.
- **Elements past 2^53** do not survive extraction into a pyib number. The buffer
  holds true int64s and arithmetic inside the array is exact; the limit is the
  boundary, and it is the same 2^53 edge the tag lattice already enforces.

So the target is not "numpy" but "a numpy subset that is exact wherever it
exists". That is a smaller promise and a much more useful one.

---

## The verification that applies to every stage

```bash
cargo build --release
cargo test -- --test-threads=1                 # single-threaded: shared runtime tables
python3.12 tests/run_compare.py                # the differential suite
python3.12 tests/fuzz_numpy_arrays.py          # the array table vs numpy
python3.12 tests/fuzz_numpy_repr.py            # the formatter vs numpy
CFLAGS="-fsanitize=address,undefined" python3.12 tests/fuzz_numpy_arrays.py
```

The suite needs numpy importable by its CPython 3.12. **The two fuzz harnesses
skip with a note when it is missing**, so a machine without numpy stays green and
silently checks nothing — check the output says a count, not "skipped".

The sanitized run is not optional for anything touching views. A base freed under
a live view returns whatever the allocator left behind, which is usually still
the right number: ASan reports it and a green differential suite does not.

And the rule that decides ties, again, because every stage above has a place
where it applies: **an error naming the member beats a subtly different answer.**
