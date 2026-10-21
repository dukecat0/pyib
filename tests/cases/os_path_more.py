import os
import os.path
from os.path import isabs, splitext

# isabs.
print(os.path.isabs("/usr/lib"))
print(os.path.isabs("usr/lib"))
print(os.path.isabs(""))
print(os.path.isabs("/"))
print(isabs("//a"))
print(isabs("./a"))

# split: the two halves basename and dirname already produced, as a tuple.
print(os.path.split("/usr/lib/file.txt"))
print(os.path.split("file.txt"))
print(os.path.split("/"))
print(os.path.split("a/b/"))
print(os.path.split(""))
head, tail = os.path.split("/etc/hosts")
print(head)
print(tail)
print(len(os.path.split("a/b")))

# splitext: the split is at the last dot of the last component, and leading
# dots of a filename do not count as one.
print(os.path.splitext("archive.tar.gz"))
print(splitext(".bashrc"))
print(os.path.splitext("noext"))
print(os.path.splitext("/a.b/c"))
print(os.path.splitext("..x"))
print(os.path.splitext("a/.b.c"))
print(os.path.splitext("trailing."))
root, ext = os.path.splitext("/tmp/report.pdf")
print(root)
print(ext)
print(ext == ".pdf")
print(len(ext))

# exists, on absolute paths so the answer does not depend on where the program
# is run from.
print(os.path.exists("/"))
print(os.path.exists("/definitely-not-here-9182"))

# getcwd and abspath depend on the working directory, which differs between the
# interpreter and the compiled binary here, so check the relationships rather
# than the directory itself.
cwd = os.getcwd()
print(os.path.isabs(cwd))
print(len(cwd) > 0)
print(os.path.abspath(".") == cwd)
print(os.path.abspath("") == cwd)
print(os.path.abspath("x") == os.path.join(cwd, "x"))
print(os.path.abspath("a/../b") == os.path.join(cwd, "b"))
print(os.path.abspath("/tmp/../etc"))
print(os.path.abspath("/a/b/../c"))
print(os.path.dirname(os.path.abspath("file.txt")) == cwd)


# The results are ordinary values: usable in functions, containers, and
# comparisons.
def extension(name):
    return os.path.splitext(name)[1]


print(extension("photo.jpeg"))
print(extension("Makefile"))

names = ["a.txt", "b.md", "c"]
print([os.path.splitext(n)[1] for n in names])
print(os.path.split("x/y") == ("x", "y"))
print(os.path.splitext("x.y") != ("x", "y"))
