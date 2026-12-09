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
