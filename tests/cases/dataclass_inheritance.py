from dataclasses import dataclass, field

events = []


def create():
    events.append("factory")
    return []


@dataclass
class Base:
    value: int
    label: str = "base"
    items: list = field(default_factory=create, kw_only=True)
    hidden: list = field(default_factory=list, init=False, repr=False)

    def __post_init__(self):
        events.append(self.label)


@dataclass
class Child(Base):
    label: str = "child"
    extra: int = 4


a = Child(1)
b = Child(value=1)
a.items.append(7)
a.hidden.append(8)
print(a, b, a == b, a.items is b.items, a.hidden is b.hidden)
print(events, isinstance(a, Base), isinstance(a, Child))
print(Child(2, "override", 6, items=None), events)


class Intermediate(Base):
    label = "intermediate"


@dataclass
class Leaf(Intermediate):
    label: str
    extra: int = 9


print(Leaf(3), events)


@dataclass
class Left:
    first: int = 1
    shared: str = "left"


@dataclass
class Right:
    second: int = 2
    shared: str = "right"


@dataclass
class Both(Left, Right):
    final: int = 3


print(Both(), Both(10, "override", 20, 30))


@dataclass
class Root:
    root: int = 1
    label: str = "root"
    constant: int = field(default=20, init=False)

    def __post_init__(self):
        events.append("root post")

    def kind(self):
        return "root"

    @property
    def marker(self):
        return "root property"


@dataclass
class BranchLeft(Root):
    left: int = 2
    label: str = "left"


@dataclass
class BranchRight(Root):
    right: int = 3
    constant = 21

    def __post_init__(self):
        events.append("right post")

    def kind(self):
        return "right"

    @property
    def marker(self):
        return "right property"


@dataclass
class Diamond(BranchLeft, BranchRight):
    final: int = 4


diamond = Diamond()
print(diamond, diamond.kind(), diamond.marker, diamond.constant, events)


@dataclass(kw_only=True)
class Keywords:
    required: int
    values: list = field(default_factory=list)


@dataclass
class Positional(Keywords):
    position: int


print(Positional(5, required=6))


@dataclass
class ScalarOverride:
    number: int = 10


@dataclass
class RequiredOverride(ScalarOverride):
    number: int = field()


print(RequiredOverride(11))


class Plain:
    def __init__(self):
        events.append("plain init")

    def __post_init__(self):
        events.append("plain post")


@dataclass
class PlainChild(Plain):
    value: int = 12


print(PlainChild(), events)


@dataclass(init=False)
class CustomChild(Base):
    extra: int = 13

    def __init__(self):
        self.value = 14
        self.items = [15]
        self.hidden = []


print(CustomChild(), events)


@dataclass
class DisabledBase:
    items: list = field(default_factory=list, init=False)


@dataclass
class EnabledChild(DisabledBase):
    value: int = 16


print(EnabledChild())


@dataclass
class EmptyObject(object):
    value: int = 17


print(EmptyObject())


for index in range(2000):
    item = EnabledChild(index)
    item.items.append(index)
    if index == 1999:
        print(item)
print(a, b, Leaf(18), Diamond())
