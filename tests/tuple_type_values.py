"""Tuple type values, conversion aliases, canonical empties and native factories."""
from dataclasses import dataclass, field
from enum import Enum, Flag
from typing import NamedTuple


def convert(factory, value):
    return factory(value)


def empty(factory):
    return factory()


EMPTY = ()
factory = tuple
print(factory, repr(factory), str(factory), bool(factory))
print(factory.__name__, factory.__qualname__, factory.__module__)
print(factory is tuple, factory == tuple, factory != str)
print({tuple: "tuple", str: "string"}[factory], len({tuple, str, tuple}))
print(tuple(), empty(factory), tuple() is EMPTY, empty(factory) is EMPTY)
print(().__class__ is tuple, (1,).__class__ is tuple)
print((1,).__class__([2, 3]))

for value in [[], [1, 2], "", "é猫", {}, {"x": 1}, set(), {3, 5}, range(3), (2, 4)]:
    result = convert(factory, value)
    print(result, result.__class__ is tuple, isinstance(result, tuple))
    if not result:
        print(result is EMPTY, tuple(value) is EMPTY)

original = ([3], "native")
print(tuple(original) is original, convert(factory, original) is original)
print(tuple(original)[0] is original[0])
empty_slice = original[:0]
print(tuple(empty_slice) is empty_slice, convert(factory, empty_slice) is empty_slice)


def inspect_exact(value):
    count = 0
    for index in range(100):
        current = tuple(value)
        count += len(current)
        churn = [index]
    return count


print(inspect_exact(original), original)
print(list(map(tuple, [[1], [], [2, 3]])))
print(sorted([[2], [1, 3], [1]], key=tuple))
print(tuple(x * 2 for x in range(3)), convert(factory, (x for x in range(3))))
print(tuple(x for x in range(0)) is EMPTY, convert(factory, (x for x in range(0))) is EMPTY)


class Point(NamedTuple):
    x: int
    values: list

    def __rich_repr__(self):
        yield self.x
        yield "values", self.values, None


class Empty(NamedTuple):
    pass


point = Point(2, [4])
print(list(point.__rich_repr__()))
plain = convert(factory, point)
print(plain, plain is point, plain.__class__ is tuple, point.__class__ is Point)
print(plain[1] is point.values, isinstance(point, tuple), isinstance(point, Point))
first, second = Empty(), Empty()
print(first, second, first is second, first is EMPTY, tuple(first) is EMPTY)
print(first.__class__ is Empty, second.__class__ is Empty, ().__class__ is tuple)


class Named:
    __name__ = "instance value"


print(Named.__name__, Named().__name__)


def read_name(value):
    return value.__name__


print(read_name(Named), read_name(Named()))
print((3).__class__.__name__, ().__class__.__name__)

for value in [(), (1,), point, first, [], 1, tuple, None]:
    print(isinstance(value, factory), isinstance(value, (str, (tuple, int))))
print(isinstance((), (tuple, 42)))
try:
    isinstance([], (tuple, 42))
except TypeError:
    print("invalid tuple class argument")


class Color(Enum):
    RED = 1
    BLUE = 2


class NoColors(Enum):
    pass


class Bits(Flag):
    ONE = 1
    TWO = 2


print(tuple(Color), convert(factory, Color))
print(tuple(NoColors) is EMPTY, convert(factory, NoColors) is EMPTY)
print(tuple(Bits.ONE | Bits.TWO), convert(factory, Bits.ONE | Bits.TWO))


def captured():
    value = ([11],)
    def read():
        return tuple(value)
    return value, read()


source, alias = captured()
print(source is alias, source[0] is alias[0])
for index in range(100):
    churn = ([index],)
source[0].append(12)
print(alias)


def escaped():
    value = ([23],)
    return tuple(value)


kept = escaped()
for index in range(100):
    churn = [[index]]
print(kept)


@dataclass
class Defaults:
    values: tuple = field(default_factory=tuple)
    hidden: tuple = field(default_factory=tuple, init=False)
    keyword: tuple = field(default_factory=factory, kw_only=True)


a, b = Defaults(), Defaults()
print(a, b, a.values is b.values, a.values is EMPTY, a.hidden is EMPTY, a.keyword is EMPTY)
supplied = ([5],)
explicit = Defaults(supplied, keyword=None)
print(explicit.values is supplied, explicit.keyword, explicit.hidden is EMPTY)


def shadow(tuple):
    return tuple + 1


print(shadow(7))
