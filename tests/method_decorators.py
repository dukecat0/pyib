events = []


def default(label, value):
    events.append(label)
    return value


def identity(method):
    events.append("identity applied")
    return method


def add(label, amount):
    events.append(label)

    def decorate(method):
        events.append(label + " applied")

        def wrapped(self, value):
            return method(self, value) + amount

        return wrapped

    return decorate


def changed_signature(method):
    def wrapped(self, *, code):
        return code + 1
    return wrapped


class Base:
    amount = 10

    @add("outer", amount)
    @add("inner", 2)
    def run(self, value=default("default", 1)):
        return value * 3

    @identity
    def original(self, value=default("raw default", 4), *, suffix=5):
        return value + suffix

    @changed_signature
    def change(self):
        return "raw"


class Child(Base):
    @add("child", 7)
    def run(self, value):
        return super().run(value) + 1


class Plain:
    def run(self, value):
        return value


def static_decorator(method):
    def wrapped(value):
        return method(value) + 2
    return wrapped


def class_decorator(method):
    def wrapped(cls, value):
        return method(cls, value) + 4
    return wrapped


class Bindings:
    @staticmethod
    @static_decorator
    def static(value):
        return value * 3

    @classmethod
    @class_decorator
    def create(cls, value):
        return cls.static(value)


class Private:
    def __init__(self):
        self.__value = 9

    @identity
    def read(self):
        return self.__value


def change_type(method):
    def wrapped(self):
        return ["wrapped"]
    return wrapped


class ChangedType:
    @change_type
    def result(self):
        return 3


class ChangedGenerator:
    @change_type
    def result(self):
        yield "raw generator"


class DeferredGenerator:
    @identity
    def build(self):
        print("generator resumed")
        yield 1


retained = []


def retain(method):
    def wrapped(self):
        retained.append(self)
        return method(self)
    return wrapped


class Retained:
    def __init__(self, value):
        self.value = value

    @retain
    def keep(self):
        return 7


def create_retained():
    Retained(["receiver retained"]).keep()


create_retained()
DeferredGenerator().build()


print(events)
a = Base()
b = Child()
print(a.run(2), b.run(2), Plain().run(2), Base.run(a, 3))
print(a.original(), b.original(9, suffix=7), a.change(code=8))
print(Bindings.static(3), Bindings().static(4), Bindings.create(3), Bindings().create(4))
print(Private().read(), ChangedType().result(), ChangedGenerator().result())
Held = Child
print(Held().run(4))
for index in range(2200):
    garbage = [str(index)]
    if index % 500 == 0:
        print(a.run(index), b.run(index), ChangedType().result())
print(events)
print(retained[0].value)


def failure(method):
    events.append("failure applied")
    raise ValueError("decorator failure")


try:
    class Broken:
        @failure
        def first(self):
            return 1

        value = default("after failure", 2)
except ValueError:
    print(events)
