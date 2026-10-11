# Enum support

Enums are a compiler feature backed by static metadata, rather than compiled
`Lib/enum.py`. Members carry packed class/member identifiers; aliases share
their canonical member's identifier. Follow [STDLIB.md](STDLIB.md) when extending
the supported surface.

## Existing coverage

The differential fixtures cover:

- Stage 0 — class constants, inherited constants and instance shadowing:
  `tests/class_variables.py`.
- Stage 1 — plain Enum names, values, identity and equality: `tests/enum_simple.py`.
- Stage 2 — canonical iteration, aliases, lookup, membership, formatting and `__members__`:
  `tests/enum_collect.py`.
- Stage 3 — IntEnum, StrEnum and `auto()`: `tests/enum_kinds.py`.
- Stage 4 — Flag/IntFlag combinations, inversion and iteration: `tests/enum_flags.py`.
- Stage 5 — instance methods, builtin properties and `enum.property`:
  `tests/enum_methods.py`.

Class constants are resolved through the MRO, with instance slots taking
precedence. The earlier class-variable prerequisite and static enum stages
are complete; these fixtures define their verified scope.

## Remaining work

- Dynamic hooks: `_missing_`, `_generate_next_value_` and custom `__new__`.
  Supporting a hook must preserve its behavior; otherwise refuse it by name.
- Functional enum creation, including computed member names or values.
- `@unique` and `@verify` validation.
- Generated order/alias coverage with larger member sets, checking definition
  order, canonical member counts and the full `__members__` name map.

Compiling enum's metaclass implementation, pickling and CPython module/object
integration remain outside the static subset. Extending an enum that already
has members must retain CPython's rejection behavior.

## Verification

```bash
cargo build --release
cargo test -- --test-threads=1
python3.12 tests/run_compare.py
```

Compare names, values, identity, aliases, order, `str()` and `repr()` against
CPython 3.12. Add refusal cases to `tests/unguarded_errors.py` for unsupported
features, checking a nonzero exit and the refused member's name.
