import os.path
from pathlib import Path

# Construction normalises: empty and `.` components are dropped and repeated
# separators collapse, but `..` is kept -- Path is not normpath.
print(Path("/a/b"))
print(Path("a//b"))
print(Path("a/b/"))
print(Path("a///b//c"))
print(Path(""))
print(Path("."))
print(Path("/"))
print(Path("//"))
print(Path("///"))
print(Path("./a"))
print(Path("a/./b"))
print(Path("a/../b"))
print(Path("/a/../b"))
print(Path("../a"))
print(Path(".hidden"))

# Several components join before normalising.
print(Path("a", "b"))
print(Path("/a", "b", "c"))
print(Path("a", "/b"))
print(Path("a/", "b"))

# str() gives the bare path; printing inside a container uses repr.
print(str(Path("/a/b")))
print(str(Path("")))
print([Path("/a"), Path("b")])
print(len(str(Path("/a/b"))))

# The `/` operator joins and re-normalises, and an absolute right side wins.
print(Path("/a") / "b")
print(Path("/a") / "b" / "c")
print(Path("a") / "b/")
print(Path("/a") / "/b")
print(Path("/a") / ".")
print(Path("/a") / Path("b"))

# .name is a string; .parent is another Path.
print(Path("/a/b").name)
print(Path("a").name)
print(Path("/").name)
print(Path("/a/b").parent)
print(Path("/a").parent)
print(Path("a").parent)
print(Path("/").parent)
print(Path("a/b/c").parent.parent)
print(Path("/a/b").parent.name)

# Equality is by text, and a Path is never equal to a plain string.
print(Path("/a") == Path("/a"))
print(Path("/a") == Path("/b"))
print(Path("/a") == "/a")
print(Path("a/b") == Path("a//b"))
print(Path("a") == Path("./a"))

# Interoperates with the os.path builtins through str().
print(os.path.basename(str(Path("/a/b"))))
print(os.path.normpath(str(Path("/a/../b"))))
print(Path(os.path.join("x", "y")))

# Built from runtime values, and used in functions and methods.
built = "dir" + "1"
print(Path("/root") / built)


def under(root, name):
    return Path(root) / name


print(under("/base", "leaf"))
# `.name` / `.parent` need the receiver's tag to be known at compile time, so
# they are not read off a function's return value here; see TODO.md.
print(str(under("/base", "leaf")))


class Layout:
    def __init__(self, root):
        self.root = Path(root)

    def child(self, name):
        return self.root / name


layout = Layout("/base/dir")
print(layout.child("file"))
print(str(layout.child("file")))
print(layout.root == Path("/base/dir"))

# Accumulated in a loop.
acc = Path(".")
for part in ["a", "b", "c"]:
    acc = acc / part
print(acc)
print(str(acc))
