"""The operator protocol on user classes: matrix product, bitwise operators,
unary minus and inversion, abs(), and rich orderings that answer a value
rather than a bool -- what a tensor-like wrapper over NumPy needs."""

import numpy as np


class Vec:
    def __init__(self, data):
        self.data = data

    def __add__(self, other):
        if isinstance(other, Vec):
            return Vec(self.data + other.data)
        return Vec(self.data + other)

    def __matmul__(self, other):
        return Vec(self.data @ other.data)

    def __rmatmul__(self, other):
        return Vec(other @ self.data)

    def __neg__(self):
        return Vec(-self.data)

    def __invert__(self):
        return Vec(~self.data)

    def __abs__(self):
        return Vec(abs(self.data))

    def __and__(self, other):
        return Vec(self.data & other.data)

    def __or__(self, other):
        return Vec(self.data | other.data)

    def __xor__(self, other):
        return Vec(self.data ^ other.data)

    def __lt__(self, other):
        if isinstance(other, Vec):
            return Vec(self.data < other.data)
        return Vec(self.data < other)

    def __gt__(self, other):
        if isinstance(other, Vec):
            return Vec(self.data > other.data)
        return Vec(self.data > other)

    def __le__(self, other):
        return Vec(self.data <= other)

    def __repr__(self):
        return "Vec(" + str(self.data.tolist()) + ")"


class Money:
    """Scalar payloads: the dunders run on plain numbers too."""

    def __init__(self, cents):
        self.cents = cents

    def __neg__(self):
        return Money(-self.cents)

    def __abs__(self):
        return Money(abs(self.cents))

    def __lt__(self, other):
        return self.cents < other.cents

    def __ge__(self, other):
        return self.cents >= other.cents

    def __repr__(self):
        return "Money(" + str(self.cents) + ")"


class Plain:
    pass


def attempt(label, thunk):
    try:
        print(label, thunk())
    except TypeError:
        print(label, "TypeError")


a = Vec(np.array([[1.0, -2.0], [3.0, 4.0]]))
b = Vec(np.array([[0.5, 0.5], [1.0, 1.0]]))
flags = Vec(np.array([True, False, True]))
other = Vec(np.array([True, True, False]))

print(a @ b)
print(-a)
print(abs(a))
print(~flags)
print(flags & other, flags | other, flags ^ other)
print(a < 2.5)
print(a < b)
print(2.5 > a)
print(a > 0.0)
print(a <= 1.0)
print(-(-a) + 1.0)

# A value whose tag the compiler cannot settle: a list of mixed kinds.
mixed = [a, 3.0, -4, Money(250)]
print([-v for v in mixed])
print([abs(v) for v in mixed])

low = Money(100)
high = Money(300)
print(low < high, high < low, high >= low, -low, abs(Money(-7)))
print(sorted([3, 1, 2]), -np.array([1.0, 2.0]), abs(-3), ~5)

# Classes without the dunder raise CPython's TypeError, catchable.
attempt("neg", lambda: -Plain())
attempt("abs", lambda: abs(Plain()))
attempt("lt", lambda: Plain() < Plain())
attempt("ge", lambda: a >= 1.0)
attempt("pow", lambda: a ** 2)
