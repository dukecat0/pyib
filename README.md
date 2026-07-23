# pyib

Python script, but in binary

`pyib` translates a subset of Python bytecode into LLVM IR and builds a native executable.

## What It Does

- Prompts for a Python script path when no CLI argument is provided.
- Uses Python's `dis` module to extract bytecode instructions.
- Lowers supported bytecode ops into LLVM IR via the Inkwell API.
- Automatically falls back to a runtime Python launcher executable when bytecode or lowering is unsupported.
- Invokes `clang -O2` to emit an executable.

## Supported Instruction Subset

- Stack/control: `RESUME`, `CACHE`, `EXTENDED_ARG`, `NOP`, `PUSH_NULL`, `POP_TOP`, `RETURN_VALUE`, `RETURN_CONST`
- Constants and names: `LOAD_CONST`, `LOAD_SMALL_INT`, `LOAD_NAME`, `LOAD_GLOBAL`, `LOAD_FAST`, `STORE_NAME`, `STORE_FAST`
- Arithmetic: `UNARY_NEGATIVE`, `BINARY_OP` for `+ - * // % & | ^ << >>`
- Calls: `PRECALL`, `CALL`, `CALL_FUNCTION` (builtin `print` only)
- Exceptions: `PUSH_EXC_INFO`, `CHECK_EXC_MATCH`, `POP_EXCEPT`, `RERAISE`, `RAISE_VARARGS`, `COPY`, `LOAD_ASSERTION_ERROR` (driven by the code object's exception table)
- Strings: `BUILD_STRING`, `FORMAT_VALUE` (f-strings), `str()`, `+` concatenation, single-substitution `%s`/`{}` formatting
- Dicts: literals, subscript load/store, `len`, `in`, printing, iteration (`for k in d`), `.keys()`/`.values()`/`.items()`, and `.get(key[, default])`. Lookup is a linear scan (no hashing yet), and views are returned as plain lists.

Current native value support is focused on integer arithmetic and single-argument `print` with integer/string/None.

Strings are heap-backed (`src/compiler/heap_strings.rs`): every value is an id
into module-global tables, with compile-time constants preloaded and runtime
values (`str(n)`, concatenation, computed f-strings) allocated on the heap.
Numbers render with `%.15g`; f-string format specs, multi-argument formatting,
and content-based string comparison are not yet supported.

`try`/`except` is lowered from CPython 3.12's exception table. Bare, typed, and
tuple `except` clauses, `except ... as e`, `else`, `finally`, `raise`, bare
re-raise, `assert`, and propagation across user-function calls are supported.
Exceptions are represented as integer type codes rather than objects, so they
carry no message or traceback; `ZeroDivisionError` is currently the only builtin
operation wired to raise (and only inside programs that use exception
constructs). See `src/compiler/exceptions.rs`.

For broader compatibility, unsupported scripts (for example ones with imports like `import os`) are compiled into a launcher binary that executes the original script with `py/python/python3` at runtime.

## Build

```bash
cargo build --release
```

## Run

Prompt mode:

```bash
cargo run --release
```

Argument mode:

```bash
cargo run --release -- path/to/script.py path/to/output_executable
```

If output path is omitted, the executable is placed next to the script (with `.exe` on Windows).

## Requirements

- Rust toolchain (`cargo`)
- Python 3 (`python`, `py`, or `python3` in PATH)
- LLVM/Clang (`clang` in PATH)

## Example Script

```python
a = 40
b = 2
print(a + b)
```

This compiles to an executable that prints `42`.
