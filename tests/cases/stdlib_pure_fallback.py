# Pure-Python stdlib fallback: unmodified CPython Lib/bisect.py and Lib/stat.py
# (both guarding optional C accelerators `_bisect` / `_stat` with
# `try/except ImportError`) compile and match CPython alongside native builtins.
import bisect
import collections
import stat


xs = [1, 3, 5, 7, 9]
print(bisect.bisect_left(xs, 5), bisect.bisect_right(xs, 5))
print(bisect.bisect_left(xs, 4), bisect.bisect_right(xs, 4))

bisect.insort_right(xs, 4)
bisect.insort_left(xs, 5)
print(xs)

# Bounded slice and keyword-only `key=` support from upstream Lib/bisect.py.
print(bisect.bisect_left(xs, 5, 1, 5), bisect.bisect_right(xs, 5, 1, 5))

pairs = [(1, "a"), (3, "b"), (5, "c")]
print(bisect.bisect_left(pairs, 3, key=lambda item: item[0]))

try:
    bisect.bisect_left(xs, 1, -1)
except ValueError:
    # CPython 3.15's C `_bisect` ("lo cannot be negative") and pure-Python
    # `Lib/bisect.py` ("lo must be non-negative") differ in wording; assert the
    # exception type rather than C-accelerator wording.
    print("negative_lo_value_error")

# Unmodified upstream Lib/stat.py (guards `from _stat import *`).
print(
    stat.S_ISREG(0o100644),
    stat.S_ISDIR(0o040755),
    stat.S_IMODE(0o100755),
    stat.S_IFMT(0o100644) == stat.S_IFREG,
    stat.filemode(0o100755),
)

# Native builtin modules remain authoritative alongside pure-Python stdlib fallback.
counts = collections.Counter(xs)
print(counts[5], counts[4])
