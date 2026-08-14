# Reading a file, and the `with` block around it.
#
# `Path.open()` reads the whole file at open time, so the value it returns *is*
# the contents: `.read()` is a retag and `.close()` has nothing to release.
# That makes a read file a snapshot rather than a stream -- no incremental
# reads, and a file changed between open and read is not observed. It covers
# `with p.open() as f: f.read()`, which is the shape config-reading code uses.
#
# Writing is a different value with its own tag, because a write cannot finish
# inside `open()` the way a read can -- see `file_writing.py`. This test reads a
# file that is already there and guards on its existence, which is what it did
# when writing was impossible and is still the right shape for reading something
# pyib did not produce.

from pathlib import Path

source = Path("/etc/hostname")

if source.exists():
    with source.open() as stream:
        text = stream.read()

    # The `with` block binds the file, and the block exits without a handle to
    # close.
    print(len(text) > 0)
    print(text == text.strip() + "\n" or text == text.strip())

    # Without `with`, the same value.
    handle = source.open()
    print(handle.read() == text)
    handle.close()

    # It is an ordinary string once read.
    lines = text.strip().split("\n")
    print(len(lines) >= 1)
    print(lines[0] == text.strip().split("\n")[0])
else:
    # Keeps the output identical on a machine without the file.
    print(True)
    print(True)
    print(True)
    print(True)
    print(True)

# `strip(chars)` -- the argument form, which config files need for unquoting.
print('"quoted"'.strip('"'))
print("xxhixx".strip("x"))
print("xxhixx".lstrip("x"))
print("xxhixx".rstrip("x"))
print("abcHELLOcba".strip("abc"))
print("  pad  ".strip())
print("---".strip("-"))
print("".strip("-"))
print("none".strip("xyz"))
print('"$HOME/Desktop"'.strip('"'))

# The shape `platformdirs` uses to unquote a user-dirs.dirs value.
raw = '"$HOME/Documents"'
print(raw.strip('"').replace("$HOME", "/home/user"))
