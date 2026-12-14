# A module global that a loop over untyped values rebinds.
#
# The loop variable over an iterator the analysis tracks nothing for -- an
# ndarray, a generator -- stayed `Bottom`, which claims nothing, so `m - v`
# never reached the whole-program join for `m`. The join kept the `int` of
# `m = 10`, and `m * 2` after the loop compiled as small-integer arithmetic and
# stopped with "pyib: unsupported scalar operands for -" on the NumPy scalar.

import numpy as np

m = 10
for v in np.array([1, 2]):
    m = m - v
print(m * 2)

f = 1
for v in np.array([0.5, 0.25]):
    f = f + v
print(f * 2)

k = 3
for v in np.array([4, 5]):
    k -= v
print(k * 2)


def numbers():
    yield 1.5
    yield 2


total = 0
for v in numbers():
    total = total + v
print(total * 2)

# Rows of a 2-D array are arrays, and the sum broadcasts.
acc = 0
for row in np.array([[1, 2], [3, 4]]):
    acc = acc + row
print(acc * 2)

# The same inside a function, which already matched.


def local():
    n = 10
    for v in np.array([1, 2]):
        n = n - v
    return n * 2


print(local())

# A plain list keeps its element type, so this stays the integer fast path.
count = 0
for v in [1, 2, 3]:
    count = count + v
print(count * 2)
