from dataclasses import dataclass, field

events = []


def create_items():
    events.append("items")
    return []


def create_cache():
    events.append("cache")
    return {"ready": True}


@dataclass
class Values:
    label: str
    items: list = field(default_factory=create_items)
    cache: dict = field(default_factory=create_cache, init=False)
    options: dict = field(default_factory=dict, kw_only=True)
    members: set = field(default_factory=set, repr=False)

    def __post_init__(self):
        events.append(self.label)


print("defined", events)
a = Values("a")
b = Values("b")
a.items.append(1)
a.options["width"] = 80
a.members.add(2)
print(a, b)
print(a.items is b.items, a.options is b.options, a.cache is b.cache, len(a.members), len(b.members))
print(events)

provided = [9]
c = Values("c", provided, options={"given": True}, members={4})
print(c, c.items is provided, events)
explicit_none = Values("none", items=None)
print(explicit_none.items is None, events)


def original():
    events.append("original")
    return [10]


def replacement():
    events.append("replacement")
    return [20]


selected = original


def choose():
    events.append("choose")
    return selected


@dataclass
class Captured:
    values: list = field(default_factory=choose())


selected = replacement
print(Captured(), Captured(), events)


def touch(label):
    events.append(label)
    return 1


@dataclass
class Ordered:
    def before(self, value=touch("before")):
        return value

    values: list = field(default_factory=choose())

    def after(self, *, value=touch("after")):
        return value


print(Ordered(), events)


@dataclass(kw_only=True)
class KeywordOnly:
    values: list = field(default_factory=list)


print(KeywordOnly(), KeywordOnly(values=None))


@dataclass(repr=False, eq=False)
class OnlyHidden:
    values: list = field(default_factory=list, init=False)


first = OnlyHidden()
second = OnlyHidden()
first.values.append(3)
print(first.values, second.values, first.values is second.values)


@dataclass(init=False)
class Custom:
    values: list = field(default_factory=create_items)

    def __init__(self):
        self.values = [100]


@dataclass(init=False, repr=False)
class Disabled:
    values: list = field(default_factory=choose())


print(Custom(), events)


def raising():
    events.append("raising")
    raise ValueError("factory failed")


@dataclass
class Failure:
    first: list = field(default_factory=raising)
    later: list = field(default_factory=create_items)


try:
    Failure()
except ValueError as error:
    print(str(error), events)
print(Failure(first=[7], later=[8]))


class Product:
    def __init__(self):
        self.value = 42


@dataclass
class ClassFactory:
    product: Product = field(default_factory=Product, repr=False)


print(ClassFactory().product.value)


@dataclass
class LambdaFactory:
    values: list = field(default_factory=lambda: [2, 3])


print(LambdaFactory())


def make_factory(seed):
    def callback():
        return [seed]
    return callback


closure = make_factory(31)


@dataclass
class ClosureFactory:
    values: list = field(default_factory=closure)


closure = None
print(ClosureFactory())


@dataclass
class ScalarFactories:
    text: str = field(default_factory=str)
    integer: int = field(default_factory=int)
    number: float = field(default_factory=float)
    flag: bool = field(default_factory=bool)


print(ScalarFactories())


for index in range(2000):
    value = KeywordOnly()
    value.values.append(index)
    if index == 1999:
        print(value)
print(a, b, c, Captured(), ClosureFactory())
