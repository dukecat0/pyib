"""A static method called on a class inside a constructor call in a
comprehension: `[Ex(D.norm(t), y) for ...]`; and a class from a registry dict
called directly: `Base.registry["x"](1)`."""
class Ex:
    def __init__(self, t, y):
        self.t, self.y = t, y


class D:
    @staticmethod
    def norm(text):
        return text.lower()

    def load(self):
        rows = [("A", 1), ("B", 0)]
        self.items = [Ex(D.norm(t), y) for t, y in rows]
        return self


print([e.t for e in D().load().items])

class RegBase:
    registry = {}

    def __init__(self, split):
        self.split = split

    @classmethod
    def register(cls, name):
        def wrap(klass):
            RegBase.registry[name] = klass
            return klass
        return wrap


@RegBase.register("x")
class X(RegBase):
    def load(self):
        return self


obj = RegBase.registry["x"](1).load()
print(obj.split)
