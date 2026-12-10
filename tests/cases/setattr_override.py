"""`__setattr__` overrides: every `obj.x = v` on an instance of a class that
overrides it (in its own body or a base's) calls the override, `__init__`'s
stores included; `object.__setattr__` and `super().__setattr__` are the raw
store, by a literal or a run-time name; `setattr()` dispatches like a store;
a class without an override keeps the plain store in the same program, and
so do function attributes."""


class Tracked:
    def __init__(self):
        object.__setattr__(self, "log", [])
        self.a = 1

    def __setattr__(self, name, value):
        self.log.append(name)
        super().__setattr__(name, value * 2)


t = Tracked()
t.b = 5
key = "c"
setattr(t, key, 7)
setattr(t, "d", 9)
print(t.a, t.b, t.c, t.d, t.log)


class Silent:
    def __setattr__(self, name, value):
        print("set", name, value)


s = Silent()
s.x = 1
print(hasattr(s, "x"))


class Frozen:
    def __init__(self, value):
        object.__setattr__(self, "value", value)

    def __setattr__(self, name, value):
        raise AttributeError("frozen: " + name)


f = Frozen(3)
try:
    f.value = 4
except AttributeError as e:
    print("AttributeError", e)
print(f.value)


class Base:
    def __setattr__(self, name, value):
        object.__setattr__(self, name, ("base", value))


class Child(Base):
    def __setattr__(self, name, value):
        super().__setattr__(name, value + 1)


class Inherits(Base):
    def __init__(self):
        self.v = 0


c = Child()
c.v = 1
print(c.v, Inherits().v)


class Plain:
    def __init__(self, x):
        self.x = x


p = Plain(2)
p.x = p.x + 3
p.__setattr__("y", 8)
print(p.x, p.y)


def counter():
    counter.calls += 1
    return counter.calls


counter.calls = 0
counter()
print(counter())


class Prefixed:
    def __setattr__(self, name, value):
        object.__setattr__(self, "my_" + name, value)


q = Prefixed()
q.size = 4
print(q.my_size, hasattr(q, "size"))
