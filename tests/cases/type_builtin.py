# `type(v)`: the class identity of every value kind, compared with `is`,
# named by `__name__` and rendered as `<class ...>`.
import numpy as np


class Point:
    def __init__(self, x):
        self.x = x

    def __repr__(self):
        return type(self).__name__ + "(" + str(self.x) + ")"


class Sub(Point):
    pass


values = [3, 2.5, True, None, "s", [1], (1,), {"a": 1}, {1}, frozenset([1]), b"x", range(2), 1j, Point(1), Sub(2), np.zeros(2)]
for v in values:
    t = type(v)
    print(t.__name__, t)
print(type(3) is int, type(3) == float, type([]) is list, type({}) is dict, type(None) is type(None))
print(Point(5), Sub(6), [Sub(1)])
print(type(Sub(1)) is Sub, type(Sub(1)) is Point, isinstance(Sub(1), Point))
print(Point, Sub, int, str(Point))
kinds = [list, dict, tuple]
print([k.__name__ for k in kinds], type([1]) in kinds, type("") in kinds)
