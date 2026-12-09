# Iterating an ndarray whose type is known where the loop is written.
#
# `untyped_array_iteration.py` covers arrays reaching a loop through an untyped
# parameter. This is the direct form, which once ran zero iterations: the
# generic iterator had no array arm, so `for v in np.array([1.0, 2.0])` looked
# like an empty iterable instead of being walked or refused by name.

import numpy as np

n = 0
for v in np.array([1.0, 2.0]):
    print(v)
    n += 1
print("count", n)

a = np.array([[1, 2], [3, 4], [5, 6]])
for row in a:
    print(row, row.sum())

for v in np.zeros(2) + 0.5:
    print(v)

print([v * 2 for v in np.array([1.5, 2.5, 3.5])])
print(sum(v for v in np.array([1, 2, 3])))
print(list(np.array([7.0, 8.0])), len(np.array([[1], [2], [3]])))

for v in np.array([], dtype=np.float64):
    print("never")
print("empty done")

# Accumulating the elements with augmented assignment. `t` starts as a Python
# number and becomes a NumPy scalar after the first `+=`; both steps rebind it,
# because a NumPy scalar is immutable. This raised "unsupported operand
# type(s) for +: 'float' and 'numpy.float64'".
t = 0.0
for v in np.array([0.5, 0.5]):
    t += v
print(t)
n = 0
for v in np.array([1, 2]):
    n += v
print(n)
k = 10
for v in np.array([1, 2]):
    k -= v
print(k)
p = 1.5
for v in np.array([2.0, 4.0]):
    p *= v
print(p)
s = 0.0
for row in np.array([[1.0, 2.0], [3.0, 4.0]]):
    s += row
print(s)

# An ndarray on the left is still updated in place: every name for it sees it.
a = np.array([1.0, 2.0])
b = a
a += np.array([1.0, 1.0])
print(a, b, a is b)
x = 1.0
x += np.array([1.0, 2.0])
print(x)


def total(values):
    acc = 0.0
    for value in values:
        acc += value
    return acc


print(total(np.array([0.25, 0.25, 0.5])), total([1.0, 2.0]))
