# Complex: rows, and the two that are left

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

## What is left: the carrier

One row per iteration remains, and it is the *carrier* — the name the loop
assigns. In `mandelbrot` that is `z`, and because the benchmark is module-level
code, `z` is a **global**: it holds a row id between iterations, so
`z = z**2 + c` must mint a row to store.

That is two mechanisms, and **neither alone moves the benchmark**:

1. **Complex-tagged globals get two slots.** A global is one `double` holding
   the id (`@pyib_g___main___z`). A global the whole-program tag says is always
   `Complex` wants a second slot for the imaginary part, so a store writes two
   doubles and a load produces parts directly. This is the half `mandelbrot`
   needs, because its carrier is a global.

2. **Block parameters and edge arguments carry a second payload.** Params are
   emitted as two phis today, `ir_p{n}_value` and `ir_p{n}_tag` (search
   `build_phi` in `emit_func_from_ir`); a complex param needs a third. The
   constraint is that a param may only be unboxed when *every* incoming edge
   supplies parts, so this needs a fixpoint over the CFG rather than the local
   check `unboxed_complexes` does — mixed predecessors must all materialise.
   This is the half a function-scoped `while z...` needs.

Do 1 first if the goal is the benchmark; do 2 first if the goal is the general
case. Both are wanted eventually: `nbody` and any numeric code holding a
`complex` in a loop pays the same row.

`abs(z)` is worth ~2.6 ms of the current 15.9 and is **not** part of this. It is
`hypot`, and `hypot` is what CPython calls; trading it for `sqrt(re*re+im*im)`
would change the answer on parts near the float range's ends. Leave it.

## Working on this

**Build with `RUSTFLAGS=--diagnostic-width=120`, always.** `.cargo/config.toml`
pins `[term] width = 120` to dodge a rustc 1.95 renderer ICE, but this cargo
rejects that key — every build prints `warning: unused config key term.width` —
so the mitigation is inert, and cargo only supplies a width of its own when
stderr is a terminal. A build through a pipe, which is every build an agent
runs, ICEs five times with `slice index starts at N but ends at M` in
`check_liveness`, names functions that have nothing to do with the edit, and
leaves `target/release/pyib` **stale**. It then gets timed as if it were the new
compiler. Check the binary, not the build log:

```bash
strings target/release/pyib | grep -c pyib_complex_abs_parts
```

Verify, in this order:

```bash
RUSTFLAGS=--diagnostic-width=120 cargo build --release
./target/release/pyib tests/complex_numbers.py /tmp/cx && diff <(/tmp/cx) <(python3 tests/complex_numbers.py)
RUSTFLAGS=--diagnostic-width=120 python3 tests/run_compare.py
```

`run_compare.py` should report 150 of 152. The two failures are environmental
and reproduce on an unmodified compiler: `tk_widgets.py` (no Tcl/Tk headers)
and `stdlib_readline.py` (no readline headers). Anything else is a regression.

For the number, compile `tests/.codon/mandelbrot_adapted.py` and time it beside
`tests/.codon/mandelbrot_codon` with `hyperfine -N`. Do not read the timing
column of `tests/codon_compare.py` without checking the binary first — it takes
`target/release/pyib` as given and never builds it, so a failed build shows up
as an unchanged benchmark rather than as an error. Codon's own column is noisy
in the other direction: it burns ~200 ms of CPU across every core for ~28 ms of
wall, so a busy machine can double it, and a median of three does not protect
against that.

The whole corpus should stay byte-identical. Compile each
`tests/.codon/*_adapted.py` with the old and new compiler and compare output;
all twelve matched for the two stages above.
