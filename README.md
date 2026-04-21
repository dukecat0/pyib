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

Current native value support is focused on integer arithmetic and single-argument `print` with integer/string/None.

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
