import os
import sys
from os import sep, pathsep, curdir, pardir
from sys import platform

# Reached through the module.
print(os.sep)
print(os.pathsep)
print(os.linesep == "\n" or os.linesep == "\r\n")
print(os.curdir)
print(os.pardir)
print(os.extsep)
print(os.name)
print(sys.platform)

# Reached through `from ... import`, which resolves the same constants.
print(sep)
print(pathsep)
print(curdir)
print(pardir)
print(platform)

# Both spellings agree.
print(sep == os.sep)
print(pathsep == os.pathsep)
print(platform == sys.platform)

# They behave like ordinary strings.
print(len(sep))
print(sep + pardir)
print(pathsep.join(["a", "b"]))
print(curdir + sep + "file")
print(os.name.upper())
print(sep == "/" or sep == "\\")
print(os.curdir == ".")


# Usable inside functions and methods.
def joined(parts):
    return sep.join(parts)


print(joined(["usr", "local"]))


def is_posix():
    return os.name == "posix"


print(is_posix() or os.name == "nt")


class Pather:
    def __init__(self, base):
        self.base = base

    def child(self, name):
        return self.base + os.sep + name


print(Pather("root").child("leaf"))

# Builtin string methods on an imported constant, in a program that also
# defines a class. CPython emits `sep.join(...)` *without* the method bit that
# `xs.count(...)` gets, so dispatching on that bit alone sent this down the
# instance-attribute path once any class existed.
print(sep.join(["x", "y"]))
print(pathsep.upper())
print(sep.startswith("/") or sep.startswith("\\"))
items = [1, 2, 2]
print(items.count(2))
print(items.index(2))

# In a container, and compared by content.
parts = [sep, pardir, curdir]
print(parts)
print(len(parts))
print(pardir in parts)
