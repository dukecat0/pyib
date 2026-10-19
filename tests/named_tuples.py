from __future__ import annotations
from typing import NamedTuple as Record
import typing as hints

events = []


def default():
    events.append("default")
    return []


class Point(Record):
    x: int
    y: int = 4


class Other(hints.NamedTuple):
    x: int
    y: int


class Empty(Record):
    pass


class Single(Record):
    value: object


class Mutable(Record):
    values: list = default()


class Ordinary:
    def __init__(self):
        self.x = "ordinary"


class Property:
    @property
    def x(self):
        return "property"


def read(value):
    return value.x


def build(cls, value):
    return cls(x=value)


def retained():
    values = [13, 17]
    return Single(values)


saved = retained()
a = Point(2)
b = Other(2, 4)
print(a, repr(a), str(a), [a, b], Empty(), Single("one"))
print(a.x, a.y, Point(y=8, x=6), build(Point, 9))
print(a == b, a == (2, 4), (2, 4) == a, a != (2, 5))
print(a.__class__ is Point, isinstance(a, Point), isinstance(a, Other), isinstance((2, 4), Point))
print(len(a), list(a), tuple(a), a[0], a[-1], a[:], a[::-1], a + (7,))
x, y = a
print(x, y, sum(a), min(a), max(a), 4 in a)
keys = {a: "first"}
keys[b] = "second"
print(len(keys), keys[(2, 4)], len({a, b, (2, 4)}))
print(read(a), read(b), read(Ordinary()), read(Property()))
left = Mutable()
right = Mutable()
left.values.append("shared")
print(left, right, left.values is right.values, events)
try:
    print(a.missing)
except AttributeError:
    print("missing field")
try:
    a.x = 7
except AttributeError:
    print("immutable field")
try:
    del a.x
except AttributeError:
    print("immutable deletion")
print(a, a.x)
for index in range(2400):
    garbage = [str(index)]
    point = Point(index)
    if index % 600 == 0:
        print(point, read(point), a, left.values is right.values, saved.value)
