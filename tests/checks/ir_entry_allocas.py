#!/usr/bin/env python3
"""Every `alloca` pyib emits must sit in its function's entry block.

An `alloca` is given back when the *function* returns, not when the block that
made it is left. One reached twice therefore allocates twice, so an `alloca`
inside a loop grows the stack once per iteration, without bound -- and nothing
in a differential test notices, because the program's answer is correct right
up until the stack runs out.

That is not hypothetical. `mandelbrot` in the Codon corpus is a module-body
loop nest whose `z ** 2` scratch slot was emitted where the instruction was
lowered, inside the loop. It overflowed an 8 MB stack under ASan, whose
redzones make each allocation bigger, while passing every ordinary run. The
signature was that the stack it needed scaled with the iteration count.

`entry_alloca` in `src/compiler/analysis.rs` is the fix -- one slot per site
instead of one per execution, and `mem2reg` can then promote it, which it only
does for allocas in the entry block. This is the ratchet that keeps a new
`build_alloca` at the insert point from putting one back.

DESIGN.md#performance finding 1's rule applies: **assert on the IR, not on the timing.** A
stack that grows per iteration is a crash on a big enough input and noise on
everything smaller, so a timing or output test cannot see it. Reading the
emitted `.ll` can.

Run by `run_compare.py` alongside the fuzz harnesses; it reports itself.
"""
from __future__ import annotations

import os
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from suite_selection import resolve_case

# The programs to compile and read. Chosen for *shape* rather than coverage:
# each drives instruction lowering inside a loop, which is where a scratch slot
# emitted at the insert point becomes a per-iteration allocation. Between them
# they reach the arms that own most of the emitter's scratch slots -- complex
# arithmetic, string building and splitting, subscripting, dict and set
# operations, comparisons that fall back to a runtime call, and iteration over
# each container kind.
PROGRAMS = (
    "benchmark_dataset.py",
    "benchmark_dict.py",
    "benchmark_sort.py",
    "benchmark_strings.py",
    "complex_numbers.py",
    "dict_iter.py",
    "list_basics.py",
    "sets.py",
    "string_methods_more.py",
    "string_search_anchored.py",
)

DEFINE = re.compile(r"^define [^\n]*?@([\w.$]+)\(", re.M)
LABEL = re.compile(r"^([%\w.\-]+):")
ALLOCA = re.compile(r"^\s*%([\w.\-]+) = alloca ")


def offenders(ir: str) -> list[tuple[str, str, str]]:
    """(function, block, slot) for every alloca outside an entry block.

    The entry block is the **first** block of the function, which is not the
    same as "everything before the first label": LLVM prints a label for it
    whenever it has a name, and pyib names it `ir_entry`. Counting blocks
    rather than looking for the first label is what tells those apart -- the
    first version of this harness did the latter and called every `ir_entry`
    slot an offender.
    """
    found: list[tuple[str, str, str]] = []
    for match in DEFINE.finditer(ir):
        function = match.group(1)
        # From just past the signature's opening brace: `match` ends at the
        # parameter list, and the rest of the signature line is not part of the
        # body -- counting it as one made the entry block's own label look like
        # a second block.
        rest = ir[match.end():]
        opened = rest.find("{\n")
        if opened < 0:
            continue
        rest = rest[opened + 2:]
        end = rest.find("\n}\n")
        body = rest if end < 0 else rest[:end]
        index = 0
        block = "entry"
        started = False  # whether anything but the entry label has been seen
        for line in body.split("\n"):
            if line.startswith("define "):
                break
            label = LABEL.match(line)
            if label:
                # A label before any instruction names the entry block itself,
                # so it does not leave it. Every later one starts a new block.
                if started or index > 0:
                    index += 1
                else:
                    started = True
                block = label.group(1)
                continue
            if line.strip():
                started = True
            slot = ALLOCA.match(line)
            if slot and index > 0:
                found.append((function, block, slot.group(1)))
    return found


def main() -> int:
    tests_dir = Path(__file__).resolve().parents[1]
    project_root = tests_dir.parent
    pyib_bin = project_root / "target" / "release" / "pyib"
    artifacts = tests_dir / ".pyib_artifacts"
    artifacts.mkdir(exist_ok=True)

    if not pyib_bin.exists():
        print(f"compiler not built: {pyib_bin}", file=sys.stderr)
        return 2

    env = dict(os.environ)
    checked = 0
    functions = 0
    failures: list[str] = []

    for name in PROGRAMS:
        source = resolve_case(name)
        # Its own output name, so a parallel run of the differential suite over
        # the same programs cannot race this one for the artifact.
        binary = artifacts / f"ir_entry_allocas_{source.stem}"
        built = subprocess.run(
            [str(pyib_bin), str(source), str(binary)],
            cwd=project_root, capture_output=True, text=True, timeout=300, env=env,
        )
        if built.returncode != 0:
            # A refusal is this harness's business only if it hides a program
            # it was meant to read, so it is reported rather than passed over.
            reason = (built.stderr.strip() or built.stdout.strip()).splitlines()
            print(f"  {name}: pyib refused it ({reason[-1][:80] if reason else 'no message'})")
            continue
        ir_path = binary.with_suffix(".ll")
        if not ir_path.exists():
            print(f"  {name}: no .ll emitted beside {binary.name}")
            continue

        checked += 1
        ir = ir_path.read_text(errors="replace")
        functions += len(DEFINE.findall(ir))
        for function, block, slot in offenders(ir):
            failures.append(f"{name}: %{slot} in block {block!r} of {function}")

    if checked == 0:
        print("no programs compiled; nothing checked", file=sys.stderr)
        return 1

    if failures:
        print(f"allocas outside an entry block ({len(failures)}):")
        for line in failures[:40]:
            print(f"  {line}")
        if len(failures) > 40:
            print(f"  ... and {len(failures) - 40} more")
        print(
            "\nEach is a stack allocation every time control reaches it. Emit it"
            "\nwith `entry_alloca` (src/compiler/analysis.rs) instead of"
            "\n`builder.build_alloca`, which allocates at the insert point.",
            file=sys.stderr,
        )
        return 1

    print(f"every alloca is in an entry block: {functions} functions across {checked} programs")
    return 0


if __name__ == "__main__":
    sys.exit(main())
