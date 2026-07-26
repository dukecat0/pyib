# The first filesystem calls: `Path.mkdir`, `Path.exists`, and `os.getuid`.
#
# Kept to calls whose whole interface is a path and an int. `access` answers
# "does this exist" without `stat`, whose layout pyib would otherwise have to
# assume -- which is also why `is_dir`/`is_file` are still missing.
#
# Everything here is idempotent on purpose: this test runs twice, once native
# and once under CPython, against the same directory, so it must not depend on
# starting from a clean slate. It does leave the tree behind, since pyib has no
# way to remove one.

import os
from pathlib import Path

root = Path("/tmp/pyib_fs_test")
deep = root / "a" / "b" / "c"

# `parents=True` creates each prefix in turn; `exist_ok=True` forgives a
# directory that is already there, which is what makes a second run agree.
deep.mkdir(parents=True, exist_ok=True)
print(deep.exists())
print(root.exists())
print((root / "a").exists())
print((root / "a" / "b").exists())
print((root / "never-created").exists())

# Running it again changes nothing.
deep.mkdir(parents=True, exist_ok=True)
print(deep.exists())

# Without `parents`, when the parent is already there.
sibling = root / "a" / "sibling"
sibling.mkdir(exist_ok=True)
print(sibling.exists())

# `exists()` on a plain string path is not a thing -- it is a Path method --
# but the receiver may come from anywhere a Path does.
def child_of(base, name):
    return base / name


print(child_of(root, "a").exists())
print(child_of(root, "absent").exists())

# The flags are read at runtime, so a variable works as well as a literal.
make_parents = True
forgive = True
(root / "d" / "e").mkdir(parents=make_parents, exist_ok=forgive)
print((root / "d" / "e").exists())

# `os.getuid`, which is what `user_runtime_dir` interpolates into a path.
print(os.getuid() >= 0)
print(os.getuid() == os.getuid())
print("/run/user/" + str(os.getuid()) == f"/run/user/{os.getuid()}")
