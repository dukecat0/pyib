"""Run big-endian LC-3 .obj images with CPython or native pyib."""
import sys
from pathlib import Path
from vm import LC3


def read_object(path):
    data = Path(path).read_bytes()
    if len(data) < 2 or len(data) % 2:
        raise ValueError("object must contain an origin and whole 16-bit words")
    origin = (data[0] << 8) | data[1]
    words = []
    for i in range(2, len(data), 2):
        words.append((data[i] << 8) | data[i + 1])
    if len(words) > 65536 - origin:
        raise ValueError("object exceeds LC-3 memory")
    return origin, words


def main():
    # A small parser keeps this batch runner independent of host tooling.
    path = ""
    console_input = ""
    max_steps = 1000000
    index = 1
    while index < len(sys.argv):
        option = sys.argv[index]
        if option == "--help" or option == "-h":
            print("usage: run.py OBJECT [--input TEXT] [--max-steps N]")
            return
        elif option == "--input" or option == "--max-steps":
            if index + 1 >= len(sys.argv):
                raise ValueError("missing value for " + option)
            index += 1
            if option == "--input":
                console_input = sys.argv[index]
            else:
                max_steps = int(sys.argv[index])
        elif option.startswith("-"):
            raise ValueError("unknown option " + option)
        elif path != "":
            raise ValueError("only one object file may be supplied")
        else:
            path = option
        index += 1
    if path == "":
        raise ValueError("an object file is required; use --help for usage")
    origin, words = read_object(path)
    vm = LC3()
    vm.load(origin, words)
    vm.feed_input(console_input)
    vm.run(max_steps)
    print(vm.output, end="")


if __name__ == "__main__":
    main()
