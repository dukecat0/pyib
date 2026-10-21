events = []


def default(label, value):
    events.append(label)
    return value


def only(*, required, enabled=True, label="label", absent=None):
    return required, enabled, label, absent


def mixed(first, second=2, *, required, flag=False, text="text"):
    return first, second, required, flag, text


def packed(first, /, second=2, *rest, required, flag=True, **extra):
    return first, second, rest, required, flag, extra


print(only(required=1))
print(only(label="override", enabled=False, required="value"))
print(mixed(1, required=3))
print(mixed(text="over", required=4, first=2, flag=True, second=9))
print(packed(1, 3, 5, 7, required=11, flag=False, other=13, first="extra"))


def stored(pos=default("pos", []), *, values=default("kw", []), suffix=default("suffix", "!")):
    pos.append(len(pos))
    values.append(len(values))
    return pos, values, suffix


print(events)
left = stored()
right = stored()
print(left, right, left[0] is right[0], left[1] is right[1])


def generator(count=default("generator", 3), *, start=default("start", 4)):
    for step in range(count):
        yield start + step


print(events)
print(list(generator()), list(generator(2, start=10)))


class Base:
    def __init__(self, value=default("base", 1), *, label=default("label", "base")):
        self.value = value
        self.label = label

    def render(self, *, suffix=default("render", ".")):
        return self.label + suffix

    @staticmethod
    def static(*, value=default("static", "static")):
        return value

    @classmethod
    def create(cls, *, label=default("class", "class")):
        return cls(label=label)


class Child(Base):
    def render(self, *, suffix="?"):
        return super().render(suffix=suffix)


print(events)
base = Base()
child = Child(label="child")
print(base.value, base.render(), child.render(suffix="!"))
print(base.static(), Child.static(value="override"), Child.create().label)
Held = Child
print(Held(label="held").render())


class Shared:
    def __init__(self, *, items=default("shared", [])):
        self.items = items


a = Shared()
b = Shared()
a.items.append(7)
print(a.items is b.items, b.items)


def factory(*, convert=str):
    return convert(12)


alias = factory
print(alias(), alias(convert=int), factory(convert=int))


def invoke(callback, value):
    return callback(required=value, enabled=False)


print(invoke(only, "callback"))


def captured(prefix):
    def inner(*, value):
        return prefix + value
    return inner


closure = captured("closed:")
print(closure(value="value"))


class NumericDefault:
    def get(self, *, value=1 + 2j):
        return value


print(NumericDefault().get())


class LiteralBody:
    OPTIONS = {"a": 1}

    def run(self, *, value="literal"):
        return value


print(LiteralBody().run())


original = []
current = original


def captured_default(*, value=current):
    return value


class CapturedDefault:
    def method(self, *, value=current):
        return value


current = ["replacement"]
print(captured_default() is original, CapturedDefault().method() is original)


def unused(*, value=default("unused function", [])):
    return value


class Unused:
    def method(self, *, value=default("unused method", [])):
        return value


print(events)
for index in range(2500):
    scratch = ["garbage" + str(index)]
    if index % 500 == 0:
        print(stored()[1], base.render(), b.items, list(generator(1)))
print(events)
