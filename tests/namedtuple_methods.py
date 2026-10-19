from __future__ import annotations
from typing import NamedTuple, overload

events = []


def evaluate(label, value):
    events.append(label)
    return value


class Point(NamedTuple):
    x: int
    y: int = evaluate("point field", 4)

    def shifted(self, dx=evaluate("point method", 2), *, dy=3):
        return Point(self.x + dx, self.y + dy)

    @property
    def summary(self):
        return (self.x, self.y, self.x + self.y)

    @classmethod
    def create(cls, value=7, *, y=9):
        return cls(value, y)

    @staticmethod
    def add(value=3, *, extra=5):
        return value + extra

    def coordinates(self):
        yield self.x
        yield self.y

    def fail(self):
        raise ValueError("method failed")

    @property
    def failure(self):
        raise ValueError("property failed")


class Defaults(NamedTuple):
    values: list = evaluate("first field", [])

    def choose(self, value=evaluate("middle method", values), *, extra=1):
        return value

    tail: int = evaluate("last field", 13)

    def read(self, value=tail):
        return value


class Field(NamedTuple):
    summary: str


class Other:
    def shifted(self, dx=2, *, dy=3):
        return "object " + str(dx + dy)

    @property
    def summary(self):
        return "object property"


class Overloaded(NamedTuple):
    x: int

    @overload
    def read(self, value: int = evaluate("stub", 1)): ...

    @overload
    def read(self, value: str): ...

    def read(self, value=evaluate("implementation", 2)):
        return self.x + value


def shift(value):
    return value.shifted(4, dy=5)


def describe(value):
    return value.summary


point = Point(3)
print(point, point.shifted(), shift(point), shift(Other()))
print(point.summary, describe(point), describe(Other()), describe(Field("tuple field")))
print(Point.create(), point.create(5, y=6), Point.add(), point.add(7, extra=8))
print(list(point.coordinates()), Overloaded(9).read(), Overloaded(9).read(7))
saved = point.summary
values = list(point.coordinates())
a = Defaults()
b = Defaults()
a.choose().append("shared")
print(a, b, a.choose() is a.values, b.choose() is a.values, a.read(), events)
try:
    point.fail()
except ValueError as error:
    print(str(error))
try:
    print(point.failure)
except ValueError as error:
    print(str(error))
try:
    point.summary = "changed"
except AttributeError:
    print("readonly property")
for index in range(2300):
    garbage = Point(index).shifted()
    if index % 550 == 0:
        print(garbage.summary, saved, values, a.choose(), describe(Field("retained")))
