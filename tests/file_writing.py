# Writing a file: `Path.open("w")`, `.write()`, `.writelines()`, `.close()`.
#
# The mirror of `file_reading.py`, and deliberately not built the same way. A
# read finishes inside `open()` -- the contents are slurped and the descriptor
# goes -- so a read file is a snapshot and its payload is a string id. A write
# cannot: the bytes arrive across later statements, so the handle has to outlive
# the call. It is the one value in pyib backed by a live OS resource, and it
# wears its own tag for exactly that reason.
#
# Everything here is idempotent: the test runs twice against the same paths,
# once compiled and once under CPython, and `"w"` truncates. It leaves its files
# behind, as `pathlib_fs.py` leaves its directories -- pyib has no way to remove
# one.

from pathlib import Path

root = Path("/tmp/pyib_write_test")
root.mkdir(parents=True, exist_ok=True)

target = root / "basic.txt"

# `write` answers the number of *characters*, which is what CPython returns --
# not the number of bytes that reached the stream.
with target.open("w") as handle:
    print(handle.write("hello\n"))
    print(handle.write(""))
    # No separator is added between the items: `writelines` is
    # `for line in lines: write(line)`, not "write these as lines".
    handle.writelines(["second\n", "third\n"])
    handle.writelines([])

print(target.open().read())

# `"w"` truncates, so a second write does not append to the first.
with target.open("w") as handle:
    handle.write("replaced\n")
print(target.open().read())

# `"a"` does append.
with target.open("a") as handle:
    handle.write("appended\n")
print(target.open().read())

# The builtin `open()` reaches the same two emitters the method does, so the
# two spellings produce the same file. A string path and a `Path` path both
# carry a string id, which is the whole of what either emitter reads.
builtin_file = root / "builtin.txt"
with open(builtin_file, "w") as handle:
    handle.write("via builtin\n")
print(open(builtin_file).read())
print(open(builtin_file).read() == builtin_file.open().read())

# Without `with`, closing by hand. Closing twice is a no-op, as in CPython.
manual = root / "manual.txt"
handle = manual.open("w")
handle.write("by hand\n")
handle.close()
handle.close()
print(manual.open().read())

# The bytes are on the stream before the file is reopened, which is the whole
# point of the handle being closed at the end of the `with` block.
print(manual.exists())

# A file written in one place and read through a path built in another.
def write_to(path, text):
    with path.open("w") as stream:
        stream.write(text)
    return path


written = write_to(root / "indirect.txt", "through a function\n")
print(written.open().read())

# Text with the bytes that matter to a byte-oriented writer: a newline in the
# middle, and a trailing one that is not doubled.
mixed = root / "mixed.txt"
with mixed.open("w") as handle:
    handle.write("a\nb\n")
print(len(mixed.open().read()))
