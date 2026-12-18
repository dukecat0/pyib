# `slice(...)` and `id(...)` as builtins.
import numpy as np


class Span:
    def __init__(self, start, stop):
        self.start = start
        self.stop = stop


class Window:
    def __init__(self, items):
        self.items = items

    def __getitem__(self, key):
        if isinstance(key, slice):
            return ("slice", key.start, key.stop, key.step, self.items[key])
        return ("index", self.items[key])


def bounds(value):
    # A slice object and an instance with fields of the same names.
    return (value.start, value.stop)


def narrow(array, dim, start, length):
    index = [slice(None)] * array.ndim
    index[dim] = slice(start, start + length)
    return array[tuple(index)]


s = slice(1, 5, 2)
print(s, slice(3), slice(None, -1), type(s).__name__)
print(s.start, s.stop, s.step, isinstance(s, slice), isinstance(3, slice))
xs = list(range(10))
print(xs[s], "abcdefgh"[slice(None, None, -3)], tuple(xs)[slice(7, None)])
print(bounds(slice(2, 4)), bounds(Span(5, 9)))
w = Window([10, 20, 30, 40])
print(w[1:3], w[slice(None, 2)], w[2])
a = np.arange(24).reshape(2, 3, 4)
print(narrow(a, 2, 1, 2).tolist())
print(a[(slice(None), 1)].tolist(), a[slice(1, None)].shape)

# `id`: equal exactly when `is` holds.
first = Span(0, 1)
second = Span(0, 1)
alias = first
print(id(first) == id(alias), id(first) == id(second), id(xs) == id(xs[:]))
print(id(None) == id(None), id(True) == id(True), id(first) > 0)
seen = {}
for item in [first, second, alias, first]:
    seen[id(item)] = seen.get(id(item), 0) + 1
print(sorted(seen.values()))
total = 0
for i in range(300):
    part = xs[slice(i % 4, None, 3)]
    total += len(part) + (1 if id(part) != id(xs) else 0)
print(total)
