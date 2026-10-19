# LC-3 simulator and tools

The VM and binary object-file runner work with CPython and pyib's native AOT,
JIT, and source-only frontends. Assembly, debugging and live terminal tools run
under CPython using the standard library.

From the repository root:

```sh
cargo build --release
python3.12 examples/lc3/main.py
PYIB_STRICT=1 PYIB_FRONTEND=source-only ./target/release/pyib --jit examples/lc3/main.py

# Assemble, run an actual .obj, and compile the object-file runner:
python3.12 examples/lc3/tool.py assemble examples/lc3/hello.asm -o /tmp/hello.obj --symbols /tmp/hello.sym
python3.12 examples/lc3/run.py /tmp/hello.obj
PYIB_STRICT=1 PYIB_FRONTEND=source-only ./target/release/pyib examples/lc3/run.py /tmp/lc3
/tmp/lc3 /tmp/hello.obj --input 'abc' --max-steps 100000

# Debug assembly directly, or use an .obj with its JSON symbol table:
python3.12 examples/lc3/tool.py debug examples/lc3/hello.asm
python3.12 examples/lc3/tool.py debug /tmp/hello.obj --symbols /tmp/hello.sym

# Execute OS trap handlers as guest LC-3 instructions:
python3.12 examples/lc3/tool.py assemble examples/lc3/os.asm -o /tmp/lc3-os.obj
python3.12 examples/lc3/tool.py run examples/lc3/hello.asm --os /tmp/lc3-os.obj --vector-traps

# Live POSIX terminal; Ctrl-C and errors restore terminal settings:
python3.12 examples/lc3/tool.py run program.obj --terminal

# Entire LC-3 workload, language compatibility, and host tooling checks:
python3.12 tests/fuzz_lc3.py
```

`tests/run_compare.py` also discovers the regression harness automatically.

## Machine

`vm.py` implements all 15 assigned opcodes, 65,536 memory words, eight registers,
16-bit wrapping, N/Z/P flags, PSR privilege/priority state, user/supervisor stack
switching, RTI, architectural exception entry, and prioritized nested interrupts.
User-mode RTI enters vector x00; reserved opcode xD enters vector x01. These
exceptions save the incremented PC, so an RTI from their handler resumes at the
following instruction. Keyboard interrupts use vector x80 and priority 4; the
interrupt/exception table starts at x0100.

Instruction encodings and LEA's preservation of condition codes follow the
[UT Austin 2023 LC-3 ISA sheet](https://users.ece.utexas.edu/~patt/23f.306/Handouts/LC3_Instruction_Set.pdf).
Stack frames and event entry follow the
[LC-3 ISA appendix, RTI and interrupt processing](https://www.cs.auckland.ac.nz/courses/compsci210s1c/tutorials/03/PattPatelAppA_2.pdf).
Older LC-3 references differ on LEA's flags. This is an instruction-level
simulator; display latency is measured in executed instructions rather than
microarchitecture clock cycles.

The keyboard uses xFE00/xFE02, including its interrupt-enable bit. Display status
and output use xFE04/xFE06; xFFFE controls execution. `display_delay` selects how
many instructions pass after a display write before the ready bit returns.
Host GETC, OUT, PUTS, IN, PUTSP and HALT are enabled by default. These shortcuts
preserve CC, save R7, accumulate console output, and halt without a banner.
Set `host_traps = False` to execute every trap through its vector table instead.
`os.asm` supplies all six guest trap services, a keyboard echo handler, and halt
handlers for the two architectural exceptions. It is a small monitor, not a
multitasking operating system; its trap routines use static register-save slots.

For embedding, import `LC3` from `vm`, then use `load(origin, words)`,
`feed_input(text)`, `run(max_steps)` and `step()`. Console text accumulates in
`output`. Registers (`reg`), `pc`, `cc`, `psr`, `usp`, `ssp`, and executed `steps`
are exposed. Use `set_psr(value)` to switch privilege and stack banks safely.
Use `request_interrupt(vector, priority)` for external vectors x80–xFF at
priorities 1–7; masked requests remain pending until eligible. Interrupts are
checked before each instruction fetch, and a step executes one handler instruction
after taking an interrupt.

`load` preserves other segments and registers, chooses an entry PC and enables
execution. A fresh `LC3()` starts in user mode with Z set, USP xFDFF and SSP
x3000. Create a new machine for a full reset. Use `read`/`write` for memory with
device effects; direct `memory` access bypasses devices. Buffered input accepts
byte-valued characters and raises `EOFError` when exhausted. A budget exhaustion
raises `RuntimeError` and preserves state for another run. Unterminated PUTS and
PUTSP scans stop after one address space. Host errors during an instruction are
diagnostics; retrying the instruction is not transactional.

## Assembly and debugger

`assembler.py` handles labels, comments, signed immediates, symbol offsets,
register and operand bounds, all instructions, branch variants, trap aliases,
`.ORIG`, `.END`, `.FILL`, `.BLKW`, and `.STRINGZ` with common escapes. It writes
big-endian object files and optional JSON symbol tables. Numeric PC-relative
operands are displacements; symbolic operands are target addresses.

`tool.py disassemble image.obj` emits reassemblable source. Reserved or
noncanonical encodings use `.FILL` to preserve their exact bits. The debugger
supports `step [N]`, `continue [N]`, `regs`, `mem ADDRESS [N]`,
`disasm ADDRESS [N]`, `break ADDRESS`, `delete ADDRESS`, `breaks`,
`set REGISTER VALUE`, `input TEXT`, `output`, and `quit`. Addresses can be symbols
or LC-3 numeric literals. Continuing from a breakpoint executes its instruction
once before checking for another visit.

## pyib compatibility changes

- `ord()` and `chr()` validate runtime tags, including values whose inferred type
  is unknown, and propagate catchable type/range errors. The VM no longer needs
  explicit `str`/`int` conversions to satisfy inference.
- `NotImplementedError` is a builtin subclass of `RuntimeError`; `OSError` is also
  registered for binary read failures.
- `Path.read_bytes()` returns a distinct immutable bytes value without UTF-8 or
  newline conversion. Native bytes currently support length, integer indexing,
  slicing, iteration, equality, ordering, representation and hashing. Mutation is
  rejected. Binary arithmetic is refused explicitly; this is a bytes subset.
- Source-only mode supports top-level classes, method/default metadata, local
  modules/packages and imports, attributes, bitwise operations, loops and basic
  exception handlers. Extended syntax lowers from Rust's parsed AST through the
  shared normalized instruction representation into IR; it never invokes Python
  for bytecode extraction. Unsupported source constructs still receive named
  diagnostics. This does not establish full Python source-language coverage.
- The batch runner parses its few command-line options directly, avoiding
  dependencies on broader argparse behavior.

Verification covers all machine opcodes, flags, offsets, PC/address wrap,
JSRR R7 aliasing, traps, PSR/stack restoration, nested and keyboard interrupts,
device readiness, bad images, input exhaustion and resumable budgets. An
arithmetic oracle checks 1,024 ADD/AND instructions. Host tests round-trip all
65,536 words through disassembly/assembly, execute the bundled OS services, test
debugger breakpoints, and verify terminal restoration after errors and Ctrl-C.
Native checks compare CPython against AOT and JIT with both bytecode and
source-only frontends, including binary files containing all 256 byte values.
These checks are regression coverage, not an external LC-3 conformance suite.
