# Complex: rows, and the one that is left

`complex` is a row in the runtime's table — `pyib_complex_res` / `pyib_complex_ims`,
one id in the payload — and every arithmetic step used to mint one. Codon's
`mandelbrot` benchmark is `z = z**2 + c` in a `while`, so that shape is the
whole measurement, and it is what the work below is about.

Measured on `tests/.codon/mandelbrot_adapted.py` (N=64, MAX=1000, ~4M inner
iterations), `hyperfine -N --warmup 3 --runs 15`, one machine, so read the
ratios and not the milliseconds:

| | time | rows per iteration |
|---|---|---|
| before | 41.9 ms | 5 |
| `**` in registers | 22.0 ms | 2 |
| unboxed temporaries | **15.9 ms** | 1 |
| the ceiling — parts all the way | 5.1 ms | 0 |
| Codon, same machine | 27.3 ms | |

The last row is not a guess: it is `mb_float.py`, the same program with `z`
written by hand as two `float`s, and the 15.9 ms row is `mb_one_row.py`, the
same program with exactly one `complex()` per iteration. Each stage below was
predicted by one of those before it was built, and hit it.

The stage after them — **two-slot globals**, which takes the last row out — was
measured on a second machine, so its numbers belong in their own table rather
than as a row in that one. Same program, `hyperfine -N --warmup 5 --runs 25`,
median of three such runs:

| | time | rows per iteration |
|---|---|---|
| unboxed temporaries (the row above) | 33.0 ms | 1 |
| two-slot globals | **17.4 ms** | **0** |
| hand-written floats, `zr*zr + zi*zi <= 4` | 11.3 ms | 0 |

**1.9x**, and the remaining gap to the last row is mostly `abs`: the hand-written
program compares squares where the benchmark calls `hypot` once an iteration.
Written with `hypot`'s own cost in it — `(zr*zr + zi*zi) ** 0.5`, which is what
this compiler has — the hand-written program is *32.2 ms*, slower than the
compiled complex one. There is no unclaimed win left in the arithmetic.

## What is done

**`pyib_complex_pow_int` runs in registers** (`runtime/containers.c`). It used
to mint four rows and three releases for a `z ** 2`: the `1+0j` seed, a copy of
the base, and a row per squaring step. It now carries four doubles through
`pow_parts` and mints one row, the result. Every multiply is
`pyib_complex_mul`'s own expression in its own operand order, and the opening
`1 * z` is kept — not a no-op when a part is infinite, and `c_powi` multiplies
by it too — so the answer is bit-identical to the row-per-step version.

**Complex temporaries never build a row** (`unboxed_complexes` in
`src/compiler/ir_codegen.rs`). A pre-scan in the same shape as
`enumerate_index_loops`: a complex whose producer is arithmetic the emitter can
do in registers (`+`, `-`, `*`, `**`, negation, a complex constant) and whose
readers *all* take the two parts — more of that arithmetic, `.real`, `.imag`,
`abs()` — is carried as two SSA doubles and never allocated. The emitter keeps
them in `complex_parts`, keyed by the producing value.

Three things that pass through the pre-scan's net on purpose:

* **division** stays boxed. Its Smith algorithm is a branch, not an expression,
  so `emit_complex_parts_binary` returns `None` for it and the pre-scan keeps
  the operands, and the result, in rows.
* **an unsettled operand** stays boxed. `as_complex_checked` emits a coercion
  *branch* for a tag the lattice never settled; the parts path only handles a
  tag it can turn into `(re, im)` with no branch — a complex reads its row, and
  a proved number is `(x, 0)`, which is the lift `coerce_complex` pays a row for.
* **a terminator use** disqualifies the value, and this is the load-bearing one.
  A complex that leaves through an edge is a block *parameter* on the other
  side, and a parameter has no parts. Because the only way out of a block is an
  edge, every surviving use is in the producer's own block, which is what makes
  the parts safe without a dominance analysis.

Two runtime doors were added for readers that used to need the row:
`pyib_complex_pow_parts` (the power, parts in and parts out, imaginary part
through an out-parameter the way `pyib_pow_value` reports its tag) and
`pyib_complex_abs_parts` (still `hypot`, which is what CPython's `_Py_c_abs`
calls — `sqrt(re*re + im*im)` is *not* the same function on extreme parts).

Four consumer sites take the parts path before they look anything up, because
an unboxed complex is two registers and has no entry in `values` to find:
`Bin`, `Un`, `GetAttr` (`.real`/`.imag`) and `CallBuiltin(Abs)`. That ordering
is the bug the first attempt had — the checks were inside the arms, after the
operand lookups, and every `abs()` failed with `%N is not defined in this
block`, which is `lookup`'s message and not LLVM's.

**A global the whole program only ever stores a complex into is two slots**
(`complex_parts_globals` in `src/compiler/ir_codegen.rs`, wired up in
`entry.rs`). This is the carrier, and it is what the last row was. A global is
one `double` holding the id (`@pyib_g___main___z`); such a name gets a second
one (`@pyib_g___main___z_im`), and then the value slot holds its **real part**
and the new slot its **imaginary part**. No id, so no row: `LoadGlobal` is two
`load double`s that hand the pre-scan its parts, `StoreGlobal` is two
`store double`s of parts the registers already have, and `z = z**2 + c` at
module level allocates nothing at all. `mandelbrot` emits **no call to
`pyib_complex_new`** anywhere now, inner loop or outer.

Four things this rests on:

* **The decision is the whole program's, not a unit's.** It changes what a slot
  *means*, so every load and store of the name — in the module body, in a
  function that declared it `global`, through an import alias — has to agree.
  The candidates come from `Program::global_tags()`, the interprocedural join
  over every store, which is the only place that fact lives; a name joined to
  anything else keeps the one-slot form.
* **Every load has to be one the parts path can answer**, and that is a second
  whole-program condition rather than a per-site choice. Two slots make a store
  free, but they would make a load that genuinely wants the row — `print(z)`,
  `xs.append(z)` — *mint* one where it used to read the id straight out of the
  slot. A `print` in a loop that starts allocating per iteration is a
  regression however much the arithmetic gained, so a name with even one such
  reader is left exactly as it was. The check is a fixpoint, because the two
  conditions refer to each other: a store into a two-slot global is itself a
  parts reader, so dropping one name can box a value in another name's loop.
* **The collector is not handed one of these.** `emit_gc_init` registers the
  module globals as roots and `mark_value` reads each as `(payload, tag)`; a
  payload that is a real part is not an id, and there is no row behind it to
  keep alive. They are filtered out of the root table rather than marked from.
* **The growth report agrees with the emitter.** `escape::analyse` reads the
  IR, where the row is still there to be named, so the "escapes the enclosing
  loop" notes claimed three allocations `mandelbrot` no longer makes. The
  report now asks `unboxed_complexes_in`, the same function the emitter asks.

One thing came out of watching what was left: **`Number` is a settled tag**.
`Int` joined with `Float` has no runtime tag of its own, so it used to be
refused by the parts path along with `Top` — but both arms carry the number
itself in the payload, and `(x, 0)` is the answer for either, which is exactly
what `coerce_complex`'s branch computes. Without it,
`c = complex(scale(j, ...), scale(i, ...))` kept a row per *pixel*, because
`scale` returns an `int` on one path and a `float` on another.

## What is left: a parameter has no parts

The second half of the carrier, and now the only half:

**Block parameters and edge arguments carry a second payload.** Params are
emitted as two phis today, `ir_p{n}_value` and `ir_p{n}_tag` (search
`build_phi` in `emit_func_from_ir`); a complex param needs a third. The
constraint is that a param may only be unboxed when *every* incoming edge
supplies parts, so this needs a fixpoint over the CFG rather than the local
check `unboxed_complexes` does — mixed predecessors must all materialise.

This is what a function-scoped `while z...` needs, and it is what
`tests/complex_numbers.py`'s `orbit` still pays: it is the one growth note that
program prints. A module-level carrier is a global and is done; a carrier
inside a function is a block parameter and is not.

Two smaller ones, both visible from the stage above:

* **A boxed load of a two-slot global.** The qualifying rule refuses the whole
  name rather than paying for one reader, so `z` in a hot loop plus one
  `print(z)` at the end gets nothing. Materialising per *site* — parts in the
  loop, a row at the `print` — is the better answer and needs somewhere for that
  row to be freed: the region does not track it, since a global load is not an
  allocation the escape analysis names.
* **A complex global read through a module attribute.** `carrier.zz` lowers to a
  `LoadGlobal` of the qualified name, which the lattice keys by the *importing*
  module and so reads as `Top`; the load cannot be answered with parts, and the
  fixpoint drops the name. (`Top` there costs more than this: `abs(carrier.zz)`
  is wrong on an unmodified compiler too, printing the complex rather than its
  magnitude. That is a separate bug and not this one.)

`abs(z)` is worth ~2.6 ms of the 15.9 that stage cost and is **not** part of
this. It is `hypot`, and `hypot` is what CPython calls; trading it for
`sqrt(re*re+im*im)` would change the answer on parts near the float range's
ends. Leave it.

## Working on this

**Build with `RUSTFLAGS=--diagnostic-width=120`, always.** `.cargo/config.toml`
pins `[term] width = 120` to dodge a rustc 1.95 renderer ICE, but this cargo
rejects that key — every build prints `warning: unused config key term.width` —
so the mitigation is inert, and cargo only supplies a width of its own when
stderr is a terminal. A build through a pipe, which is every build an agent
runs, ICEs five times with `slice index starts at N but ends at M` in
`check_liveness`, names functions that have nothing to do with the edit, and
leaves `target/release/pyib` **stale**. It then gets timed as if it were the new
compiler. (The ICE did not reproduce on rustc 1.98, where the two-slot work was
done — the flag is still the cheapest possible insurance, and the check below
is the one that actually tells you.) Check the binary, not the build log:

```bash
strings target/release/pyib | grep -c pyib_complex_abs_parts
```

Verify, in this order:

```bash
RUSTFLAGS=--diagnostic-width=120 cargo build --release
./target/release/pyib tests/complex_numbers.py /tmp/cx && diff <(/tmp/cx) <(python3 tests/complex_numbers.py)
./target/release/pyib tests/complex_globals.py /tmp/cg && diff <(/tmp/cg) <(python3 tests/complex_globals.py)
RUSTFLAGS=--diagnostic-width=120 python3 tests/run_compare.py
```

`tests/complex_globals.py` is the two-slot half: every name in its first part is
read only through its parts, every name in its second part has a reader that
wants the row, and the file is only worth anything if both halves are there. Its
numbers are whole on purpose — a complex orbit is chaotic, so a test that
iterates one is a test of rounding rather than of arithmetic.

`run_compare.py` should report 151 of 153 (150 of 152 before
`tests/complex_globals.py` was added). The two failures are environmental
and reproduce on an unmodified compiler; *which* two depends on the machine —
`tk_widgets.py` without Tcl/Tk headers, `stdlib_readline.py` without readline
headers, `numpy_arrays.py` where CPython has no `numpy` to compare against.
Anything else is a regression.

For the number, compile `tests/.codon/mandelbrot_adapted.py` and time it beside
`tests/.codon/mandelbrot_codon` with `hyperfine -N`. Do not read the timing
column of `tests/codon_compare.py` without checking the binary first — it takes
`target/release/pyib` as given and never builds it, so a failed build shows up
as an unchanged benchmark rather than as an error. Codon's own column is noisy
in the other direction: it burns ~200 ms of CPU across every core for ~28 ms of
wall, so a busy machine can double it, and a median of three does not protect
against that.

The whole corpus should stay byte-identical, and there is a stronger check than
diffing its output: build the old compiler into its own target directory
(`CARGO_TARGET_DIR=/tmp/oldtarget cargo build --release` on a stashed tree) and
diff the *generated `.ll`* for a program with no complex in it. All twelve
`tests/.codon/*_adapted.py` that compile matched output across the two-slot
change, and `nbody`, `spectral_norm`, `binary_trees`, `sum` and `primes` matched
LLVM IR byte for byte — which is what says the few percent those benchmarks
wander between runs is the machine and not the change.
