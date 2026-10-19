#!/usr/bin/env python3
"""LC-3 assembly, disassembly, batch execution, terminal and debugger tools."""
import argparse
import json
from pathlib import Path

from assembler import assemble, disassemble, object_bytes
from debugger import Debugger
from run import read_object
from vm import LC3


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    asm = sub.add_parser("assemble")
    asm.add_argument("source")
    asm.add_argument("-o", "--output", required=True)
    asm.add_argument("--symbols", help="write symbol table as JSON")
    dis = sub.add_parser("disassemble")
    dis.add_argument("object")
    for command in ["run", "debug"]:
        run = sub.add_parser(command)
        run.add_argument("image", help=".asm source or .obj image")
        run.add_argument("--input", default="")
        run.add_argument("--max-steps", type=int, default=1000000)
        run.add_argument("--symbols", help="symbol table JSON from assemble")
        run.add_argument("--os", help="load a supplemental OS .obj before the program")
        run.add_argument("--vector-traps", action="store_true", help="execute trap handlers in VM memory")
        run.add_argument("--display-delay", type=int, default=0, help="instructions before display is ready")
        if command == "run":
            run.add_argument("--terminal", action="store_true", help="read live terminal input (POSIX)")
    args = parser.parse_args()
    try:
        if args.command == "assemble":
            origin, words, symbols = assemble(Path(args.source).read_text())
            Path(args.output).write_bytes(object_bytes(origin, words))
            if args.symbols:
                Path(args.symbols).write_text(json.dumps(symbols, indent=2) + "\n")
        elif args.command == "disassemble":
            origin, words = read_object(args.object)
            print(".ORIG x" + format(origin, "04X"))
            for offset, word in enumerate(words):
                print("    " + disassemble(word, origin + offset))
            print(".END")
        else:
            symbols = {}
            if args.image.lower().endswith(".asm"):
                origin, words, symbols = assemble(Path(args.image).read_text())
            else:
                origin, words = read_object(args.image)
            if args.symbols:
                symbols.update(json.loads(Path(args.symbols).read_text()))
            vm = LC3()
            if args.os:
                os_origin, os_words = read_object(args.os)
                vm.load(os_origin, os_words)
            vm.load(origin, words)
            vm.host_traps = not args.vector_traps
            if args.display_delay < 0:
                raise ValueError("negative display delay")
            vm.display_delay = args.display_delay
            vm.feed_input(args.input)
            if args.command == "debug":
                Debugger(vm, symbols).interact()
            elif args.terminal:
                from terminal import Terminal
                with Terminal(vm) as terminal:
                    terminal.run(args.max_steps)
            else:
                vm.run(args.max_steps)
                print(vm.output, end="")
    except (OSError, ValueError, EOFError, RuntimeError) as error:
        parser.exit(1, str(error) + "\n")
    except KeyboardInterrupt:
        parser.exit(130, "interrupted\n")


if __name__ == "__main__":
    main()
