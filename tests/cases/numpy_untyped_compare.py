"""Comparisons whose operands may be NumPy arrays at run time, and indexing a
NumPy scalar. The lattice cannot tell an array from a number here, so the
comparison branches on the operand tags; a scalar refuses an index as NumPy
does."""
import numpy as np


def pick(flag):
    if flag == 0:
        return np.array([1, 2, 3])
    if flag == 1:
        return 2
    if flag == 2:
        return "two"
    return None


def describe(x, y):
    r = x == y
    print(type(r).__name__, r)
    r = x != y
    print(type(r).__name__, r)
    r = x < y
    print(type(r).__name__, r)
    r = x >= y
    print(type(r).__name__, r)


describe(pick(0), pick(1))
describe(pick(1), pick(0))
describe(pick(0), pick(0))
describe(pick(1), pick(1))
describe(pick(2), pick(2))
print(pick(0) == pick(2), pick(0) != pick(3), pick(3) == pick(0))
for a, b in [(0, 2), (2, 0), (0, 3), (3, 0)]:
    try:
        print(pick(a) < pick(b))
    except TypeError as e:
        print("TypeError", e)
m = pick(0) > pick(1)
print(m.sum(), m.any(), np.where(pick(0) == pick(1), 10, 0))
items = [pick(0), pick(1), pick(2)]
print([type(v == 2).__name__ for v in items])
if pick(1) == pick(1):
    print("scalar truth ok")
try:
    if pick(0) == pick(1):
        print("no")
except ValueError as e:
    print("ValueError", e)

def call(kind):
    if kind:
        return (1, [np.array([3.0, -4.0])], None)
    return (0, [], None)


result, values, keywords = call(1)
array = values[0]
scalar = array[0]
print(scalar * 2, scalar >= 3, array[1] < 0, array[1] == -4)
