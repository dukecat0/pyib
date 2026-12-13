# Iterating an ndarray directly. A 1-D array yields its elements and a 2-D one
# its rows, the same values `a[i]` gives. Before this case the loop sized
# itself from the array's table id and read elements out of the list table:
# `for v in np.array([1.0, 2.0])` printed one denormal instead of 1.0 and 2.0.
import numpy as np

for v in np.array([1.0, 2.0]):
    print(v)

total = 0.0
for v in np.array([0.5, 1.5, 2.5, -4.0]):
    if v > 1.0:
        total = total + v
print(total)

for n in np.arange(4):
    print(n, n * 3)

for row in np.arange(6.0).reshape(2, 3):
    print(row, row.sum())

grid = np.arange(24).reshape(2, 3, 4)
for plane in grid:
    for row in plane:
        print(row[0], row[3])

for v in np.zeros(0):
    print("never", v)

print([v * 2.0 for v in np.array([1.0, 2.0, 3.0])])
print([float(v) for v in np.linspace(0.0, 1.0, 5)])
print(len([v for v in np.array([1.0, 2.0, 3.5])]))


def walk(values):
    # A parameter the caller passes an array: the loop only learns the tag at
    # run time, and the same loop must still walk a list and a string.
    seen = []
    for v in values:
        seen.append(v)
    return seen


def pick(which):
    out = []
    out.append(np.array([7.0, 8.0]))
    out.append([1, 2, 3])
    out.append("ab")
    out.append(np.arange(4).reshape(2, 2))
    return out[which]


for which in range(3):
    print(walk(pick(which)))
# One row at a time: a list holding non-scalar arrays prints them with str()
# rather than repr(), which is a list-printing gap, not an iteration one.
for row in walk(pick(3)):
    print(row)


def gen(arr):
    for v in arr:
        yield v + 1.0


print([float(x) for x in gen(np.array([1.0, 2.0]))])
