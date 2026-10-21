from dataclasses import dataclass, field


@dataclass
class Point:
    x: int
    y: int = 3
    label: str = "point"


p = Point(2)
q = Point(y=3, x=2)
print(p, repr(q), p == q, p != Point(4), [p] == [q])
print(Point.label, p.label, p.__class__ is Point)
p.x = 9
print(p, p == q)


@dataclass(kw_only=True)
class Options:
    width: int
    color: str = "blue"

    def render(self, *, prefix="value"):
        return prefix + ":" + self.color


o = Options(width=8)
print(o, o.render(), o.render(prefix="changed"))


@dataclass()
class Mixed:
    first: int
    hidden: str = field(default="secret", repr=False, compare=False)
    width: int = field(kw_only=True)
    total: int = field(init=False, default=4)

    def __post_init__(self):
        self.total = self.first + self.width


m = Mixed(2, width=5)
n = Mixed(2, hidden="other", width=5)
print(m, m == n, m.hidden, m.total, Mixed.total)


@dataclass(init=False)
class Custom:
    value: int

    def __init__(self, value):
        self.value = value * 2


print(Custom(6))


@dataclass
class Empty:
    pass


print(Empty(), Empty() == Empty(), Empty() == p, p == 2)


@dataclass
class SelfField:
    self: str
    other: int = 7


print(SelfField("yes"))


@dataclass(eq=False, repr=False)
class Identity:
    value: int


i = Identity(1)
print(i == i, i == Identity(1), i.value)


@dataclass
class UserMethods:
    value: int = 2

    def __repr__(self):
        return "custom=" + str(self.value)

    def __eq__(self, other):
        return self.value % 2 == other.value % 2


print(UserMethods(), UserMethods(1) == UserMethods(3))


for index in range(1800):
    item = Point(index, label=str(index))
    if index == 1799:
        print(item)
print(p, o, m)

class InheritedPoint(Point):
    pass

print(InheritedPoint(6), InheritedPoint(6) == Point(6))

recursive = Point(1)
recursive.label = recursive
print(recursive, repr(recursive), [recursive])
recursive.label = [recursive]
print(recursive)
recursive.label = "recovered"
print(recursive)

class Broken:
    def __repr__(self):
        raise ValueError("broken repr")

recursive.label = Broken()
try:
    print(repr(recursive))
except ValueError as error:
    print(str(error))
recursive.label = "after error"
print(recursive)

for action in range(3):
    try:
        if action == 0:
            mapping = {p: 1}
        elif action == 1:
            mapping = {(p,): 1}
        else:
            members = {p}
        print("incorrectly hashable")
    except TypeError:
        print("unhashable")
