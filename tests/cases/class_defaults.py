events = []


def evaluate(label, value):
    events.append(label)
    return value


setting = "module"


class Captures:
    setting = evaluate("class first", [])
    alias = setting

    def first(self, value=evaluate("positional", setting), *, suffix=evaluate("keyword", "!")):
        return value, suffix

    setting = evaluate("class rebound", ["new"])
    left = right = setting

    def second(self, *, value=setting):
        return value

    def global_name(self):
        return setting

    @staticmethod
    def static(*, value=alias):
        return value

    @classmethod
    def make(cls, *, value=setting):
        return value

    def unused(self, value=evaluate("unused positional", [])):
        return value


class Inherits(Captures):
    def second(self, *, value=evaluate("child default", "child")):
        return value


class Masks(Captures):
    setting = 17


class ClassData:
    values = evaluate("data", {"item": 3})

    def get(self, *, value=values):
        return value


class Scalar:
    value = 3


class Overrides(Scalar):
    value = evaluate("override", [4])

    def get(self, *, value=value):
        return value


class SameName:
    method = 9

    def method(self, *, value=method):
        return value


class Private:
    __value = evaluate("private", [8])

    def get(self, *, __argument=__value):
        return __argument


class Box:
    def __init__(self):
        self.items = ["object data"]


class ObjectData:
    box = Box()

    def get(self, *, value=box):
        return value


a = Captures()
b = Inherits()
print(events)
print(a.first(), a.second(), b.second(), b.first(), a.global_name())
a.alias.append("retained")
print(a.first(), Captures.static(), Inherits.make(), a.setting is Captures.setting)
print(Captures.left is Captures.right, a.left is a.setting, Masks.setting, Masks().setting)
print(ClassData.values is ClassData().get(), ClassData.values)
print(Overrides.value is Overrides().get(), Overrides().value, Scalar().value)
print(SameName().method())
print(Private().get(), Private._Private__value is Private().get())
print(ObjectData.box is ObjectData().get(), ObjectData().box.items)
a.setting = ["instance"]
print(a.setting, Captures.setting, b.setting)
del a.setting
print(a.setting is Captures.setting)
Held = Captures
print(Held.alias is a.alias, Held().second())
for index in range(2200):
    garbage = [str(index)]
    if index % 500 == 0:
        print(a.first(), ClassData.values, Overrides.value)
print(events)


def explode():
    events.append("error")
    raise ValueError("default failure")


try:
    class Broken:
        value = evaluate("before error", [])

        def first(self, *, value=explode()):
            return value

        value = evaluate("after error", [])
except ValueError:
    print(events)
