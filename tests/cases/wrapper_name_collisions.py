"""A class that wraps an ndarray and reuses its names: `shape`, `sum`,
`mean`, `max` and `reshape` exist on both, and the wrapped value is untyped
inside the class. Each read or call asks the run-time tag which one it has.
Also `@` and `==` answered by the wrapper (`__matmul__`, an elementwise
`__eq__`), and `np.arange` with bounds whose type is only known at run
time."""

import numpy as np


class Wrapped:
    def __init__(self, data):
        self.data = data

    @property
    def shape(self):
        return self.data.shape

    def sum(self, dim=None, keepdim=False):
        if dim is None:
            return Wrapped(np.array(self.data.sum()))
        return Wrapped(self.data.sum(axis=dim, keepdims=keepdim))

    def mean(self, dim=None):
        if dim is None:
            return Wrapped(np.array(self.data.mean()))
        return Wrapped(self.data.mean(axis=dim))

    def max(self, dim):
        return (Wrapped(self.data.max(axis=dim)), Wrapped(np.argmax(self.data, axis=dim)))

    def reshape(self, rows, cols):
        return Wrapped(self.data.reshape(rows, cols))

    def var(self, dim, keepdim, unbiased):
        return Wrapped(self.data.var(axis=dim, keepdims=keepdim, ddof=1 if unbiased else 0))

    def std(self, dim):
        return Wrapped(np.sqrt(self.var(dim, False, True).data))

    @property
    def T(self):
        return Wrapped(self.data.T)

    def __matmul__(self, other):
        return Wrapped(np.matmul(self.data, other.data))

    def __eq__(self, other):
        if isinstance(other, Wrapped):
            other = other.data
        return Wrapped(self.data == other)

    def __ne__(self, other):
        if isinstance(other, Wrapped):
            other = other.data
        return Wrapped(self.data != other)


class Plain:
    def __init__(self, value):
        self.value = value


class Point:
    def __init__(self, x):
        self.x = x

    def __eq__(self, other):
        return isinstance(other, Point) and self.x == other.x


def normalize(w):
    x = w.data
    flat = x.reshape(x.shape[:x.ndim - 1] + (-1,))
    mu = flat.mean(axis=-1, keepdims=True)
    centered = flat - mu
    var = (centered * centered).mean(axis=-1, keepdims=True)
    return Wrapped(centered / np.sqrt(var + 1e-5))


def span(start, end=None, step=1):
    if end is None:
        end = start
        start = 0
    return np.arange(start, end, step)


def main():
    w = Wrapped(np.arange(6.0)).reshape(2, 3)
    print(w.shape, w.data.shape)
    print(w.sum().data, w.sum(1).data, w.sum(0, True).data)
    print(w.mean().data, w.mean(1).data)
    values, indices = w.max(1)
    print(values.data, indices.data)
    print(w.std(0).data)
    print((w @ w.T).data)
    print(normalize(w).data)
    mask = w == 4.0
    print(mask.data)
    print((w != w).data)
    print(np.where(mask.data, -1.0, w.data))
    a = Plain(1)
    b = Plain(1)
    print(a == a, a == b, a != b)
    print(Point(2) == Point(2), Point(2) == Point(3), Point(2) != Point(3))
    print(span(4).dtype, span(4), span(1, 7, 2).dtype, span(0.5, 2.0).dtype)
    try:
        print(2 @ 3)
    except TypeError:
        print("TypeError for @ on numbers")


main()
