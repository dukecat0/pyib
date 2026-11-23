# Spike: serc as pyib's bytecode frontend

Can [serc](https://github.com/astral-experiments/serc) replace pyib's shell-out
to CPython's `dis`, so the bytecode frontend stops needing a matching
interpreter on the machine?

**Yes, and the decoding is exact.** On pyib's own compilable corpus the
instruction records this spike produces are identical to `dis`, and on 243k
lines of numpy they match 895,564 of 895,574. But the integration is bigger
than "call serc instead", in two ways that were not obvious going in: the
useful data structure is sealed behind `pub(crate)`, and pyib consumes `dis`'s
*presentation* layer rather than bytecode.

This is a spike. It is a standalone crate with its own `[workspace]` table, so
`cargo build` at the repository root neither compiles nor resolves it, and
pyib's own `Cargo.toml` is untouched.

## Results

```
$ P=$(uv python find 3.12.13)
$ $P compare_with_dis.py target/release/serc_frontend_spike \
      ../../examples/transformer/tiny_gpt.py ../../examples/lc3/*.py
code objects     : 74
instructions     : 6275
identical        : 6275
match rate       : 100.000%

$ $P compare_with_dis.py target/release/serc_frontend_spike $(find numpy -name '*.py')
code objects     : 14114
instructions     : 895574
identical        : 895564
match rate       : 99.999%
```

Frontend cost, both on ext4, 564-line self-contained module, median of 9 fresh
processes:

| Path | Time |
| --- | ---: |
| CPython helper: spawn + `dis` + JSON | 105.7 ms |
| this spike: serc compile + marshal round trip + decode + JSON | **17.7 ms** |

6x, and that figure is pessimistic on both counts that matter: it includes the
marshal round trip that only exists because of the visibility problem below,
and it includes pretty-printing JSON that an in-process frontend would not
produce at all.

## What the spike had to build, and why

### 1. `marshal.rs` -- a CPython marshal reader (~380 lines)

serc's `CompiledModule` holds a `Box<CodeObject>`, and `CodeObject` is
`pub(crate)` with every one of its fields `pub(crate)` -- 95 occurrences of
`pub(crate)` in `code_object.rs` and not one plain `pub`. Its fields are
*exactly* what pyib's `ExtractedCodeUnit` wants:

```rust
pub(crate) struct CodeObject {
    pub(crate) arg_count: u32,
    pub(crate) positional_only_arg_count: u32,
    pub(crate) keyword_only_arg_count: u32,
    pub(crate) stack_size: u32,
    pub(crate) flags: u32,
    pub(crate) bytecode: Vec<u8>,
    pub(crate) constants: Vec<Constant>,
    pub(crate) names: Vec<MetadataName>,
    pub(crate) locals: Vec<MetadataName>,
    pub(crate) local_kinds: Vec<u8>,
    // ... name, qualified_name, first_line_number, line_table, exception_table
}
```

The public surface offers `bytecode()`, which is the *module-level* instruction
stream only -- no nested functions, no constants, no names, no locals -- and
`marshal()`. So the only way to the full tree from outside the crate is to
marshal it and parse it straight back.

**That round trip is pure waste, and removing it is a visibility change
upstream, not new functionality.** An accessor returning the code tree, or
making the type public, would delete this file. It is the single highest-value
thing to ask serc for.

The reader is not quite mechanical. References are the part that is easy to get
subtly wrong: a type byte with `FLAG_REF` means "record this object in the ref
table", and CPython *reserves* the slot before reading a container's contents,
so a nested flagged object takes the later index. Append after the read instead
and the table is numbered inside-out, with every `TYPE_REF` resolving to the
wrong object.

### 2. `decode.rs` -- a `dis`-equivalent decoder (~330 lines + 33 KB generated tables)

**pyib does not consume bytecode.** It consumes `dis.get_instructions()`
records -- `opname`, `arg`, `argval`, `argrepr`, `offset` -- and several
lowering decisions read `argrepr` rather than the operand: the operator symbol
for `BINARY_OP` comes out of `argrepr`, so those strings are an interface, not
cosmetics. Reproducing `dis` is therefore most of the work, and it is more than
a loop over bytes:

- **Inline caches.** 3.12 reserves data code-units after many opcodes. `dis`
  skips them; a decoder that does not reads cache payloads as opcodes and
  produces confident nonsense.
- **Per-opcode operand encoding.** `LOAD_GLOBAL` keeps a flag in bit 0 with the
  name index above it, `LOAD_SUPER_ATTR` uses two flag bits, `COMPARE_OP`
  shifts by four, and a relative jump target is measured from after the
  instruction *and* its caches.
- **`argrepr` is a format.** `"NULL + foo"`, `"to 146"`, `"with format"`, the
  `MAKE_FUNCTION` flag list, the intrinsic description tables.

Opcode metadata is generated from CPython's `opcode` module by
`make_opcode_table.py` and vendored, rather than queried at run time --
querying it would mean starting the interpreter this exercise exists to stop
needing. **Generate these tables; do not transcribe them.** Hand-writing the
intrinsic descriptions from memory cost a 114-instruction mismatch across the
numpy corpus: 3.12 has `INTRINSIC_TYPEALIAS` at index 11, which the
hand-written table omitted, and it carried a 3.13-only `intrinsic_2` entry that
does not exist in 3.12.

### 3. Not built: the normalization layer

`src/python_bytecode.py` is 197 lines that sit *on top* of `dis`, and pyib
depends on all of it: fusing comprehension patterns
(`GET_ITER`/`LOAD_FAST_AND_CLEAR`), rewriting `LOAD_FAST` to `LOAD_CLOSURE`
against `co_cellvars`, turning `CALL_KW` plus a preceding `LOAD_CONST` into
`KW_NAMES` plus `CALL`, folding `SET_FUNCTION_ATTRIBUTE` into `MAKE_FUNCTION`
flags, synthesizing slice handling, and absorbing 3.12-to-3.14 opcode
differences. Porting that to Rust is a separate job of comparable size and is
not attempted here. **The spike establishes that the hard, correctness-critical
half is reproducible; it does not establish that the whole port is cheap.**

## Known residue

Ten instructions out of 895,574, all `LOAD_CONST` `argrepr`, in two classes --
and both are artifacts of *rendering constants as Python `repr` strings* so
they can be diffed against `dis` text. A real integration would hand pyib the
typed constant, and neither would exist:

- **Float shortest-repr tie-breaks.** `2.9802322387695313e-08` against
  CPython's `...312e-08`. Both round-trip; Rust's formatter and CPython's break
  the tie differently.
- **Non-BMP escaping.** `'\U0010ffff'`. Python escapes by Unicode printability;
  the spike approximates with the C0/C1 control ranges.

Separately, **set repr order is not recoverable** and never will be: marshal
stores a frozenset's elements, not the bucket order a live CPython will rebuild
from hashing. 21 constants in numpy and 2 in the pyib corpus render the same
elements in a different order. The comparison harness counts these separately
rather than failing or hiding them.

## Version pinning is load-bearing

The vendored tables are 3.12's, and serc's `compile()` defaults to **3.14** --
a 3.14 stream decoded against 3.12 tables is garbage that still parses, so
`main.rs` pins `PythonVersion::Py312` explicitly. A real frontend needs one
table per version it supports, selected the same way pyib already selects a
frontend.

Run `compare_with_dis.py` with **CPython 3.12.13 or newer**, not Ubuntu's
3.12.3. serc targets 3.12.14, and the 3.12 series changed the compiler
mid-stream: against 3.12.3, 3,874 of numpy's 14,100 code objects differ in
`co_linetable` and 5 in `co_code` -- and CPython 3.12.3 differs from 3.12.13 in
exactly the same places, so it is a patch-release change and not anything about
serc.

## Files

- `src/main.rs` -- CLI: compile, unmarshal, decode, emit JSON
- `src/marshal.rs` -- marshal v4 reader
- `src/decode.rs` -- `dis`-equivalent decoder and Python `repr`
- `src/opcodes_312.rs` -- generated; do not edit
- `make_opcode_table.py` -- regenerates the above from any CPython 3.12.x
- `compare_with_dis.py` -- the differential harness
- `make_extract_script.py` -- reassembles `python_bridge.rs`'s
  `EXTRACT_SCRIPT` into `extract_script.py`, so the current frontend can be
  timed standalone. Generated, not committed: it duplicates sources already in
  this repository and a copy would go stale silently.

## Recommendation

Ask serc for access to the code tree first. It is a small upstream change, it
deletes `marshal.rs`, and it turns the rest into a decoder plus the
normalization port. If the answer is no, the round trip works and costs 6x less
than the subprocess it replaces -- so the dependency can go either way.
