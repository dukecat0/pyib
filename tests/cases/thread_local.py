from dataclasses import dataclass, field
from threading import local
import threading as threads
import _thread as low

events = []


@dataclass
class State(threads.local):
    values: list = field(default_factory=list)
    depth: int = 3
    hidden: list = field(default_factory=list, init=False, repr=False)

    def __post_init__(self):
        events.append("state init")

    @property
    def size(self):
        return len(self.values)


class Base(local):
    def __init__(self):
        events.append("base init")
        self.values = []
        self.counter = 1

    @property
    def doubled(self):
        return self.counter * 2

    @doubled.setter
    def doubled(self, value):
        self.counter = value // 2

    def count(self):
        return len(self.values)


class Child(Base):
    pass


@dataclass
class Derived(State):
    label: str = "derived"


class Low(low._local):
    def __init__(self):
        self.number = 9


class Plain:
    def __init__(self):
        self.counter = 5


class Parameters(local):
    def __init__(self, name, count=2, *, width=3):
        self.name = name
        self.count = count
        self.width = width


class Variadic(local):
    def __init__(self, value, *args, **kwargs):
        self.value = value
        self.extra = args
        self.options = kwargs


@dataclass
class Required(local):
    token: int
    values: list = field(default_factory=list)


a = State()
b = State()
a.values.append(7)
a.hidden.append(8)
print(a, b, a.values is b.values, a.hidden is b.hidden, a == b, a.size)
print(events)
child = Child()
child.values.append(4)
child.doubled = 12
print(child.count(), child.counter, child.doubled, isinstance(child, Base), events)
print(Derived(), Low().number, Plain().counter, events)
parameters = Parameters("name", 4, width=5)
variadic = Variadic(1, 2, 3, label="value")
print(parameters.name, parameters.count, parameters.width)
print(variadic.value, variadic.extra, variadic.options, Required(token=6))
for factory in [State, Derived]:
    value = factory()
    print(value, value.size)

published = Plain()
fail = True


class Retry(local):
    def __init__(self):
        global published
        published = self
        self.values = []
        events.append("retry init")
        if fail:
            raise ValueError("first init")


try:
    Retry()
except ValueError as error:
    print("caught", error)
fail = False
published.values.append(10)
print(published.values, events)

for index in range(2000):
    temporary = State()
    temporary.values.append(index)
    if index == 1999:
        print(temporary)
print(a, b, a.size, child.doubled, published.values)
