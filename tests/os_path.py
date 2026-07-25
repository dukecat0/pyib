import os.path
from os.path import join, normpath, basename, dirname

# join: an absolute component discards everything before it, and a separator is
# only inserted when the left side needs one.
print(os.path.join("a", "b"))
print(os.path.join("a/", "b"))
print(os.path.join("a", "/b"))
print(os.path.join("", "b"))
print(os.path.join("a", ""))
print(os.path.join("a", "b", "c"))
print(os.path.join("/", "a"))
print(os.path.join("a", "b", "/c", "d"))
print(os.path.join("solo"))

# The `from ... import` spelling resolves the same builtin.
print(join("x", "y"))
print(join("x", "/y"))

# normpath: `.` and empty components vanish, `..` cancels a real component,
# exactly two leading separators are preserved, three or more collapse to one.
print(os.path.normpath("a/b"))
print(os.path.normpath("a//b"))
print(os.path.normpath("a/./b"))
print(os.path.normpath("a/b/../c"))
print(os.path.normpath("a/b/.."))
print(os.path.normpath("./a"))
print(os.path.normpath("../a"))
print(os.path.normpath("../../a"))
print(os.path.normpath("/a/../b"))
print(os.path.normpath("/../a"))
print(os.path.normpath("/a/b/"))
print(os.path.normpath("//a/b"))
print(os.path.normpath("///a/b"))
print(os.path.normpath("/"))
print(os.path.normpath("//"))
print(os.path.normpath("///"))
print(os.path.normpath(""))
print(os.path.normpath("."))
print(os.path.normpath(".."))
print(normpath("a/../.."))

# basename / dirname split around the last separator.
print(os.path.basename("/a/b"))
print(os.path.basename("/a/b/"))
print(os.path.basename("a"))
print(os.path.basename(""))
print(os.path.basename("/"))
print(os.path.dirname("/a/b"))
print(os.path.dirname("a/b"))
print(os.path.dirname("a"))
print(os.path.dirname("/"))
print(os.path.dirname("//"))
print(os.path.dirname("a//b"))
print(basename("x/y"))
print(dirname("x/y"))

# Results are ordinary strings.
print(len(os.path.basename("/a/bc")))
print(os.path.join("a", "b") == "a/b")
print(os.path.normpath("a/./b") == "a/b")
print(os.path.basename("/a/b").upper())
print(os.path.dirname("/a/b") + "!")

# Composed with each other and with runtime values.
built = "dir" + "1"
print(os.path.join("root", built, "leaf"))
print(os.path.normpath(os.path.join("root", "..", "other")))
print(os.path.basename(os.path.normpath("/a/b/../c")))
print(os.path.dirname(os.path.join("a", "b", "c")))

# With os.sep, and inside functions and methods.
print(os.path.join("a", "b") == "a" + os.sep + "b")


def under(base, name):
    return os.path.normpath(os.path.join(base, name))


print(under("/root", "child"))
print(under("/root", "../sibling"))
print(under("rel", "./x"))


class Layout:
    def __init__(self, root):
        self.root = root

    def child(self, name):
        return os.path.join(self.root, name)

    def parent(self):
        return os.path.dirname(self.root)


layout = Layout("/base/dir")
print(layout.child("file"))
print(layout.parent())
print(os.path.normpath(layout.child("../up")))

# In a loop, accumulating.
acc = ""
for part in ["a", "b", "c"]:
    acc = os.path.join(acc, part)
print(acc)
print(os.path.normpath(acc))
